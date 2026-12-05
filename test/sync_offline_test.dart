import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:inventory_pro/data/local/database_helper.dart';
import 'package:inventory_pro/data/models/category_model.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/models/report_model.dart';
import 'package:inventory_pro/data/models/stock_transaction_model.dart';
import 'package:inventory_pro/data/models/sync_models.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/repositories/report_repository.dart';
import 'package:inventory_pro/data/repositories/stock_transaction_repository.dart';
import 'package:inventory_pro/data/repositories/sync_repository.dart';
import 'package:inventory_pro/data/services/connectivity_service.dart';
import 'package:inventory_pro/data/services/local_image_storage.dart';
import 'package:inventory_pro/modules/sync/controllers/sync_controller.dart';

class _FakeSupabaseService extends SupabaseService {
  _FakeSupabaseService({this.user});

  User? user;

  @override
  User? get currentUser => user;

  @override
  bool get isAuthenticated => user != null;
}

class _FakeConnectivityDriver implements ConnectivityDriver {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool currentOnline = true;

  @override
  Future<bool> checkIsOnline() async => currentOnline;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void emit(bool online) {
    currentOnline = online;
    _controller.add(online);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

class _InMemoryCloudBackend {
  final Map<String, CategoryModel> categories = {};
  final Map<String, ItemModel> items = {};
  final Map<String, StockTransactionModel> transactions = {};
  final Map<String, Uint8List> storageFiles = {};

  bool failPhotoUpload = false;
  bool failNetwork = false;
  int uploadCalls = 0;
  int txRpcCalls = 0;
  Duration artificialDelay = Duration.zero;
}

class _FakeCloudItemRepository extends ItemRepository {
  _FakeCloudItemRepository({
    required super.supabaseService,
    required super.localStore,
    required super.localImageStorage,
    required this.cloud,
  });

  final _InMemoryCloudBackend cloud;

  void _checkNetwork() {
    if (cloud.failNetwork) {
      throw const SocketException('Network unreachable');
    }
  }

  @override
  Future<List<CategoryModel>> fetchRemoteCategories() async {
    _checkNetwork();
    return cloud.categories.values.toList();
  }

  @override
  Future<CategoryModel?> fetchRemoteCategoryById(String categoryId) async {
    _checkNetwork();
    return cloud.categories[categoryId];
  }

  @override
  Future<CategoryModel?> fetchRemoteCategoryByName(String name) async {
    _checkNetwork();
    final lower = name.trim().toLowerCase();
    for (final c in cloud.categories.values) {
      if (c.name.trim().toLowerCase() == lower) return c;
    }
    return null;
  }

  @override
  Future<CategoryModel> upsertRemoteCategory(CategoryModel category) async {
    _checkNetwork();
    final saved = category.copyWith(
      updatedAt: DateTime.now().toUtc(),
      synced: true,
    );
    cloud.categories[saved.id] = saved;
    return saved;
  }

  @override
  Future<List<ItemModel>> fetchRemoteItems({bool activeOnly = true}) async {
    _checkNetwork();
    if (cloud.artificialDelay > Duration.zero) {
      await Future<void>.delayed(cloud.artificialDelay);
    }
    return cloud.items.values
        .where((i) => !activeOnly || i.isActive)
        .toList();
  }

  @override
  Future<ItemModel?> fetchRemoteItemById(String itemId) async {
    _checkNetwork();
    return cloud.items[itemId];
  }

  @override
  Future<ItemModel?> fetchRemoteItemBySku(String sku) async {
    _checkNetwork();
    final lower = sku.trim().toLowerCase();
    for (final i in cloud.items.values) {
      if (i.isActive && i.sku.trim().toLowerCase() == lower) return i;
    }
    return null;
  }

  @override
  Future<String> uploadItemImage({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    _checkNetwork();
    if (cloud.failPhotoUpload) {
      throw const StorageException('Simulated upload failure');
    }
    cloud.uploadCalls++;
    final url =
        'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/${cloud.uploadCalls}_$fileName';
    cloud.storageFiles[url] = bytes;
    return url;
  }

  @override
  Future<void> deleteItemImage(String imageUrl) async {
    cloud.storageFiles.remove(imageUrl);
  }

  @override
  Future<ItemModel> createItem(ItemModel item) async {
    _checkNetwork();
    final catName = item.categoryId != null
        ? cloud.categories[item.categoryId]?.name
        : item.categoryName;
    final saved = item.copyWith(
      categoryName: catName,
      clearLocalImagePath: true,
      pendingImageDelete: false,
      updatedAt: item.updatedAt ?? DateTime.now().toUtc(),
      synced: true,
    );
    cloud.items[saved.id] = saved;
    return saved;
  }

  @override
  Future<ItemModel> updateItem(
    ItemModel item, {
    bool includeStock = false,
  }) async {
    _checkNetwork();
    final existing = cloud.items[item.id];
    final catName = item.categoryId != null
        ? cloud.categories[item.categoryId]?.name
        : item.categoryName;
    final saved = item.copyWith(
      stock: includeStock ? item.stock : (existing?.stock ?? item.stock),
      categoryName: catName,
      clearLocalImagePath: true,
      pendingImageDelete: false,
      hasTransactions: existing?.hasTransactions ?? item.hasTransactions,
      updatedAt: DateTime.now().toUtc(),
      synced: true,
    );
    cloud.items[saved.id] = saved;
    return saved;
  }

  @override
  Future<bool> deleteOrDeactivateItem(ItemModel item) async {
    _checkNetwork();
    final hasTx = cloud.transactions.values.any((t) => t.itemId == item.id);
    if (hasTx || item.hasTransactions) {
      cloud.items[item.id] = item.copyWith(isActive: false, synced: true);
      return false;
    }
    cloud.items.remove(item.id);
    return true;
  }
}

class _FakeCloudTxRepository extends StockTransactionRepository {
  _FakeCloudTxRepository({
    required super.supabaseService,
    required super.localStore,
    required this.cloud,
  });

  final _InMemoryCloudBackend cloud;

  @override
  Future<List<StockTransactionModel>> fetchRemoteTransactions() async {
    if (cloud.failNetwork) throw const SocketException('Network unreachable');
    return cloud.transactions.values.toList();
  }

  @override
  Future<StockTransactionModel?> fetchRemoteTransactionById(
    String transactionId,
  ) async {
    if (cloud.failNetwork) throw const SocketException('Network unreachable');
    return cloud.transactions[transactionId];
  }

  @override
  Future<StockTransactionModel> pushTransactionRemote(
    StockTransactionModel tx,
  ) async {
    if (cloud.failNetwork) throw const SocketException('Network unreachable');

    // Simulasikan idempotensi server berdasarkan tx.id
    final existing = cloud.transactions[tx.id];
    if (existing != null) {
      return existing;
    }

    cloud.txRpcCalls++;
    final item = cloud.items[tx.itemId];
    if (item == null || !item.isActive) {
      throw const PostgrestException(
        message: 'Barang tidak ditemukan atau sudah dinonaktifkan.',
        code: 'P0002',
      );
    }

    final newStock = tx.isStockIn
        ? item.stock + tx.jumlah
        : item.stock - tx.jumlah;
    if (newStock < 0) {
      throw PostgrestException(
        message:
            'Stok tidak mencukupi. Stok tersedia: ${item.stock}, diminta keluar: ${tx.jumlah}.',
        code: 'P0001',
      );
    }

    cloud.items[item.id] = item.copyWith(
      stock: newStock,
      hasTransactions: true,
      updatedAt: DateTime.now().toUtc(),
    );

    final saved = tx.copyWith(
      synced: true,
      userName: 'Tester Gudang',
      itemName: item.name,
      itemSku: item.sku,
      itemUnit: item.unit,
      createdAt: tx.createdAt ?? DateTime.now().toUtc(),
    );
    cloud.transactions[saved.id] = saved;
    return saved;
  }
}

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late DatabaseHelper dbHelper;
  late _FakeSupabaseService fakeSupabase;
  late _InMemoryCloudBackend cloud;
  late _FakeCloudItemRepository itemRepo;
  late _FakeCloudTxRepository txRepo;
  late SyncRepository syncRepo;
  late LocalImageStorage imageStorage;

  const userId = 'user-1';
  const fakeUser = User(
    id: userId,
    appMetadata: {},
    userMetadata: {'full_name': 'Tester Gudang'},
    aud: 'authenticated',
    email: 'tester@inventorypro.id',
    createdAt: '2026-01-01T00:00:00Z',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Get.testMode = true;
    Get.reset();

    tempDir = Directory.systemTemp.createTempSync('invpro_sync_test_');
    final dbPath = p.join(tempDir.path, 'test_inventory.db');
    dbHelper = DatabaseHelper(
      dbName: dbPath,
      databaseFactory: databaseFactoryFfi,
    );
    await dbHelper.initialize();

    fakeSupabase = _FakeSupabaseService(user: fakeUser);
    cloud = _InMemoryCloudBackend();
    imageStorage = const LocalImageStorage();

    itemRepo = _FakeCloudItemRepository(
      supabaseService: fakeSupabase,
      localStore: dbHelper,
      localImageStorage: imageStorage,
      cloud: cloud,
    );
    txRepo = _FakeCloudTxRepository(
      supabaseService: fakeSupabase,
      localStore: dbHelper,
      cloud: cloud,
    );
    syncRepo = SyncRepository(
      supabaseService: fakeSupabase,
      localStore: dbHelper,
      itemRepository: itemRepo,
      transactionRepository: txRepo,
      localImageStorage: imageStorage,
    );
  });

  tearDown(() async {
    await dbHelper.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    Get.reset();
  });

  test('Offline CRUD stores synced=0 in SQLite and syncs photo + item to cloud', () async {
    final cat = await itemRepo.createCategory(name: 'Elektronik');
    expect(cat.synced, isFalse);

    final photoBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
    final createdItem = await itemRepo.saveItemLocal(
      name: 'Scanner QR',
      sku: 'ELK-900',
      categoryId: cat.id,
      unit: 'unit',
      stock: 10,
      minStock: 3,
      imageBytes: photoBytes,
      imageFileName: 'scanner.png',
    );

    expect(createdItem.synced, isFalse);
    expect(createdItem.localImagePath, isNotNull);
    expect(await imageStorage.exists(createdItem.localImagePath), isTrue);

    final pendingBefore = await dbHelper.getPendingCounts(userId);
    expect(pendingBefore.categories, 1);
    expect(pendingBefore.items, 1);
    expect(pendingBefore.photos, 1);
    expect(pendingBefore.totalPending, 2);

    // Simulasikan gagal upload foto pertama kali -> foto lokal TIDAK boleh dihapus!
    cloud.failPhotoUpload = true;
    final failedResult = await syncRepo.syncAll();
    expect(failedResult.phase, SyncStatePhase.partialError);
    expect(failedResult.failedCount, 1);
    expect(await imageStorage.exists(createdItem.localImagePath), isTrue);

    final stillPendingItem = await dbHelper.getItemById(createdItem.id);
    expect(stillPendingItem?.synced, isFalse);
    expect(stillPendingItem?.localImagePath, createdItem.localImagePath);

    // Coba lagi saat upload pulih -> sukses, synced=1, imageUrl terisi, foto lokal dibersihkan.
    cloud.failPhotoUpload = false;
    final successResult = await syncRepo.syncAll();
    expect(successResult.phase, SyncStatePhase.success);
    expect(successResult.uploadedPhotosCount, 1);
    expect(cloud.uploadCalls, 1);

    final syncedItem = await dbHelper.getItemById(createdItem.id);
    expect(syncedItem?.synced, isTrue);
    expect(syncedItem?.imageUrl, isNotNull);
    expect(syncedItem?.localImagePath, isNull);
    expect(await imageStorage.exists(createdItem.localImagePath), isFalse);

    // Sync ulang tidak mengunggah ulang foto yang sudah synced!
    await syncRepo.syncAll();
    expect(cloud.uploadCalls, 1);
  });

  test('Offline stock transactions enforce non-negative stock and sync idempotently', () async {
    final item = await itemRepo.saveItemLocal(
      name: 'Kertas A4',
      sku: 'ATK-101',
      unit: 'rim',
      stock: 10,
      minStock: 2,
    );
    await syncRepo.syncAll();

    // Stok masuk 5 offline -> stok lokal jadi 15, synced=0
    final txIn = await txRepo.recordStockIn(
      itemId: item.id,
      jumlah: 5,
      tanggal: DateTime.now(),
      catatan: 'Restock offline',
    );
    expect(txIn.synced, isFalse);
    expect((await dbHelper.getItemById(item.id))?.stock, 15);

    // Stok keluar 20 offline -> ditolak (tidak boleh negatif)
    await expectLater(
      txRepo.recordStockOut(
        itemId: item.id,
        jumlah: 20,
        tanggal: DateTime.now(),
      ),
      throwsA(isA<StateError>()),
    );
    expect((await dbHelper.getItemById(item.id))?.stock, 15);

    // Stok keluar 4 offline -> stok lokal jadi 11
    final txOut = await txRepo.recordStockOut(
      itemId: item.id,
      jumlah: 4,
      tanggal: DateTime.now(),
      catatan: 'Pemakaian gudang',
    );
    expect((await dbHelper.getItemById(item.id))?.stock, 11);

    // ReportRepository membaca data lokal secara offline-first
    final reportRepo = ReportRepository(
      supabaseService: fakeSupabase,
      localStore: dbHelper,
    );
    final reportData = await reportRepo.fetchReportData(
      dateRange: ReportDateRange.fromPeriod(ReportPeriodType.today),
    );
    expect(reportData.items.length, 1);
    expect(reportData.transactions.length, 2);

    // Sync ke cloud -> stok cloud jadi 11 dan 2 transaksi tersimpan
    final res1 = await syncRepo.syncAll();
    expect(res1.phase, SyncStatePhase.success);
    expect(cloud.items[item.id]?.stock, 11);
    expect(cloud.transactions.length, 2);
    expect(cloud.txRpcCalls, 2);

    // Uji idempotensi: jika transaksi lokal ditandai belum sinkron lagi,
    // push ulang tidak memproses RPC dua kali & stok tetap 11!
    await dbHelper.upsertTransaction(txOut.copyWith(synced: false));
    await syncRepo.syncAll();
    expect(cloud.txRpcCalls, 2);
    expect(cloud.items[item.id]?.stock, 11);
  });

  test('Conflict resolution preserves newer updated_at and records unresolved conflicts', () async {
    final now = DateTime.now().toUtc();
    final item = await itemRepo.saveItemLocal(
      name: 'Printer Thermal',
      sku: 'PRT-01',
      unit: 'unit',
      stock: 5,
      minStock: 2,
    );
    await syncRepo.syncAll();

    // Simulasikan server memiliki pembaruan lebih baru (+5 menit)
    final remoteNewer = cloud.items[item.id]!.copyWith(
      name: 'Printer Thermal Pro',
      rackLocation: 'Rak Z-9',
      updatedAt: now.add(const Duration(minutes: 5)),
    );
    cloud.items[item.id] = remoteNewer;

    // Lokal memiliki edit dengan timestamp lebih lama (-1 menit dari sekarang / lebih lama dari remote)
    await dbHelper.upsertItem(
      item.copyWith(
        name: 'Printer Lama Lokal',
        synced: false,
        updatedAt: now,
      ),
    );

    final conflictSync = await syncRepo.syncAll();
    expect(conflictSync.conflicts.length, 1);
    expect(conflictSync.conflicts.first.resolution, 'remote_wins');

    // Data server yang lebih baru tidak tertimpa!
    expect(cloud.items[item.id]?.name, 'Printer Thermal Pro');
    final localAfter = await dbHelper.getItemById(item.id);
    expect(localAfter?.name, 'Printer Thermal Pro');
    expect(localAfter?.synced, isTrue);

    // Simulasikan konflik stok keluar tidak cukup di server saat offline sync
    cloud.items[item.id] = cloud.items[item.id]!.copyWith(stock: 1);
    await dbHelper.upsertItem(
      localAfter!.copyWith(stock: 5, synced: true),
    );
    await txRepo.recordStockOut(
      itemId: item.id,
      jumlah: 4,
      tanggal: DateTime.now(),
    );

    final outConflict = await syncRepo.syncAll();
    expect(outConflict.failedCount, 1);
    final unresolved = await dbHelper.getConflicts(userId, unresolvedOnly: true);
    expect(
      unresolved.any((c) => c.conflictType == 'insufficient_stock_on_sync'),
      isTrue,
    );
  });

  test('Concurrent sync lock prevents duplicate sync and Connectivity triggers auto-sync', () async {
    await itemRepo.saveItemLocal(
      name: 'Lakban Bening',
      sku: 'KMS-01',
      unit: 'roll',
      stock: 30,
      minStock: 5,
    );

    cloud.artificialDelay = const Duration(milliseconds: 80);

    // Jalankan dua sync bersamaan -> yang kedua harus dilewati karena lock aktif
    final results = await Future.wait([
      syncRepo.syncAll(),
      syncRepo.syncAll(),
    ]);
    expect(results.where((r) => r.skippedBecauseLocked).length, 1);
    expect(results.where((r) => !r.skippedBecauseLocked).length, 1);
    cloud.artificialDelay = Duration.zero;

    // Uji auto-sync saat internet kembali tersedia melalui SyncController
    final fakeConnDriver = _FakeConnectivityDriver()..currentOnline = false;
    final connService = ConnectivityService(driver: fakeConnDriver);
    await connService.initialize();

    final syncController = SyncController(
      syncRepository: syncRepo,
      connectivityService: connService,
      supabaseService: fakeSupabase,
    );
    syncController.onInit();

    await itemRepo.saveItemLocal(
      name: 'Kardus Packing',
      sku: 'KMS-02',
      unit: 'pcs',
      stock: 50,
      minStock: 10,
    );
    await syncController.refreshPendingStatus(userId: userId);
    expect(syncController.pendingCount.value, 1);

    // Internet kembali online -> worker memicu syncNow otomatis
    fakeConnDriver.emit(true);
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!syncController.isSyncing.value &&
          syncController.pendingCount.value == 0 &&
          syncController.lastSyncAt.value != null) {
        break;
      }
    }

    expect(syncController.pendingCount.value, 0);
    expect(syncController.lastSyncAt.value, isNotNull);
    expect(cloud.items.length, 2);

    syncController.onClose();
    connService.onClose();
    await fakeConnDriver.dispose();
  });
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:inventory_pro/app/routes/app_pages.dart';
import 'package:inventory_pro/app/routes/app_routes.dart';
import 'package:inventory_pro/data/models/item_model.dart';
import 'package:inventory_pro/data/models/stock_transaction_model.dart';
import 'package:inventory_pro/data/remote/supabase_service.dart';
import 'package:inventory_pro/data/repositories/item_repository.dart';
import 'package:inventory_pro/data/repositories/stock_transaction_repository.dart';
import 'package:inventory_pro/data/services/image_picker_service.dart';
import 'package:inventory_pro/main.dart';
import 'package:inventory_pro/modules/auth/controllers/auth_controller.dart';
import 'package:inventory_pro/modules/items/controllers/item_controller.dart';
import 'package:inventory_pro/modules/transactions/controllers/stock_transaction_controller.dart';

class _FakeItemRepository extends ItemRepository {
  _FakeItemRepository(this._store);

  final List<ItemModel> _store;

  @override
  Future<List<ItemModel>> fetchItems({String? userId}) async =>
      List<ItemModel>.from(_store);

  @override
  Future<ItemModel> saveItemLocal({
    ItemModel? editingItem,
    required String name,
    required String sku,
    String? categoryId,
    String? categoryName,
    required String unit,
    required int stock,
    required int minStock,
    String? rackLocation,
    double? latitude,
    double? longitude,
    String? locationAddress,
    String? locationStreet,
    String? locationVillage,
    String? locationDistrict,
    String? locationCity,
    String? locationProvince,
    String? locationPostalCode,
    bool clearLocation = false,
    Uint8List? imageBytes,
    String? imageFileName,
    bool removeExistingImage = false,
    String? userId,
  }) async {
    final updated = (editingItem ??
            ItemModel(
              id: 'item-new',
              userId: userId ?? 'user-1',
              name: name,
              sku: sku,
              unit: unit,
              stock: stock,
              minStock: minStock,
            ))
        .copyWith(
          name: name.trim(),
          sku: sku.trim(),
          unit: unit.trim(),
          minStock: minStock,
          rackLocation: rackLocation?.trim(),
          latitude: latitude,
          longitude: longitude,
          locationAddress: locationAddress?.trim(),
          locationStreet: locationStreet?.trim(),
          locationVillage: locationVillage?.trim(),
          locationDistrict: locationDistrict?.trim(),
          locationCity: locationCity?.trim(),
          locationProvince: locationProvince?.trim(),
          locationPostalCode: locationPostalCode?.trim(),
          clearLocation: clearLocation,
          synced: true,
        );
    final idx = _store.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _store[idx] = updated;
    } else {
      _store.insert(0, updated);
    }
    return updated;
  }
}

class _FakeStockTransactionRepository extends StockTransactionRepository {
  _FakeStockTransactionRepository(this._items, this._transactions);

  final List<ItemModel> _items;
  final List<StockTransactionModel> _transactions;

  @override
  Future<List<StockTransactionModel>> fetchTransactions({String? userId}) async =>
      List<StockTransactionModel>.from(_transactions);

  @override
  Future<StockTransactionModel> recordStockIn({
    required String itemId,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
    String? userId,
    String? userName,
  }) async {
    final idx = _items.indexWhere((e) => e.id == itemId);
    final item = _items[idx];
    _items[idx] = item.copyWith(stock: item.stock + jumlah, hasTransactions: true);
    final tx = StockTransactionModel(
      id: 'tx-${_transactions.length + 1}',
      itemId: itemId,
      userId: item.userId,
      tipe: StockTransactionType.inType,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: catatan,
      userName: 'Tester',
      itemName: item.name,
      itemSku: item.sku,
      itemUnit: item.unit,
    );
    _transactions.insert(0, tx);
    return tx;
  }

  @override
  Future<StockTransactionModel> recordStockOut({
    required String itemId,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
    String? userId,
    String? userName,
  }) async {
    final idx = _items.indexWhere((e) => e.id == itemId);
    final item = _items[idx];
    if (item.stock < jumlah) {
      throw StateError('Stok tidak mencukupi.');
    }
    _items[idx] = item.copyWith(stock: item.stock - jumlah, hasTransactions: true);
    final tx = StockTransactionModel(
      id: 'tx-${_transactions.length + 1}',
      itemId: itemId,
      userId: item.userId,
      tipe: StockTransactionType.outType,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: catatan,
      userName: 'Tester',
      itemName: item.name,
      itemSku: item.sku,
      itemUnit: item.unit,
    );
    _transactions.insert(0, tx);
    return tx;
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<SupabaseService>(SupabaseService(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<ImagePickerService>(ImagePickerService(), permanent: true);
    Get.put<ItemRepository>(ItemRepository(), permanent: true);
    Get.put<ItemController>(ItemController(), permanent: true);
    Get.put<StockTransactionRepository>(
      StockTransactionRepository(),
      permanent: true,
    );
    Get.put<StockTransactionController>(
      StockTransactionController(),
      permanent: true,
    );
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('Counter increments smoke test on existing MyHomePage', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const GetMaterialApp(home: MyHomePage(title: 'Flutter Demo Home Page')),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('Login validation and navigation to Register page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.login, getPages: AppPages.pages),
    );

    expect(find.text('InventoryPro'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    // Submit empty login form -> shows validation errors
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);

    // Navigate to Register page
    await tester.tap(find.text('Daftar di sini'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun InventoryPro'), findsOneWidget);

    // Submit empty register form -> shows all 4 validation errors
    await tester.tap(find.text('Daftar'));
    await tester.pump();

    expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
    expect(find.text('Konfirmasi password wajib diisi.'), findsOneWidget);

    // Password strength indicator updates visually as user types
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      '123',
    );
    await tester.pump();
    expect(find.text('Kekuatan Password'), findsOneWidget);
    expect(find.text('Terlalu pendek (min. 6 karakter)'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'InventoryPro2026!',
    );
    await tester.pump();
    expect(find.text('Sangat Kuat'), findsOneWidget);
  });

  testWidgets('ItemListPage empty state and ItemFormPage validation', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.items, getPages: AppPages.pages),
    );

    expect(find.text('Daftar Barang'), findsOneWidget);
    expect(find.text('Belum ada barang'), findsOneWidget);

    await tester.tap(find.text('Tambah Barang').first);
    await tester.pumpAndSettle();

    expect(find.text('Tambah Barang'), findsOneWidget);

    await tester.ensureVisible(find.text('Simpan Barang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Barang'));
    await tester.pump();

    expect(find.text('Nama barang wajib diisi.'), findsOneWidget);
    expect(find.text('SKU atau kode barang wajib diisi.'), findsOneWidget);
    expect(find.text('Satuan wajib diisi.'), findsOneWidget);
  });

  testWidgets('Wide desktop layout fills 100% screen on Login and Register', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1366, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.login, getPages: AppPages.pages),
    );

    expect(find.text('InventoryPro'), findsOneWidget);
    expect(find.text('Ringkasan Gudang Real-Time'), findsNothing);
    expect(find.text('Cloud Inventory'), findsOneWidget);
    expect(find.text('Pelacakan SKU & Rak'), findsOneWidget);
    expect(find.text('Selamat Datang'), findsOneWidget);

    // Verify full 100vw x 100vh coverage (no outer margin box)
    final scaffoldSize = tester.getSize(find.byType(Scaffold));
    expect(scaffoldSize, const Size(1366, 768));

    // Also verify 1280x720 compact laptop height on RegisterPage
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    await tester.tap(find.text('Daftar di sini'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun InventoryPro'), findsOneWidget);
    expect(tester.getSize(find.byType(Scaffold)), const Size(1280, 720));
  });

  testWidgets('Mobile phone layout renders cleanly on Login and Register', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.login, getPages: AppPages.pages),
    );
    await tester.pumpAndSettle();

    expect(find.text('InventoryPro'), findsOneWidget);
    expect(find.text('Cloud Inventory'), findsOneWidget);
    expect(find.text('Sistem Gudang Cloud'), findsOneWidget);
    expect(find.text('Selamat Datang'), findsOneWidget);
    expect(find.text('Pelacakan SKU & Rak'), findsOneWidget);
    expect(find.text('Sinkronisasi Cloud'), findsOneWidget);
    expect(
      find.text('Enkripsi Sesi & Row Level Security Aktif'),
      findsOneWidget,
    );

    // Ensure hero copy stays completely above the white form card pill
    final subtitleBottom = tester
        .getBottomLeft(
          find.text(
            'Lacak ribuan SKU dan kelola transaksi masuk & keluar secara real-time.',
          ),
        )
        .dy;
    final badgeTop = tester.getTopLeft(find.text('Sistem Gudang Cloud')).dy;
    expect(subtitleBottom, lessThan(badgeTop));

    await tester.tap(find.text('Daftar di sini'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun InventoryPro'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
  });

  testWidgets('DashboardPage renders cleanly on mobile and wide desktop', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.dashboard, getPages: AppPages.pages),
    );

    expect(find.text('Dashboard InventoryPro'), findsOneWidget);
    expect(find.byKey(const ValueKey('dashboard_live_clock')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d{2}:\d{2}:\d{2}$')), findsOneWidget);
    expect(
      find.textContaining(
        RegExp(r'^(Senin|Selasa|Rabu|Kamis|Jumat|Sabtu|Minggu)$'),
      ),
      findsOneWidget,
    );
    expect(find.text('Ringkasan Stok Barang'), findsOneWidget);
    expect(find.text('Total Produk'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1200, 900));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const ValueKey('dashboard_live_clock')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d{2}:\d{2}:\d{2}$')), findsOneWidget);
    expect(find.text('Perlu Perhatian Stok'), findsOneWidget);
    expect(find.text('Barang Terbaru'), findsOneWidget);
    expect(find.text('Manajemen Barang & Stok'), findsOneWidget);
    expect(find.text('Total Stok Tersedia'), findsOneWidget);
    expect(find.text('Barang Masuk Hari Ini'), findsOneWidget);
    expect(find.text('Barang Keluar Hari Ini'), findsOneWidget);
  });

  test('ImagePickerService validates file type and max 5 MB size', () {
    final service = ImagePickerService();

    // Valid PNG header
    final pngBytes = Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
    ]);
    final valid = service.validateImageBytes(
      bytes: pngBytes,
      fileName: 'produk.png',
    );
    expect(valid.mimeType, 'image/png');

    // Invalid file content
    expect(
      () => service.validateImageBytes(
        bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
        fileName: 'dokumen.pdf',
      ),
      throwsA(isA<ImageSelectionException>()),
    );

    // Oversized file (> 5 MB)
    final oversized = Uint8List(ImagePickerService.maxFileSizeBytes + 1);
    oversized[0] = 0xFF;
    oversized[1] = 0xD8;
    oversized[2] = 0xFF;
    expect(
      () =>
          service.validateImageBytes(bytes: oversized, fileName: 'besar.jpg'),
      throwsA(isA<ImageSelectionException>()),
    );
  });

  test('ItemRepository validates URLs and extracts storage paths', () {
    expect(
      ItemRepository.isValidImageUrl(
        'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/123_foto.jpg',
      ),
      isTrue,
    );
    expect(ItemRepository.isValidImageUrl('not-a-url'), isFalse);
    expect(
      ItemRepository.extractStoragePath(
        'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/123_foto.jpg',
      ),
      'user-1/123_foto.jpg',
    );
  });

  testWidgets('ItemFormPage shows photo controls in add mode', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.itemForm, getPages: AppPages.pages),
    );
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1366, 768));
    await tester.pumpAndSettle();
    expect(find.text('Identitas & Kategori Barang'), findsOneWidget);
    expect(find.text('Stok & Lokasi Penyimpanan'), findsOneWidget);
  });

  testWidgets('ItemList, ItemDetail, and ItemForm edit mode show photo UI', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const existingItem = ItemModel(
      id: 'item-1',
      userId: 'user-1',
      name: 'Scanner Barcode',
      sku: 'ELK-001',
      unit: 'unit',
      stock: 10,
      minStock: 2,
      imageUrl:
          'https://lsoggknpjkzjxzzixceb.supabase.co/storage/v1/object/public/item-images/user-1/sample.jpg',
    );
    Get.find<ItemController>().items.add(existingItem);

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.items, getPages: AppPages.pages),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scanner Barcode'), findsOneWidget);
    expect(find.text('Total: 1'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1366, 768));
    await tester.pumpAndSettle();
    expect(find.text('Scanner Barcode'), findsOneWidget);

    await tester.tap(find.text('Scanner Barcode'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Barang'), findsOneWidget);

    await tester.tap(find.text('Edit Barang'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Barang'), findsOneWidget);
    expect(find.text('Ganti Foto'), findsOneWidget);
    expect(find.text('Hapus Foto'), findsOneWidget);
  });

  test('StockTransactionController validates quantities and IN/OUT flow', () async {
    final storeItems = <ItemModel>[
      const ItemModel(
        id: 'item-10',
        userId: 'user-1',
        name: 'Barcode Scanner',
        sku: 'SCN-010',
        unit: 'unit',
        stock: 10,
        minStock: 3,
      ),
    ];
    final storeTx = <StockTransactionModel>[];

    final fakeItemRepo = _FakeItemRepository(storeItems);
    final fakeTxRepo = _FakeStockTransactionRepository(storeItems, storeTx);
    final itemController = ItemController(repository: fakeItemRepo);
    itemController.items.assignAll(storeItems);

    final txController = StockTransactionController(
      repository: fakeTxRepo,
      itemController: itemController,
    );

    expect(txController.validateQuantity('0'), 'Jumlah harus lebih dari 0.');
    expect(
      txController.validateStockOutQuantity('20', 12),
      'Stok tidak mencukupi (tersedia: 12).',
    );

    // 1. Stok awal 10 -> masuk 5 -> 15
    final inOk = await txController.submitStockIn(
      item: storeItems.first,
      jumlah: 5,
      tanggal: DateTime.now(),
      catatan: 'Restock supplier',
    );
    expect(inOk, isTrue);
    expect(storeItems.first.stock, 15);

    // 2. Keluar 3 -> 12
    final outOk = await txController.submitStockOut(
      item: storeItems.first,
      jumlah: 3,
      tanggal: DateTime.now(),
      catatan: 'Pengiriman order',
    );
    expect(outOk, isTrue);
    expect(storeItems.first.stock, 12);

    // 3. Coba keluar 20 -> ditolak, stok tetap 12
    final outRejected = await txController.submitStockOut(
      item: storeItems.first,
      jumlah: 20,
      tanggal: DateTime.now(),
    );
    expect(outRejected, isFalse);
    expect(storeItems.first.stock, 12);

    // Manually sync lists since loadInitialData guards on SupabaseService.isInitialized
    txController.transactions.assignAll(storeTx);
    expect(txController.totalInToday, 5);
    expect(txController.totalOutToday, 3);

    txController.selectedTypeFilter.value = StockTransactionType.outType;
    expect(txController.filteredTransactions.length, 1);
    expect(txController.filteredTransactions.first.jumlah, 3);
  });

  testWidgets('StockTransactionPage switches IN/OUT and warns on insufficient stock', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const item = ItemModel(
      id: 'item-1',
      userId: 'user-1',
      name: 'Printer Thermal',
      sku: 'PRT-001',
      unit: 'unit',
      stock: 10,
      minStock: 2,
    );
    Get.find<ItemController>().items.add(item);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: Routes.stockTransaction,
        getPages: AppPages.pages,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Form Stok Masuk'), findsOneWidget);

    await tester.tap(find.text('Stok Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Form Stok Keluar'), findsOneWidget);

    // Select item from dropdown
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Printer Thermal').last);
    await tester.pumpAndSettle();

    // Verify live stock estimation card & action buttons
    expect(find.text('Estimasi Setelah Transaksi'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);

    // Enter 20 (> available 10) -> insufficient stock warning appears
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Stok Keluar *'),
      '20',
    );
    await tester.pump();

    expect(
      find.textContaining('Stok tidak mencukupi. Tersedia 10 unit'),
      findsOneWidget,
    );

    // Also verify full-screen laptop layout renders cleanly without constraint gaps
    await tester.binding.setSurfaceSize(const Size(1366, 768));
    await tester.pumpAndSettle();
    expect(find.text('Operasional Stok Keluar Gudang'), findsOneWidget);
    expect(find.text('Aktivitas Terbaru'), findsOneWidget);
  });

  testWidgets('TransactionHistoryPage shows empty state and transaction items', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: Routes.transactionHistory,
        getPages: AppPages.pages,
      ),
    );
    expect(find.text('Belum ada riwayat transaksi'), findsOneWidget);

    Get.find<StockTransactionController>().transactions.add(
      StockTransactionModel(
        id: 'tx-1',
        itemId: 'item-1',
        userId: 'user-1',
        tipe: StockTransactionType.inType,
        jumlah: 5,
        tanggal: DateTime(2026, 12, 5, 10, 30),
        catatan: 'Restock awal',
        userName: 'Vallentino',
        itemName: 'Printer Thermal',
        itemSku: 'PRT-001',
        itemUnit: 'unit',
      ),
    );
    await tester.pump();

    expect(find.text('Printer Thermal'), findsOneWidget);
    expect(find.text('+5 unit (IN)'), findsOneWidget);
    expect(find.text('Dicatat oleh: Vallentino'), findsOneWidget);
  });

  testWidgets('ItemFormPage shows Edit Barang Berhasil dialog after editing item', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const existingItem = ItemModel(
      id: 'item-edit-1',
      userId: 'user-1',
      name: 'Scanner Lama',
      sku: 'SCN-001',
      unit: 'unit',
      stock: 10,
      minStock: 2,
    );
    final fakeRepo = _FakeItemRepository([existingItem]);
    Get.delete<ItemController>(force: true);
    Get.delete<ItemRepository>(force: true);
    Get.put<ItemRepository>(fakeRepo, permanent: true);
    final ctrl = Get.put<ItemController>(
      ItemController(repository: fakeRepo),
      permanent: true,
    );
    ctrl.items.assignAll([existingItem]);

    await tester.pumpWidget(
      GetMaterialApp(initialRoute: Routes.items, getPages: AppPages.pages),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scanner Lama'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Barang'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Barang *'),
      'Scanner Baru',
    );
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Barang Berhasil'), findsOneWidget);
    expect(
      find.textContaining('Perubahan pada "Scanner Baru" (SCN-001)'),
      findsOneWidget,
    );

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.text('Scanner Baru'), findsOneWidget);
  });
}

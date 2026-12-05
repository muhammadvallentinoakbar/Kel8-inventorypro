import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../local/local_inventory_store.dart';
import '../local/local_store_factory.dart';
import '../models/item_model.dart';
import '../models/sync_models.dart';
import '../remote/supabase_service.dart';
import '../services/local_image_storage.dart';
import 'item_repository.dart';
import 'stock_transaction_repository.dart';

/// Repository pusat untuk sinkronisasi dua arah antara SQLite lokal dan Supabase
/// (Categories, Items + Foto Storage, Stock Transactions, dan Profil Pengguna).
///
/// Fitur keamanan & keandalan:
/// - Mutex internal mencegah sinkronisasi ganda berjalan bersamaan.
/// - Push berurutan: Categories -> Items (+ Photo Upload) -> Stock Transactions.
/// - Penanganan konflik berbasis `updated_at` dan pencatatan konflik ke `sync_conflicts`.
/// - Idempotensi transaksi stok via UUID stabil (`p_id`).
/// - Foto lokal hanya dihapus setelah upload Storage dan update tabel `items` berhasil.
class SyncRepository {
  SyncRepository({
    SupabaseService? supabaseService,
    LocalInventoryStore? localStore,
    ItemRepository? itemRepository,
    StockTransactionRepository? transactionRepository,
    LocalImageStorage? localImageStorage,
  }) : _supabaseService = supabaseService ?? SupabaseService.to,
       _localStore = localStore ?? createDefaultLocalInventoryStore(),
       _localImageStorage = localImageStorage ?? const LocalImageStorage(),
       _itemRepository =
           itemRepository ??
           ItemRepository(
             supabaseService: supabaseService ?? SupabaseService.to,
             localStore: localStore,
             localImageStorage: localImageStorage,
           ),
       _transactionRepository =
           transactionRepository ??
           StockTransactionRepository(
             supabaseService: supabaseService ?? SupabaseService.to,
             localStore: localStore,
           );

  final SupabaseService _supabaseService;
  final LocalInventoryStore _localStore;
  final LocalImageStorage _localImageStorage;
  final ItemRepository _itemRepository;
  final StockTransactionRepository _transactionRepository;

  static const Uuid _uuid = Uuid();
  static const Duration _timestampTolerance = Duration(seconds: 1);

  Future<SyncRunResult>? _inFlightSync;

  bool get isSyncing => _inFlightSync != null;

  /// Mengambil ringkasan jumlah antrean data lokal (`synced = 0`) dan konflik.
  Future<SyncPendingCounts> getPendingCounts(String userId) {
    return _localStore.getPendingCounts(userId);
  }

  /// Mengambil daftar konflik sinkronisasi untuk pengguna.
  Future<List<SyncConflictModel>> getConflicts(
    String userId, {
    bool unresolvedOnly = false,
  }) {
    return _localStore.getConflicts(userId, unresolvedOnly: unresolvedOnly);
  }

  /// Menandai satu catatan konflik sebagai sudah ditinjau/diselesaikan.
  Future<void> resolveConflict(String conflictId) {
    return _localStore.resolveConflict(conflictId);
  }

  /// Menghapus catatan konflik yang sudah diselesaikan.
  Future<void> clearResolvedConflicts(String userId) {
    return _localStore.clearResolvedConflicts(userId);
  }

  /// Menyinkronkan data pengguna dari Supabase Auth ke tabel lokal `users`.
  Future<void> syncAuthenticatedUserProfile() async {
    final user = _supabaseService.currentUser;
    if (user == null || user.id.isEmpty) return;

    final fullName = user.userMetadata?['full_name']?.toString().trim();
    final role = user.userMetadata?['role']?.toString().trim();

    await _localStore.upsertUserProfile(
      id: user.id,
      email: user.email ?? '-',
      fullName: (fullName != null && fullName.isNotEmpty) ? fullName : null,
      role: (role != null && role.isNotEmpty) ? role : 'Admin',
    );
  }

  /// Menjalankan sinkronisasi penuh dengan proteksi lock agar tidak tumpang tindih.
  ///
  /// Jika sinkronisasi sedang berjalan, pemanggil menunggu siklus aktif selesai
  /// atau menerima penanda [SyncRunResult.skippedBecauseLocked].
  Future<SyncRunResult> syncAll({bool joinIfRunning = false}) async {
    final existing = _inFlightSync;
    if (existing != null) {
      if (joinIfRunning) {
        return existing;
      }
      return SyncRunResult(
        phase: SyncStatePhase.syncing,
        successCount: 0,
        failedCount: 0,
        pulledCount: 0,
        uploadedPhotosCount: 0,
        conflicts: const [],
        errors: const [],
        finishedAt: DateTime.now(),
        skippedBecauseLocked: true,
      );
    }

    final future = _executeSyncAll();
    _inFlightSync = future;
    try {
      return await future;
    } finally {
      _inFlightSync = null;
    }
  }

  Future<SyncRunResult> _executeSyncAll() async {
    final user = _supabaseService.currentUser;
    if (user == null || user.id.isEmpty) {
      return SyncRunResult(
        phase: SyncStatePhase.error,
        successCount: 0,
        failedCount: 0,
        pulledCount: 0,
        uploadedPhotosCount: 0,
        conflicts: const [],
        errors: const ['Pengguna belum login.'],
        finishedAt: DateTime.now(),
      );
    }

    final userId = user.id;
    int successCount = 0;
    int failedCount = 0;
    int pulledCount = 0;
    int uploadedPhotosCount = 0;
    final conflicts = <SyncConflictModel>[];
    final errors = <String>[];

    try {
      await _localStore.initialize();
      await syncAuthenticatedUserProfile();

      // 1. Push & Pull Categories terlebih dahulu (induk dari Items).
      final catPush = await _pushCategories(userId, conflicts, errors);
      successCount += catPush.success;
      failedCount += catPush.failed;

      pulledCount += await _pullCategories(userId, conflicts);

      // 2. Push Items + Upload Foto Lokal ke Storage (induk dari Stock Transactions).
      final itemPush = await _pushItems(userId, conflicts, errors);
      successCount += itemPush.success;
      failedCount += itemPush.failed;
      uploadedPhotosCount += itemPush.uploadedPhotos;

      // 3. Push Stock Transactions secara kronologis & idempoten.
      final txPush = await _pushTransactions(userId, conflicts, errors);
      successCount += txPush.success;
      failedCount += txPush.failed;

      // 4. Pull Items & Stock Transactions dari Supabase untuk sinkronisasi terbaru.
      pulledCount += await _pullItems(userId, conflicts);
      pulledCount += await _pullTransactions(userId);
    } catch (e) {
      failedCount++;
      errors.add(_describeError(e));
    }

    final phase = errors.isEmpty && failedCount == 0
        ? SyncStatePhase.success
        : (successCount > 0 || pulledCount > 0)
        ? SyncStatePhase.partialError
        : SyncStatePhase.error;

    return SyncRunResult(
      phase: phase,
      successCount: successCount,
      failedCount: failedCount,
      pulledCount: pulledCount,
      uploadedPhotosCount: uploadedPhotosCount,
      conflicts: conflicts,
      errors: errors,
      finishedAt: DateTime.now(),
    );
  }

  Future<({int success, int failed})> _pushCategories(
    String userId,
    List<SyncConflictModel> conflicts,
    List<String> errors,
  ) async {
    int success = 0;
    int failed = 0;

    final unsynced = await _localStore.getUnsyncedCategories(userId);
    for (final local in unsynced) {
      try {
        final remoteById = await _itemRepository.fetchRemoteCategoryById(
          local.id,
        );
        if (remoteById != null) {
          if (_isStrictlyNewer(remoteById.updatedAt, local.updatedAt)) {
            final conflict = SyncConflictModel(
              id: _uuid.v4(),
              userId: userId,
              entityType: 'category',
              entityId: local.id,
              entityLabel: local.name,
              conflictType: 'newer_remote_category',
              localUpdatedAt: local.updatedAt,
              remoteUpdatedAt: remoteById.updatedAt,
              resolution: 'remote_wins',
              message:
                  'Kategori "${remoteById.name}" di server lebih baru dan dipertahankan.',
              resolved: true,
              createdAt: DateTime.now().toUtc(),
            );
            await _localStore.addConflict(conflict);
            conflicts.add(conflict);
            await _localStore.upsertCategory(remoteById.copyWith(synced: true));
            success++;
            continue;
          }

          final saved = await _itemRepository.upsertRemoteCategory(local);
          await _localStore.upsertCategory(saved.copyWith(synced: true));
          success++;
          continue;
        }

        // Cek apakah kategori dengan nama yang sama sudah ada di server (unique constraint).
        final remoteByName = await _itemRepository.fetchRemoteCategoryByName(
          local.name,
        );
        if (remoteByName != null) {
          await _localStore.replaceCategoryId(
            userId: userId,
            oldId: local.id,
            remoteCategory: remoteByName,
          );
          final conflict = SyncConflictModel(
            id: _uuid.v4(),
            userId: userId,
            entityType: 'category',
            entityId: remoteByName.id,
            entityLabel: local.name,
            conflictType: 'duplicate_category_name',
            localUpdatedAt: local.updatedAt,
            remoteUpdatedAt: remoteByName.updatedAt,
            resolution: 'merged_by_name',
            message:
                'Kategori "${local.name}" digabungkan dengan kategori yang sudah ada di cloud.',
            resolved: true,
            createdAt: DateTime.now().toUtc(),
          );
          await _localStore.addConflict(conflict);
          conflicts.add(conflict);
          success++;
          continue;
        }

        final saved = await _itemRepository.upsertRemoteCategory(local);
        await _localStore.upsertCategory(saved.copyWith(synced: true));
        success++;
      } catch (e) {
        failed++;
        errors.add('Kategori "${local.name}": ${_describeError(e)}');
      }
    }

    return (success: success, failed: failed);
  }

  Future<int> _pullCategories(
    String userId,
    List<SyncConflictModel> conflicts,
  ) async {
    int pulled = 0;
    final remoteList = await _itemRepository.fetchRemoteCategories();
    for (final remote in remoteList) {
      final local = await _localStore.getCategoryById(remote.id);
      if (local == null) {
        await _localStore.upsertCategory(remote.copyWith(synced: true));
        pulled++;
        continue;
      }

      if (local.synced) {
        if (_isDifferentTimestamp(remote.updatedAt, local.updatedAt) ||
            remote.name != local.name ||
            remote.description != local.description) {
          await _localStore.upsertCategory(remote.copyWith(synced: true));
          pulled++;
        }
      } else if (_isStrictlyNewer(remote.updatedAt, local.updatedAt)) {
        final conflict = SyncConflictModel(
          id: _uuid.v4(),
          userId: userId,
          entityType: 'category',
          entityId: remote.id,
          entityLabel: remote.name,
          conflictType: 'newer_remote_category',
          localUpdatedAt: local.updatedAt,
          remoteUpdatedAt: remote.updatedAt,
          resolution: 'remote_wins',
          message: 'Perubahan kategori "${remote.name}" dari cloud lebih baru.',
          resolved: true,
          createdAt: DateTime.now().toUtc(),
        );
        await _localStore.addConflict(conflict);
        conflicts.add(conflict);
        await _localStore.upsertCategory(remote.copyWith(synced: true));
        pulled++;
      }
    }
    return pulled;
  }

  Future<({int success, int failed, int uploadedPhotos})> _pushItems(
    String userId,
    List<SyncConflictModel> conflicts,
    List<String> errors,
  ) async {
    int success = 0;
    int failed = 0;
    int uploadedPhotos = 0;

    final unsynced = await _localStore.getUnsyncedItems(userId);
    for (final local in unsynced) {
      try {
        // A. Hapus / nonaktifkan barang yang ditandai dihapus secara offline.
        if (local.isDeleted) {
          final remote = await _itemRepository.fetchRemoteItemById(local.id);
          if (remote != null) {
            await _itemRepository.deleteOrDeactivateItem(remote);
          }
          if (local.localImagePath != null &&
              local.localImagePath!.isNotEmpty) {
            await _localImageStorage.deleteImage(local.localImagePath);
          }
          await _localStore.deleteItemHard(local.id);
          success++;
          continue;
        }

        final remote = await _itemRepository.fetchRemoteItemById(local.id);

        // B. Cek konflik timestamp jika item sudah ada di cloud.
        if (remote != null &&
            _isStrictlyNewer(remote.updatedAt, local.updatedAt)) {
          final conflict = SyncConflictModel(
            id: _uuid.v4(),
            userId: userId,
            entityType: 'item',
            entityId: local.id,
            entityLabel: '${local.name} (${local.sku})',
            conflictType: 'newer_remote_item',
            localUpdatedAt: local.updatedAt,
            remoteUpdatedAt: remote.updatedAt,
            resolution: 'remote_wins',
            message:
                'Data barang "${remote.name}" di server lebih baru daripada perubahan lokal. Data server dipertahankan.',
            resolved: false,
            createdAt: DateTime.now().toUtc(),
          );
          await _localStore.addConflict(conflict);
          conflicts.add(conflict);

          // Pertahankan data server yang lebih baru tanpa menimpa.
          await _localStore.upsertItem(
            remote.copyWith(
              synced: true,
              clearLocalImagePath: true,
              pendingImageDelete: false,
              clearSyncError: true,
            ),
          );
          if (local.localImagePath != null &&
              local.localImagePath!.isNotEmpty) {
            await _localImageStorage.deleteImage(local.localImagePath);
          }
          success++;
          continue;
        }

        // C. Cek tabrakan SKU jika ini barang baru yang belum ada di cloud.
        if (remote == null) {
          final sameSku = await _itemRepository.fetchRemoteItemBySku(local.sku);
          if (sameSku != null && sameSku.id != local.id) {
            final msg =
                'SKU "${local.sku}" sudah digunakan di server oleh "${sameSku.name}". Ubah SKU lokal untuk melanjutkan sinkronisasi.';
            final conflict = SyncConflictModel(
              id: _uuid.v4(),
              userId: userId,
              entityType: 'item',
              entityId: local.id,
              entityLabel: '${local.name} (${local.sku})',
              conflictType: 'duplicate_sku',
              localUpdatedAt: local.updatedAt,
              remoteUpdatedAt: sameSku.updatedAt,
              resolution: 'manual_required',
              message: msg,
              resolved: false,
              createdAt: DateTime.now().toUtc(),
            );
            await _localStore.addConflict(conflict);
            conflicts.add(conflict);
            await _localStore.markItemSyncError(local.id, msg);
            failed++;
            errors.add(msg);
            continue;
          }
        }

        // D. Upload foto lokal jika ada dan belum diunggah.
        String? resolvedImageUrl = local.pendingImageDelete
            ? null
            : local.imageUrl;
        final pendingLocalPath = local.localImagePath;
        bool uploadedNewPhoto = false;

        if (pendingLocalPath != null && pendingLocalPath.trim().isNotEmpty) {
          final bytes = await _localImageStorage.readImageBytes(
            pendingLocalPath,
          );
          if (bytes == null || bytes.isEmpty) {
            const msg =
                'File foto lokal tidak ditemukan untuk diunggah. Pilih ulang foto jika diperlukan.';
            await _localStore.markItemSyncError(local.id, msg);
            failed++;
            errors.add('Barang "${local.name}": $msg');
            continue;
          }
          final fileName = _extractFileName(pendingLocalPath);
          resolvedImageUrl = await _itemRepository.uploadItemImage(
            bytes: bytes,
            fileName: fileName,
          );
          uploadedNewPhoto = true;
          uploadedPhotos++;
        }

        // E. Simpan record ke Supabase (hanya kirim `stock` saat create baru;
        //    update tidak menimpa stok agar transaksi stok tetap menjadi sumber kebenaran).
        final itemPayload = local.copyWith(imageUrl: resolvedImageUrl);
        final ItemModel savedRemote;
        if (remote == null) {
          savedRemote = await _itemRepository.createItem(itemPayload);
        } else {
          savedRemote = await _itemRepository.updateItem(
            itemPayload,
            includeStock: false,
          );
        }

        // F. Setelah cloud DB berhasil diperbarui, tandai synced = 1 & bersihkan foto lokal/lama.
        final oldRemoteImage = remote?.imageUrl;
        await _localStore.markItemSynced(
          local.id,
          imageUrl: savedRemote.imageUrl,
          clearImageUrl: savedRemote.imageUrl == null,
          clearLocalImagePath: true,
          clearPendingImageDelete: true,
          updatedAt: savedRemote.updatedAt,
        );

        if (pendingLocalPath != null && pendingLocalPath.isNotEmpty) {
          await _localImageStorage.deleteImage(pendingLocalPath);
        }
        if ((uploadedNewPhoto || local.pendingImageDelete) &&
            oldRemoteImage != null &&
            oldRemoteImage.isNotEmpty &&
            oldRemoteImage != savedRemote.imageUrl) {
          try {
            await _itemRepository.deleteItemImage(oldRemoteImage);
          } catch (_) {
            // Penghapusan foto lama di Storage bersifat best-effort.
          }
        }

        success++;
      } catch (e) {
        final msg = _describeError(e);
        await _localStore.markItemSyncError(local.id, msg);
        failed++;
        errors.add('Barang "${local.name}": $msg');
      }
    }

    return (
      success: success,
      failed: failed,
      uploadedPhotos: uploadedPhotos,
    );
  }

  Future<({int success, int failed})> _pushTransactions(
    String userId,
    List<SyncConflictModel> conflicts,
    List<String> errors,
  ) async {
    int success = 0;
    int failed = 0;

    final unsynced = await _localStore.getUnsyncedTransactions(userId);
    for (final tx in unsynced) {
      try {
        final parentItem = await _localStore.getItemById(tx.itemId);
        if (parentItem == null || !parentItem.synced) {
          const msg =
              'Barang induk belum berhasil disinkronkan. Transaksi akan dicoba kembali otomatis.';
          await _localStore.markTransactionSyncError(tx.id, msg);
          failed++;
          errors.add('Transaksi ${tx.tipe.code} (${tx.jumlah}): $msg');
          continue;
        }

        final remoteTx = await _transactionRepository.pushTransactionRemote(tx);
        await _localStore.markTransactionSynced(
          tx.id,
          userName: remoteTx.userName,
          createdAt: remoteTx.createdAt,
        );
        success++;
      } on PostgrestException catch (e) {
        final msg = _describeError(e);
        if (e.code == 'P0001' || msg.toLowerCase().contains('stok tidak mencukupi')) {
          final conflict = SyncConflictModel(
            id: _uuid.v4(),
            userId: userId,
            entityType: 'stock_transaction',
            entityId: tx.id,
            entityLabel: '${tx.itemName ?? tx.itemId} (${tx.tipe.code} ${tx.jumlah})',
            conflictType: 'insufficient_stock_on_sync',
            localUpdatedAt: tx.createdAt ?? tx.tanggal,
            remoteUpdatedAt: DateTime.now().toUtc(),
            resolution: 'manual_required',
            message:
                'Transaksi keluar ${tx.jumlah} ${tx.itemUnit ?? ''} ditolak server: $msg',
            resolved: false,
            createdAt: DateTime.now().toUtc(),
          );
          await _localStore.addConflict(conflict);
          conflicts.add(conflict);
        }
        await _localStore.markTransactionSyncError(tx.id, msg);
        failed++;
        errors.add('Transaksi ${tx.itemName ?? tx.itemId}: $msg');
      } catch (e) {
        final msg = _describeError(e);
        await _localStore.markTransactionSyncError(tx.id, msg);
        failed++;
        errors.add('Transaksi ${tx.itemName ?? tx.itemId}: $msg');
      }
    }

    return (success: success, failed: failed);
  }

  Future<int> _pullItems(
    String userId,
    List<SyncConflictModel> conflicts,
  ) async {
    int pulled = 0;
    final remoteItems = await _itemRepository.fetchRemoteItems(
      activeOnly: false,
    );
    final unsyncedTxs = await _localStore.getUnsyncedTransactions(userId);
    final pendingDeltaByItem = <String, int>{};
    for (final tx in unsyncedTxs) {
      final delta = tx.isStockIn ? tx.jumlah : -tx.jumlah;
      pendingDeltaByItem[tx.itemId] =
          (pendingDeltaByItem[tx.itemId] ?? 0) + delta;
    }

    final remoteIds = <String>{};
    for (final remote in remoteItems) {
      remoteIds.add(remote.id);
      final local = await _localStore.getItemById(remote.id);
      final pendingDelta = pendingDeltaByItem[remote.id] ?? 0;
      final adjustedStock = (remote.stock + pendingDelta) < 0
          ? 0
          : (remote.stock + pendingDelta);

      if (local == null) {
        await _localStore.upsertItem(
          remote.copyWith(
            stock: adjustedStock,
            synced: true,
            clearLocalImagePath: true,
          ),
        );
        pulled++;
        continue;
      }

      if (local.synced) {
        await _localStore.upsertItem(
          remote.copyWith(
            stock: adjustedStock,
            hasTransactions:
                remote.hasTransactions || pendingDelta != 0 || local.hasTransactions,
            synced: true,
            clearLocalImagePath: true,
          ),
        );
        pulled++;
      } else if (_isStrictlyNewer(remote.updatedAt, local.updatedAt)) {
        final conflict = SyncConflictModel(
          id: _uuid.v4(),
          userId: userId,
          entityType: 'item',
          entityId: remote.id,
          entityLabel: '${remote.name} (${remote.sku})',
          conflictType: 'newer_remote_item',
          localUpdatedAt: local.updatedAt,
          remoteUpdatedAt: remote.updatedAt,
          resolution: 'remote_wins',
          message:
              'Perubahan barang "${remote.name}" dari cloud lebih baru daripada lokal.',
          resolved: false,
          createdAt: DateTime.now().toUtc(),
        );
        await _localStore.addConflict(conflict);
        conflicts.add(conflict);
        await _localStore.upsertItem(
          remote.copyWith(
            stock: adjustedStock,
            synced: true,
            clearLocalImagePath: true,
            pendingImageDelete: false,
            clearSyncError: true,
          ),
        );
        pulled++;
      }
    }

    // Jika barang yang sudah synced dihapus permanen dari cloud oleh perangkat lain,
    // bersihkan salinan lokalnya.
    final localItems = await _localStore.getItems(userId, activeOnly: false);
    for (final local in localItems) {
      if (local.synced && !remoteIds.contains(local.id)) {
        await _localStore.deleteItemHard(local.id);
      }
    }

    return pulled;
  }

  Future<int> _pullTransactions(String userId) async {
    int pulled = 0;
    final remoteTxs = await _transactionRepository.fetchRemoteTransactions();
    for (final remote in remoteTxs) {
      final local = await _localStore.getTransactionById(remote.id);
      if (local == null || !local.synced) {
        await _localStore.upsertTransaction(remote.copyWith(synced: true));
        pulled++;
      }
    }
    return pulled;
  }

  bool _isStrictlyNewer(DateTime? candidate, DateTime? baseline) {
    if (candidate == null) return false;
    if (baseline == null) return true;
    return candidate.toUtc().difference(baseline.toUtc()) > _timestampTolerance;
  }

  bool _isDifferentTimestamp(DateTime? a, DateTime? b) {
    if (a == null && b == null) return false;
    if (a == null || b == null) return true;
    return a.toUtc().difference(b.toUtc()).abs() > _timestampTolerance;
  }

  String _extractFileName(String path) {
    final normalized = path.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    if (idx == -1 || idx == normalized.length - 1) return 'item_photo.jpg';
    return normalized.substring(idx + 1);
  }

  String _describeError(Object error) {
    if (error is PostgrestException) {
      return error.message;
    }
    if (error is StorageException) {
      return error.message;
    }
    if (error is AuthException) {
      return error.message;
    }
    final text = error.toString();
    if (text.toLowerCase().contains('socketexception') ||
        text.toLowerCase().contains('failed host lookup') ||
        text.toLowerCase().contains('connection refused') ||
        text.toLowerCase().contains('clientexception')) {
      return 'Koneksi internet tidak tersedia atau terputus.';
    }
    return text;
  }
}

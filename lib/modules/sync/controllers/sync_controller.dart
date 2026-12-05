import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/sync_models.dart';
import '../../../data/remote/supabase_service.dart';
import '../../../data/repositories/sync_repository.dart';
import '../../../data/services/connectivity_service.dart';
import '../../items/controllers/item_controller.dart';
import '../../reports/controllers/report_controller.dart';
import '../../transactions/controllers/stock_transaction_controller.dart';

/// Controller GetX untuk mengelola sinkronisasi otomatis, sinkronisasi manual,
/// retry kegagalan, status antrean `synced = 0`, dan daftar konflik data.
class SyncController extends GetxController {
  SyncController({
    SyncRepository? syncRepository,
    ConnectivityService? connectivityService,
    SupabaseService? supabaseService,
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _syncRepository = syncRepository ?? Get.find<SyncRepository>(),
       _connectivityService =
           connectivityService ??
           (Get.isRegistered<ConnectivityService>()
               ? Get.find<ConnectivityService>()
               : ConnectivityService()),
       _supabaseService = supabaseService ?? SupabaseService.to,
       _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final SyncRepository _syncRepository;
  final ConnectivityService _connectivityService;
  final SupabaseService _supabaseService;
  final Future<SharedPreferences> Function() _prefsProvider;

  static const String _lastSyncPrefPrefix = 'inventorypro_last_sync_';
  static const String _lastStatsPrefPrefix = 'inventorypro_last_sync_stats_';

  final RxBool isOnline = true.obs;
  final RxBool isSyncing = false.obs;
  final Rx<SyncStatePhase> phase = SyncStatePhase.idle.obs;
  final Rxn<DateTime> lastSyncAt = Rxn<DateTime>();
  final RxInt pendingCount = 0.obs;
  final RxInt pendingCategoriesCount = 0.obs;
  final RxInt pendingItemsCount = 0.obs;
  final RxInt pendingTransactionsCount = 0.obs;
  final RxInt pendingPhotosCount = 0.obs;
  final RxInt lastSuccessCount = 0.obs;
  final RxInt lastFailedCount = 0.obs;
  final RxInt lastPulledCount = 0.obs;
  final RxList<SyncConflictModel> conflicts = <SyncConflictModel>[].obs;
  final RxnString lastErrorMessage = RxnString();

  Worker? _connectivityWorker;
  Timer? _retryTimer;
  int _consecutiveAutoFailures = 0;

  int get unresolvedConflictCount =>
      conflicts.where((c) => !c.resolved).length;

  @override
  void onInit() {
    super.onInit();
    isOnline.value = _connectivityService.isOnline.value;
    if (!isOnline.value) {
      phase.value = SyncStatePhase.offline;
    }

    _connectivityWorker = ever<bool>(_connectivityService.isOnline, (online) {
      final wasOffline = !isOnline.value;
      isOnline.value = online;
      if (!online) {
        phase.value = SyncStatePhase.offline;
      } else {
        if (phase.value == SyncStatePhase.offline) {
          phase.value = SyncStatePhase.idle;
        }
        _consecutiveAutoFailures = 0;
        if (wasOffline && _isAuthenticated) {
          syncNow(silent: true);
        }
      }
    });

    if (!Get.testMode) {
      _retryTimer = Timer.periodic(const Duration(seconds: 45), (_) {
        _attemptScheduledRetry();
      });
    }

    if (_isAuthenticated) {
      initializeForAuthenticatedUser(triggerSync: true);
    }
  }

  @override
  void onClose() {
    _connectivityWorker?.dispose();
    _retryTimer?.cancel();
    super.onClose();
  }

  bool get _isAuthenticated => _supabaseService.isAuthenticated;

  String? get _currentUserId => _supabaseService.currentUser?.id;

  /// Memuat status sinkronisasi tersimpan dan menjalankan sinkronisasi awal saat login/buka app.
  Future<void> initializeForAuthenticatedUser({
    bool triggerSync = true,
  }) async {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;

    await _loadPersistedMetadata(userId);
    await refreshPendingStatus(userId: userId);

    if (triggerSync && isOnline.value) {
      await syncNow(silent: true);
    }
  }

  /// Memperbarui jumlah antrean `synced = 0` dan konflik dari SQLite lokal.
  Future<void> refreshPendingStatus({String? userId}) async {
    final resolvedUserId = userId ?? _currentUserId;
    if (resolvedUserId == null || resolvedUserId.isEmpty) return;

    try {
      final counts = await _syncRepository.getPendingCounts(resolvedUserId);
      pendingCategoriesCount.value = counts.categories;
      pendingItemsCount.value = counts.items;
      pendingTransactionsCount.value = counts.transactions;
      pendingPhotosCount.value = counts.photos;
      pendingCount.value = counts.totalPending;

      final conflictList = await _syncRepository.getConflicts(resolvedUserId);
      conflicts.assignAll(conflictList);
    } catch (e) {
      debugPrint('[SyncController] refreshPendingStatus error: $e');
    }
  }

  /// Menjalankan sinkronisasi manual atau otomatis dengan proteksi anti-concurrent.
  Future<SyncRunResult?> syncNow({
    bool silent = false,
    String? overrideUserId,
  }) async {
    final userId = overrideUserId ?? _currentUserId;
    if (userId == null || userId.isEmpty) {
      return null;
    }

    if (isSyncing.value || _syncRepository.isSyncing) {
      return null;
    }

    final connected = await _connectivityService.refreshConnectionStatus();
    isOnline.value = connected;
    if (!connected) {
      phase.value = SyncStatePhase.offline;
      await refreshPendingStatus(userId: userId);
      if (!silent) {
        _showMessage(
          title: 'Tidak Ada Koneksi Internet',
          message:
              'Perubahan tetap tersimpan lokal di perangkat dan akan disinkronkan saat internet kembali tersedia.',
          isError: true,
        );
      }
      return null;
    }

    isSyncing.value = true;
    phase.value = SyncStatePhase.syncing;
    lastErrorMessage.value = null;

    try {
      final result = await _syncRepository.syncAll();
      if (result.skippedBecauseLocked) {
        return result;
      }

      lastSuccessCount.value = result.successCount;
      lastFailedCount.value = result.failedCount;
      lastPulledCount.value = result.pulledCount;
      phase.value = result.phase;

      if (result.errors.isNotEmpty) {
        lastErrorMessage.value = result.errors.first;
      }

      if (result.phase == SyncStatePhase.success ||
          result.phase == SyncStatePhase.partialError) {
        lastSyncAt.value = result.finishedAt;
        await _persistMetadata(userId, result);
      }

      if (result.hasErrors) {
        _consecutiveAutoFailures++;
      } else {
        _consecutiveAutoFailures = 0;
      }

      await refreshPendingStatus(userId: userId);
      await _reloadLocalModuleControllers();

      if (!silent) {
        _notifyUserSyncResult(result);
      }

      return result;
    } catch (e) {
      _consecutiveAutoFailures++;
      phase.value = SyncStatePhase.error;
      lastFailedCount.value = pendingCount.value > 0 ? pendingCount.value : 1;
      lastErrorMessage.value = e.toString();
      await refreshPendingStatus(userId: userId);

      if (!silent) {
        _showMessage(
          title: 'Sinkronisasi Gagal',
          message: 'Terjadi gangguan koneksi atau server: $e',
          isError: true,
        );
      }
      return null;
    } finally {
      isSyncing.value = false;
    }
  }

  /// Menandai konflik sebagai sudah ditinjau oleh pengguna.
  Future<void> markConflictResolved(String conflictId) async {
    await _syncRepository.resolveConflict(conflictId);
    await refreshPendingStatus();
  }

  /// Menghapus riwayat konflik yang sudah ditandai selesai.
  Future<void> clearResolvedConflicts() async {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;
    await _syncRepository.clearResolvedConflicts(userId);
    await refreshPendingStatus(userId: userId);
  }

  /// Membersihkan state memori sinkronisasi saat logout.
  void clearLocalState() {
    isSyncing.value = false;
    phase.value = isOnline.value ? SyncStatePhase.idle : SyncStatePhase.offline;
    lastSyncAt.value = null;
    pendingCount.value = 0;
    pendingCategoriesCount.value = 0;
    pendingItemsCount.value = 0;
    pendingTransactionsCount.value = 0;
    pendingPhotosCount.value = 0;
    lastSuccessCount.value = 0;
    lastFailedCount.value = 0;
    lastPulledCount.value = 0;
    conflicts.clear();
    lastErrorMessage.value = null;
    _consecutiveAutoFailures = 0;
  }

  Future<void> _attemptScheduledRetry() async {
    if (!_isAuthenticated || isSyncing.value) return;
    if (pendingCount.value == 0) return;
    if (_consecutiveAutoFailures >= 3) return;

    final online = await _connectivityService.refreshConnectionStatus();
    if (!online) return;

    await syncNow(silent: true);
  }

  Future<void> _reloadLocalModuleControllers() async {
    if (Get.isRegistered<ItemController>()) {
      await Get.find<ItemController>().loadFromLocalOnly();
    }
    if (Get.isRegistered<StockTransactionController>()) {
      await Get.find<StockTransactionController>().loadFromLocalOnly();
    }
    if (Get.isRegistered<ReportController>()) {
      await Get.find<ReportController>().loadReport(forceRefreshItems: true);
    }
  }

  Future<void> _loadPersistedMetadata(String userId) async {
    try {
      final prefs = await _prefsProvider();
      final lastIso = prefs.getString('$_lastSyncPrefPrefix$userId');
      lastSyncAt.value = lastIso != null ? DateTime.tryParse(lastIso) : null;

      final statsRaw = prefs.getString('$_lastStatsPrefPrefix$userId');
      if (statsRaw != null && statsRaw.contains('|')) {
        final parts = statsRaw.split('|');
        if (parts.length >= 3) {
          lastSuccessCount.value = int.tryParse(parts[0]) ?? 0;
          lastFailedCount.value = int.tryParse(parts[1]) ?? 0;
          lastPulledCount.value = int.tryParse(parts[2]) ?? 0;
        }
      }
    } catch (_) {}
  }

  Future<void> _persistMetadata(String userId, SyncRunResult result) async {
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(
        '$_lastSyncPrefPrefix$userId',
        result.finishedAt.toIso8601String(),
      );
      await prefs.setString(
        '$_lastStatsPrefPrefix$userId',
        '${result.successCount}|${result.failedCount}|${result.pulledCount}',
      );
    } catch (_) {}
  }

  void _notifyUserSyncResult(SyncRunResult result) {
    if (result.phase == SyncStatePhase.success) {
      final detail = result.successCount == 0 && result.pulledCount == 0
          ? 'Semua data lokal dan cloud sudah sinkron.'
          : 'Berhasil kirim ${result.successCount} data (${result.uploadedPhotosCount} foto) dan perbarui ${result.pulledCount} data dari cloud.';
      _showMessage(title: 'Sinkronisasi Selesai', message: detail);
    } else if (result.phase == SyncStatePhase.partialError) {
      _showMessage(
        title: 'Sinkronisasi Sebagian Berhasil',
        message:
            'Berhasil: ${result.successCount}, Gagal: ${result.failedCount}. Periksa detail di halaman Profil.',
        isError: true,
      );
    } else {
      _showMessage(
        title: 'Sinkronisasi Gagal',
        message: result.errors.isNotEmpty
            ? result.errors.first
            : 'Gagal menyinkronkan data ke Supabase.',
        isError: true,
      );
    }
  }

  void _showMessage({
    required String title,
    required String message,
    bool isError = false,
  }) {
    if (Get.testMode || Get.overlayContext == null) return;
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }
}

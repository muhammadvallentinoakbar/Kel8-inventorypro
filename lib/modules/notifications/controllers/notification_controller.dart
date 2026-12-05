import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../data/models/low_stock_model.dart';
import '../../../data/remote/supabase_service.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../../data/services/notification_service.dart';
import '../../items/controllers/item_controller.dart';

/// Controller GetX untuk mendeteksi stok menipis, mencegah notifikasi berulang,
/// mengelola status dibaca, serta menyaring daftar barang stok menipis.
class NotificationController extends GetxController {
  NotificationController({
    NotificationRepository? repository,
    NotificationService? notificationService,
  }) : _repository = repository ?? Get.find<NotificationRepository>(),
       _notificationService =
           notificationService ??
           (Get.isRegistered<NotificationService>()
               ? Get.find<NotificationService>()
               : NotificationService());

  final NotificationRepository _repository;
  final NotificationService _notificationService;

  final RxList<LowStockModel> lowStockItems = <LowStockModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString searchQuery = ''.obs;
  final RxnString selectedCategoryId = RxnString();
  final RxnString lastDeliveryMessage = RxnString();

  final Map<String, LowStockNotificationState> _states =
      <String, LowStockNotificationState>{};
  String? _loadedUserId;
  String? _pendingNotificationItemId;

  /// Jumlah barang aktif dengan kondisi stok menipis (`stock <= minStock`).
  int get lowStockCount => lowStockItems.length;

  /// Jumlah peringatan stok menipis yang belum dibaca / ditangani.
  int get unreadCount => lowStockItems.where((alert) => !alert.isRead).length;

  /// Jumlah barang dengan stok habis (`stock == 0`).
  int get outOfStockCount =>
      lowStockItems.where((alert) => alert.isOutOfStock).length;

  /// Daftar barang stok menipis setelah filter kategori dan pencarian nama/SKU.
  List<LowStockModel> get filteredLowStockItems {
    final query = searchQuery.value.trim().toLowerCase();
    final categoryId = selectedCategoryId.value;

    return lowStockItems.where((alert) {
      final item = alert.item;
      final matchesCategory =
          categoryId == null ||
          categoryId.isEmpty ||
          item.categoryId == categoryId;
      if (!matchesCategory) return false;

      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.sku.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    _notificationService.setOnNotificationTap(handleNotificationTap);
  }

  @override
  void onClose() {
    _notificationService.setOnNotificationTap(null);
    super.onClose();
  }

  String? _resolveUserId(String? explicitUserId) {
    if (explicitUserId != null && explicitUserId.trim().isNotEmpty) {
      return explicitUserId.trim();
    }
    if (SupabaseService.isInitialized && Get.isRegistered<SupabaseService>()) {
      return SupabaseService.to.currentUser?.id;
    }
    return null;
  }

  Future<void> _ensureStatesLoaded(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    if (_loadedUserId == userId) return;

    final loaded = await _repository.loadStates(userId);
    _states
      ..clear()
      ..addAll(loaded);
    _loadedUserId = userId;
  }

  /// Mengevaluasi seluruh [items] terhadap batas `minStock`, memperbarui status
  /// persisten, mereset barang yang stoknya kembali aman, dan mengirim notifikasi
  /// hanya untuk barang yang baru pertama kali masuk kondisi stok menipis.
  Future<LowStockDetectionResult> evaluateItems(
    List<ItemModel> items, {
    String? userId,
    bool notifyNewAlerts = true,
  }) async {
    final resolvedUserId = _resolveUserId(userId);
    await _ensureStatesLoaded(resolvedUserId);

    final activeItems = items.where((item) => item.isActive).toList();
    final activeIds = activeItems.map((item) => item.id).toSet();

    final activeLowStock = <LowStockModel>[];
    final newlyTriggered = <LowStockModel>[];
    final recoveredIds = <String>[];

    bool statesMutated = false;
    final now = DateTime.now();

    for (final item in activeItems) {
      final existing = _states[item.id];

      if (item.isLowStock) {
        if (existing == null || !existing.isNotified) {
          final newState = LowStockNotificationState(
            itemId: item.id,
            isNotified: true,
            isRead: false,
            lastAlertStock: item.stock,
            notifiedAt: now,
          );
          _states[item.id] = newState;
          statesMutated = true;

          final alert = LowStockModel(
            item: item,
            isNotified: true,
            isRead: false,
            notifiedAt: now,
          );
          activeLowStock.add(alert);
          newlyTriggered.add(alert);
        } else {
          var currentState = existing;
          if (currentState.lastAlertStock != item.stock) {
            currentState = currentState.copyWith(lastAlertStock: item.stock);
            _states[item.id] = currentState;
            statesMutated = true;
          }

          activeLowStock.add(
            LowStockModel(
              item: item,
              isNotified: true,
              isRead: currentState.isRead,
              notifiedAt: currentState.notifiedAt,
              readAt: currentState.readAt,
            ),
          );
        }
      } else if (existing != null) {
        if (existing.isNotified) {
          recoveredIds.add(item.id);
        }
        _states.remove(item.id);
        statesMutated = true;
      }
    }

    // Bersihkan state untuk barang yang sudah dihapus atau dinonaktifkan.
    final staleIds = _states.keys
        .where((itemId) => !activeIds.contains(itemId))
        .toList();
    if (staleIds.isNotEmpty) {
      for (final staleId in staleIds) {
        _states.remove(staleId);
      }
      statesMutated = true;
    }

    if (statesMutated && resolvedUserId != null && resolvedUserId.isNotEmpty) {
      await _repository.saveStates(resolvedUserId, _states);
    }

    activeLowStock.sort((a, b) {
      if (a.isRead != b.isRead) {
        return a.isRead ? 1 : -1;
      }
      final shortageCmp = b.shortage.compareTo(a.shortage);
      if (shortageCmp != 0) return shortageCmp;
      final stockCmp = a.currentStock.compareTo(b.currentStock);
      if (stockCmp != 0) return stockCmp;
      return a.item.name.toLowerCase().compareTo(b.item.name.toLowerCase());
    });

    lowStockItems.assignAll(activeLowStock);

    if (notifyNewAlerts && newlyTriggered.isNotEmpty) {
      final mode = await _notificationService.notifyLowStockAlerts(
        newlyTriggered,
      );
      lastDeliveryMessage.value = switch (mode) {
        NotificationDeliveryMode.deviceNotification =>
          '${newlyTriggered.length} notifikasi perangkat terkirim.',
        NotificationDeliveryMode.inAppFallback =>
          '${newlyTriggered.length} peringatan ditampilkan di dalam aplikasi.',
        NotificationDeliveryMode.skippedInTestMode => null,
      };
    }

    await _resolvePendingNotificationTap(activeItems);

    return LowStockDetectionResult(
      activeLowStockItems: List<LowStockModel>.unmodifiable(activeLowStock),
      newlyTriggeredAlerts: List<LowStockModel>.unmodifiable(newlyTriggered),
      recoveredItemIds: List<String>.unmodifiable(recoveredIds),
    );
  }

  /// Menyegarkan data barang dari Supabase melalui [ItemController] dan mengevaluasi stok.
  Future<void> refreshLowStockData() async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      await _notificationService.refreshPlatformStatus();
      if (Get.isRegistered<ItemController>()) {
        await Get.find<ItemController>().loadInitialData();
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Menandai satu peringatan barang sebagai sudah dibaca/ditangani.
  Future<void> markAsRead(String itemId, {String? userId}) async {
    final resolvedUserId = _resolveUserId(userId);
    final existing = _states[itemId];
    final now = DateTime.now();

    if (existing != null && !existing.isRead) {
      _states[itemId] = existing.copyWith(isRead: true, readAt: now);
      if (resolvedUserId != null && resolvedUserId.isNotEmpty) {
        await _repository.saveStates(resolvedUserId, _states);
      }
    }

    final index = lowStockItems.indexWhere((e) => e.itemId == itemId);
    if (index != -1 && !lowStockItems[index].isRead) {
      lowStockItems[index] = lowStockItems[index].copyWith(
        isRead: true,
        readAt: now,
      );
      lowStockItems.refresh();
    }
  }

  /// Menandai seluruh peringatan stok menipis yang aktif sebagai sudah dibaca.
  Future<void> markAllAsRead({String? userId}) async {
    if (lowStockItems.isEmpty) return;

    final resolvedUserId = _resolveUserId(userId);
    final now = DateTime.now();
    bool changed = false;

    for (var i = 0; i < lowStockItems.length; i++) {
      final current = lowStockItems[i];
      if (!current.isRead) {
        lowStockItems[i] = current.copyWith(isRead: true, readAt: now);
        final state = _states[current.itemId];
        if (state != null) {
          _states[current.itemId] = state.copyWith(isRead: true, readAt: now);
        }
        changed = true;
      }
    }

    if (changed) {
      lowStockItems.refresh();
      if (resolvedUserId != null && resolvedUserId.isNotEmpty) {
        await _repository.saveStates(resolvedUserId, _states);
      }
    }
  }

  /// Menangani klik notifikasi perangkat dengan mengarahkan pengguna ke halaman detail barang.
  Future<void> handleNotificationTap(String itemId) async {
    final trimmedId = itemId.trim();
    if (trimmedId.isEmpty) return;

    await markAsRead(trimmedId);

    final item = _findItemById(trimmedId);
    if (item != null) {
      _pendingNotificationItemId = null;
      if (Get.key.currentState != null) {
        await Get.toNamed(Routes.itemDetail, arguments: item);
      }
      return;
    }

    _pendingNotificationItemId = trimmedId;
    if (Get.isRegistered<ItemController>()) {
      await Get.find<ItemController>().loadInitialData();
    }
  }

  Future<void> _resolvePendingNotificationTap(List<ItemModel> items) async {
    final pendingId = _pendingNotificationItemId;
    if (pendingId == null || pendingId.isEmpty) return;

    for (final item in items) {
      if (item.id == pendingId) {
        _pendingNotificationItemId = null;
        if (Get.key.currentState != null) {
          await Get.toNamed(Routes.itemDetail, arguments: item);
        }
        return;
      }
    }
  }

  ItemModel? _findItemById(String itemId) {
    if (Get.isRegistered<ItemController>()) {
      final fromItems = Get.find<ItemController>().findById(itemId);
      if (fromItems != null) return fromItems;
    }
    for (final alert in lowStockItems) {
      if (alert.itemId == itemId) return alert.item;
    }
    return null;
  }

  /// Meminta izin notifikasi perangkat melalui aksi tombol pengguna.
  Future<bool> requestDeviceNotificationPermission() async {
    return _notificationService.requestPermissionFromUserAction();
  }

  /// Mereset filter pencarian dan kategori di halaman notifikasi stok.
  void resetFilters() {
    searchQuery.value = '';
    selectedCategoryId.value = null;
  }

  /// Membersihkan state memori saat logout tanpa menghapus riwayat persisten per user.
  void clearLocalState() {
    lowStockItems.clear();
    _states.clear();
    _loadedUserId = null;
    _pendingNotificationItemId = null;
    lastDeliveryMessage.value = null;
    resetFilters();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/item_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../data/remote/supabase_service.dart';
import '../../../data/repositories/stock_transaction_repository.dart';
import '../../items/controllers/item_controller.dart';
import '../../sync/controllers/sync_controller.dart';

/// Controller GetX untuk transaksi stok masuk (IN), stok keluar (OUT),
/// riwayat transaksi, filter, dan ringkasan harian Dashboard (offline-first).
class StockTransactionController extends GetxController {
  StockTransactionController({
    StockTransactionRepository? repository,
    ItemController? itemController,
  }) : _repository = repository ?? Get.find<StockTransactionRepository>(),
       _itemController = itemController ?? Get.find<ItemController>();

  final StockTransactionRepository _repository;
  final ItemController _itemController;

  final RxList<StockTransactionModel> transactions =
      <StockTransactionModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString searchQuery = ''.obs;
  final Rxn<StockTransactionType> selectedTypeFilter =
      Rxn<StockTransactionType>();
  final Rxn<DateTime> selectedDateFilter = Rxn<DateTime>();
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    if (SupabaseService.isInitialized &&
        Get.isRegistered<SupabaseService>() &&
        SupabaseService.to.isAuthenticated) {
      fetchTransactions();
    }
  }

  /// Total barang masuk (`IN`) pada hari ini (waktu lokal perangkat).
  int get totalInToday => _sumTodayByType(StockTransactionType.inType);

  /// Total barang keluar (`OUT`) pada hari ini (waktu lokal perangkat).
  int get totalOutToday => _sumTodayByType(StockTransactionType.outType);

  int _sumTodayByType(StockTransactionType targetType) {
    final now = DateTime.now();
    return transactions
        .where((tx) {
          if (tx.tipe != targetType) return false;
          final localDate = tx.tanggal.toLocal();
          return _isSameLocalDay(localDate, now);
        })
        .fold<int>(0, (sum, tx) => sum + tx.jumlah);
  }

  /// Daftar riwayat transaksi setelah filter tipe, tanggal, dan pencarian nama/SKU,
  /// selalu diurutkan dari yang terbaru.
  List<StockTransactionModel> get filteredTransactions {
    final query = searchQuery.value.trim().toLowerCase();
    final typeFilter = selectedTypeFilter.value;
    final dateFilter = selectedDateFilter.value;

    final filtered = transactions.where((tx) {
      if (typeFilter != null && tx.tipe != typeFilter) {
        return false;
      }

      if (dateFilter != null &&
          !_isSameLocalDay(tx.tanggal.toLocal(), dateFilter)) {
        return false;
      }

      if (query.isNotEmpty) {
        final name = (tx.itemName ?? '').toLowerCase();
        final sku = (tx.itemSku ?? '').toLowerCase();
        if (!name.contains(query) && !sku.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();

    filtered.sort((a, b) {
      final dateCmp = b.tanggal.compareTo(a.tanggal);
      if (dateCmp != 0) return dateCmp;
      final aCreated = a.createdAt ?? a.tanggal;
      final bCreated = b.createdAt ?? b.tanggal;
      return bCreated.compareTo(aCreated);
    });

    return filtered;
  }

  /// Mengambil daftar transaksi khusus untuk satu barang ([itemId]).
  List<StockTransactionModel> transactionsForItem(String itemId) {
    final list = transactions.where((tx) => tx.itemId == itemId).toList();
    list.sort((a, b) {
      final dateCmp = b.tanggal.compareTo(a.tanggal);
      if (dateCmp != 0) return dateCmp;
      final aCreated = a.createdAt ?? a.tanggal;
      final bCreated = b.createdAt ?? b.tanggal;
      return bCreated.compareTo(aCreated);
    });
    return list;
  }

  /// Memuat riwayat transaksi langsung dari SQLite lokal tanpa memanggil cloud.
  Future<void> loadFromLocalOnly() async {
    if (!SupabaseService.isInitialized ||
        !Get.isRegistered<SupabaseService>() ||
        !SupabaseService.to.isAuthenticated) {
      return;
    }

    try {
      final list = await _repository.fetchTransactions();
      transactions.assignAll(list);
    } catch (e) {
      errorMessage.value = _mapError(e);
    }
  }

  /// Memuat ulang riwayat transaksi dari SQLite lokal, lalu menyinkronkan jika online.
  Future<void> fetchTransactions() async {
    if (isLoading.value) return;
    if (!SupabaseService.isInitialized ||
        !Get.isRegistered<SupabaseService>() ||
        !SupabaseService.to.isAuthenticated) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    try {
      await loadFromLocalOnly();
      if (Get.isRegistered<SyncController>() &&
          Get.find<SyncController>().isOnline.value) {
        await Get.find<SyncController>().syncNow(silent: true);
      }
    } catch (e) {
      final message = _mapError(e);
      errorMessage.value = message;
      _showMessage(
        title: 'Gagal Memuat Transaksi',
        message: message,
        isError: true,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Mencatat transaksi **Stok Masuk (IN)** ke SQLite lokal terlebih dahulu,
  /// memperbarui stok item serta riwayat, dan menyinkronkan bila online.
  Future<bool> submitStockIn({
    required ItemModel item,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
  }) async {
    if (isSubmitting.value) return false;
    if (jumlah <= 0) {
      _showMessage(
        title: 'Jumlah Tidak Valid',
        message: 'Jumlah stok masuk harus lebih dari 0.',
        isError: true,
      );
      return false;
    }

    isSubmitting.value = true;
    try {
      await _repository.recordStockIn(
        itemId: item.id,
        jumlah: jumlah,
        tanggal: tanggal,
        catatan: catatan,
      );

      await Future.wait([
        _itemController.loadFromLocalOnly(),
        loadFromLocalOnly(),
      ]);

      await _refreshSyncQueueAndMaybeSync();

      _showMessage(
        title: 'Stok Masuk Berhasil',
        message:
            'Stok "${item.name}" bertambah $jumlah ${item.unit} menjadi ${item.stock + jumlah} ${item.unit}.',
      );
      return true;
    } catch (e) {
      _showMessage(
        title: 'Transaksi Stok Masuk Gagal',
        message: _mapError(e),
        isError: true,
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Mencatat transaksi **Stok Keluar (OUT)** dengan validasi stok lokal & database,
  /// lalu memperbarui item, riwayat, serta menyinkronkan bila online.
  Future<bool> submitStockOut({
    required ItemModel item,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
  }) async {
    if (isSubmitting.value) return false;
    if (jumlah <= 0) {
      _showMessage(
        title: 'Jumlah Tidak Valid',
        message: 'Jumlah stok keluar harus lebih dari 0.',
        isError: true,
      );
      return false;
    }

    if (jumlah > item.stock) {
      _showMessage(
        title: 'Stok Tidak Mencukupi',
        message:
            'Stok "${item.name}" hanya tersedia ${item.stock} ${item.unit}. Tidak dapat mengeluarkan $jumlah ${item.unit}.',
        isError: true,
      );
      return false;
    }

    isSubmitting.value = true;
    try {
      await _repository.recordStockOut(
        itemId: item.id,
        jumlah: jumlah,
        tanggal: tanggal,
        catatan: catatan,
      );

      await Future.wait([
        _itemController.loadFromLocalOnly(),
        loadFromLocalOnly(),
      ]);

      await _refreshSyncQueueAndMaybeSync();

      _showMessage(
        title: 'Stok Keluar Berhasil',
        message:
            'Stok "${item.name}" berkurang $jumlah ${item.unit} menjadi ${item.stock - jumlah} ${item.unit}.',
      );
      return true;
    } catch (e) {
      _showMessage(
        title: 'Transaksi Stok Keluar Gagal',
        message: _mapError(e),
        isError: true,
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> _refreshSyncQueueAndMaybeSync() async {
    if (!Get.isRegistered<SyncController>()) return;
    final syncCtrl = Get.find<SyncController>();
    await syncCtrl.refreshPendingStatus();
    if (syncCtrl.isOnline.value) {
      await syncCtrl.syncNow(silent: true);
    }
  }

  /// Validasi input jumlah transaksi (`> 0`).
  String? validateQuantity(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Jumlah harus berupa angka bulat.';
    }
    if (parsed <= 0) {
      return 'Jumlah harus lebih dari 0.';
    }
    return null;
  }

  /// Validasi input jumlah stok keluar (`> 0` dan `<= availableStock`).
  String? validateStockOutQuantity(String? value, int availableStock) {
    final baseError = validateQuantity(value);
    if (baseError != null) return baseError;

    final parsed = int.parse(value!.trim());
    if (parsed > availableStock) {
      return 'Stok tidak mencukupi (tersedia: $availableStock).';
    }
    return null;
  }

  /// Membersihkan filter riwayat transaksi.
  void resetFilters() {
    searchQuery.value = '';
    selectedTypeFilter.value = null;
    selectedDateFilter.value = null;
  }

  /// Membersihkan state lokal saat logout.
  void clearLocalState() {
    transactions.clear();
    resetFilters();
    errorMessage.value = null;
  }

  bool _isSameLocalDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _mapError(Object error) {
    if (error is PostgrestException) {
      if (error.code == '42P01' || error.code == 'PGRST202') {
        return 'Tabel atau fungsi RPC stock_transactions belum tersedia di Supabase. Jalankan schema_stock_transactions.sql terlebih dahulu.';
      }
      return error.message;
    }
    if (error is StateError) {
      return error.message;
    }
    return error.toString();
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

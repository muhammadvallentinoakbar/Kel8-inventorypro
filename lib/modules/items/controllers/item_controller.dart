import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/category_model.dart';
import '../../../data/models/item_model.dart';
import '../../../data/remote/supabase_service.dart';
import '../../../data/repositories/item_repository.dart';
import '../../../data/services/image_picker_service.dart';
import '../../../data/services/location_service.dart';
import '../../../widgets/luxury_toast.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';

/// Filter status ketersediaan stok pada daftar barang.
enum ItemStockStatusFilter {
  all('Semua Status'),
  safe('Stok Aman'),
  low('Stok Menipis');

  const ItemStockStatusFilter(this.label);
  final String label;
}

/// Controller GetX untuk mengelola daftar barang, filter, foto, CRUD offline-first, dan ringkasan stok.
class ItemController extends GetxController {
  ItemController({
    ItemRepository? repository,
    ImagePickerService? imagePickerService,
    LocationService? locationService,
  }) : _repository = repository ?? Get.find<ItemRepository>(),
       _imagePickerService =
           imagePickerService ??
           (Get.isRegistered<ImagePickerService>()
               ? Get.find<ImagePickerService>()
               : ImagePickerService()),
       _locationService =
           locationService ??
           (Get.isRegistered<LocationService>()
               ? Get.find<LocationService>()
               : LocationService());

  final ItemRepository _repository;
  final ImagePickerService _imagePickerService;
  final LocationService _locationService;

  final RxList<ItemModel> items = <ItemModel>[].obs;
  final RxList<ItemModel> inactiveItems = <ItemModel>[].obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isUploadingPhoto = false.obs;
  final RxBool isFetchingLocation = false.obs;
  final RxnString locationErrorMessage = RxnString();
  final RxString searchQuery = ''.obs;
  final RxnString selectedCategoryId = RxnString();
  final Rx<ItemStockStatusFilter> stockStatusFilter =
      ItemStockStatusFilter.all.obs;
  final RxnString errorMessage = RxnString();

  /// Jumlah total produk aktif (digunakan juga pada Dashboard).
  int get totalProducts => items.length;

  /// Akumulasi total stok seluruh barang aktif (digunakan pada Dashboard).
  int get totalAvailableStock =>
      items.fold<int>(0, (sum, item) => sum + item.stock);

  /// Jumlah produk dengan kondisi stok menipis (`stock <= minStock`).
  int get lowStockCount => items.where((item) => item.isLowStock).length;

  /// Daftar barang setelah diterapkan filter kategori, status stok, dan pencarian nama/SKU.
  List<ItemModel> get filteredItems {
    final query = searchQuery.value.trim().toLowerCase();
    final categoryId = selectedCategoryId.value;
    final statusFilter = stockStatusFilter.value;

    return items.where((item) {
      final matchesCategory =
          categoryId == null ||
          categoryId.isEmpty ||
          item.categoryId == categoryId;
      if (!matchesCategory) return false;

      if (statusFilter == ItemStockStatusFilter.safe && item.isLowStock) {
        return false;
      }
      if (statusFilter == ItemStockStatusFilter.low && !item.isLowStock) {
        return false;
      }

      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.sku.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    if (SupabaseService.isInitialized &&
        Get.isRegistered<SupabaseService>() &&
        SupabaseService.to.isAuthenticated) {
      loadInitialData();
    }
  }

  /// Memuat barang dan kategori langsung dari SQLite lokal tanpa memanggil cloud.
  Future<void> loadFromLocalOnly() async {
    if (!SupabaseService.isInitialized ||
        !Get.isRegistered<SupabaseService>() ||
        !SupabaseService.to.isAuthenticated) {
      return;
    }

    try {
      final results = await Future.wait([
        _repository.fetchItems(),
        _repository.fetchCategories(),
        _repository.fetchInactiveItems(),
      ]);
      items.assignAll(results[0] as List<ItemModel>);
      categories.assignAll(results[1] as List<CategoryModel>);
      inactiveItems.assignAll(results[2] as List<ItemModel>);
      await _evaluateLowStockNotifications();
    } catch (e) {
      final message = _mapError(e);
      debugPrint('[ItemController] loadFromLocalOnly error: $message');
      errorMessage.value = message;
    }
  }

  /// Memuat data dari SQLite lokal terlebih dahulu, lalu menyinkronkan dengan Supabase jika online.
  Future<void> loadInitialData() async {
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

      debugPrint(
        '[ItemController] Loaded ${items.length} items & '
        '${categories.length} categories for user '
        '${SupabaseService.to.currentUser?.id} (${SupabaseService.to.currentUser?.email})',
      );
    } catch (e) {
      final message = _mapError(e);
      debugPrint('[ItemController] loadInitialData error: $message');
      errorMessage.value = message;
      _showMessage(title: 'Gagal Memuat Data', message: message, isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  /// Mengambil item terbaru berdasarkan ID dari state lokal.
  ItemModel? findById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Mengambil dan memvalidasi foto dari kamera atau galeri.
  /// Mengembalikan `null` jika pengguna membatalkan atau validasi gagal.
  Future<PickedImageResult?> pickItemPhoto(
    ImageSource source, {
    BuildContext? context,
  }) async {
    try {
      return await _imagePickerService.pickAndValidateImage(
        source,
        context: context,
      );
    } on ImageSelectionException catch (e) {
      _showMessage(
        title: 'Foto Tidak Valid',
        message: e.message,
        isError: true,
      );
      return null;
    } catch (e) {
      _showMessage(
        title: 'Gagal Memilih Foto',
        message: _mapError(e),
        isError: true,
      );
      return null;
    }
  }

  /// Memvalidasi bytes gambar hasil drag-and-drop agar memakai aturan format
  /// (JPG/PNG/WEBP) dan batas ukuran (maks. 5 MB) yang sama dengan galeri/kamera.
  PickedImageResult? validateDroppedPhoto({
    required Uint8List bytes,
    required String fileName,
  }) {
    try {
      return _imagePickerService.validateImageBytes(
        bytes: bytes,
        fileName: fileName,
      );
    } on ImageSelectionException catch (e) {
      _showMessage(
        title: 'Foto Tidak Valid',
        message: e.message,
        isError: true,
      );
      return null;
    } catch (e) {
      _showMessage(
        title: 'Gagal Memuat Foto',
        message: _mapError(e),
        isError: true,
      );
      return null;
    }
  }

  /// Mengambil koordinat GPS perangkat dan mengonversinya menjadi alamat.
  /// Mengembalikan `null` jika layanan GPS mati, izin ditolak, atau gagal.
  Future<LocationAddressResult?> fetchCurrentLocation({
    BuildContext? context,
  }) async {
    if (isFetchingLocation.value) return null;
    isFetchingLocation.value = true;
    locationErrorMessage.value = null;

    try {
      final result = await _locationService.getCurrentLocationWithAddress(
        context: context,
      );
      if (result.geocodingWarning != null) {
        locationErrorMessage.value = result.geocodingWarning;
      }
      return result;
    } on LocationFetchException catch (e) {
      locationErrorMessage.value = e.message;
      if (e.code == LocationErrorCode.serviceDisabled &&
          context != null &&
          context.mounted) {
        await _showEnableGpsDialog(context, e.message);
      } else {
        final title = switch (e.code) {
          LocationErrorCode.permissionDenied ||
          LocationErrorCode.permissionDeniedForever =>
            'Izin Lokasi Diperlukan',
          LocationErrorCode.unsupported => 'Geolocation Tidak Didukung',
          LocationErrorCode.locationNotFound ||
          LocationErrorCode.timeout => 'Lokasi Tidak Ditemukan',
          LocationErrorCode.serviceDisabled ||
          LocationErrorCode.failed => 'Gagal Mengambil Lokasi',
        };
        _showMessage(title: title, message: e.message, isError: true);
      }
      return null;
    } catch (e) {
      final message = _mapError(e);
      locationErrorMessage.value = message;
      _showMessage(
        title: 'Gagal Mengambil Lokasi',
        message: message,
        isError: true,
      );
      return null;
    } finally {
      isFetchingLocation.value = false;
    }
  }

  /// Mencoba ulang reverse geocoding menggunakan koordinat GPS yang sudah diperoleh.
  Future<LocationAddressResult?> retryReverseGeocoding(
    double latitude,
    double longitude,
  ) async {
    if (isFetchingLocation.value) return null;
    isFetchingLocation.value = true;
    locationErrorMessage.value = null;

    try {
      final result = await _locationService.reverseGeocodeCoordinates(
        latitude,
        longitude,
      );
      if (result.geocodingWarning != null) {
        locationErrorMessage.value = result.geocodingWarning;
      }
      return result;
    } catch (e) {
      locationErrorMessage.value =
          'Koordinat GPS tersimpan, namun gagal mengonversi alamat: ${_mapError(e)}';
      return null;
    } finally {
      isFetchingLocation.value = false;
    }
  }

  Future<void> _showEnableGpsDialog(
    BuildContext context,
    String message,
  ) async {
    if (!context.mounted) return;
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.gps_off_rounded, color: Colors.orange),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'GPS Tidak Aktif',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan GPS'),
          ),
        ],
      ),
    );
    if (openSettings == true) {
      await _locationService.openLocationSettings();
    }
  }

  /// Mengunggah foto barang ke Supabase Storage dan memvalidasi URL hasilnya.
  Future<String> uploadItemPhoto({
    required Uint8List bytes,
    required String fileName,
    String? mimeType,
  }) async {
    isUploadingPhoto.value = true;
    try {
      final uploadedUrl = await _repository.uploadItemImage(
        bytes: bytes,
        fileName: fileName,
        contentType: mimeType,
      );
      if (!ItemRepository.isValidImageUrl(uploadedUrl)) {
        throw const StorageException('URL foto yang dihasilkan tidak valid.');
      }
      return uploadedUrl;
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  /// Menghapus foto lama di Supabase Storage secara aman (best-effort).
  Future<void> deleteStoredPhotoSafely(String? imageUrl) async {
    if (imageUrl == null || imageUrl.trim().isEmpty) return;
    try {
      await _repository.deleteItemImage(imageUrl);
    } catch (e) {
      debugPrint('[ItemController] Gagal menghapus foto lama: $e');
    }
  }

  /// Menambahkan kategori baru ke SQLite lokal (`synced = 0`), lalu menyinkronkan jika online.
  Future<CategoryModel?> createCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;

    isSubmitting.value = true;
    try {
      final created = await _repository.createCategory(name: trimmed);
      categories.add(created);
      categories.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      await _refreshSyncQueueAndMaybeSync();

      final syncedNow =
          categories.any((c) => c.id == created.id && c.synced);
      _showMessage(
        title: 'Kategori Ditambahkan',
        message: syncedNow
            ? 'Kategori "${created.name}" berhasil disimpan & disinkronkan.'
            : 'Kategori "${created.name}" disimpan lokal (menunggu sinkronisasi).',
      );
      return created;
    } catch (e) {
      _showMessage(
        title: 'Gagal Menambah Kategori',
        message: _mapError(e),
        isError: true,
      );
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Menyimpan barang baru atau pembaruan barang ke SQLite lokal terlebih dahulu (`synced = 0`),
  /// termasuk menyimpan foto secara lokal, lalu menyinkronkan ke Supabase bila online.
  Future<ItemModel?> saveItem({
    ItemModel? editingItem,
    required String name,
    required String sku,
    String? categoryId,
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
    String? imageMimeType,
    bool removeExistingImage = false,
    bool showSuccessSnackbar = true,
  }) async {
    if (isSubmitting.value) return null;
    isSubmitting.value = true;

    try {
      final hasNewPhoto = imageBytes != null && imageFileName != null;
      if (hasNewPhoto) {
        isUploadingPhoto.value = true;
      }

      String? categoryName;
      if (categoryId != null && categoryId.isNotEmpty) {
        for (final cat in categories) {
          if (cat.id == categoryId) {
            categoryName = cat.name;
            break;
          }
        }
      }

      final savedLocal = await _repository.saveItemLocal(
        editingItem: editingItem,
        name: name,
        sku: sku,
        categoryId: categoryId,
        categoryName: categoryName,
        unit: unit,
        stock: stock,
        minStock: minStock,
        rackLocation: rackLocation,
        latitude: latitude,
        longitude: longitude,
        locationAddress: locationAddress,
        locationStreet: locationStreet,
        locationVillage: locationVillage,
        locationDistrict: locationDistrict,
        locationCity: locationCity,
        locationProvince: locationProvince,
        locationPostalCode: locationPostalCode,
        clearLocation: clearLocation,
        imageBytes: imageBytes,
        imageFileName: imageFileName,
        removeExistingImage: removeExistingImage,
      );

      if (editingItem == null) {
        items.insert(0, savedLocal);
      } else {
        final index = items.indexWhere((element) => element.id == savedLocal.id);
        if (index != -1) {
          items[index] = savedLocal;
        } else {
          items.insert(0, savedLocal);
        }
      }

      await _evaluateLowStockNotifications();
      await _refreshSyncQueueAndMaybeSync();

      final latest = findById(savedLocal.id) ?? savedLocal;
      final isOnline =
          Get.isRegistered<SyncController>() &&
          Get.find<SyncController>().isOnline.value;

      if (showSuccessSnackbar) {
        _showMessage(
          title: editingItem == null ? 'Berhasil' : 'Edit Barang Berhasil',
          message: editingItem == null
              ? (latest.synced
                    ? 'Barang "${latest.name}" berhasil disimpan & disinkronkan.'
                    : 'Barang "${latest.name}" disimpan di perangkat${isOnline ? '.' : ' (offline, menunggu sinkronisasi).'}')
              : (latest.synced
                    ? 'Perubahan pada "${latest.name}" berhasil disimpan & disinkronkan.'
                    : 'Perubahan "${latest.name}" disimpan lokal (menunggu sinkronisasi).'),
        );
      }

      return latest;
    } on StorageException catch (e) {
      _showMessage(
        title: 'Gagal Mengunggah Foto',
        message: _mapError(e),
        isError: true,
      );
      return null;
    } catch (e) {
      _showMessage(
        title: editingItem == null
            ? 'Gagal Menambah Barang'
            : 'Gagal Memperbarui Barang',
        message: _mapError(e),
        isError: true,
      );
      return null;
    } finally {
      isUploadingPhoto.value = false;
      isSubmitting.value = false;
    }
  }

  /// Menghapus permanen atau menonaktifkan barang secara lokal (`synced = 0`),
  /// lalu menyinkronkan ke Supabase bila online.
  Future<bool> deleteItem(ItemModel item) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final permanentlyDeleted = await _repository.deleteOrDeactivateItemLocal(
        item,
      );
      items.removeWhere((element) => element.id == item.id);
      inactiveItems.removeWhere((element) => element.id == item.id);
      inactiveItems.insert(
        0,
        item.copyWith(
          isActive: false,
          isDeleted: permanentlyDeleted,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      await _evaluateLowStockNotifications();
      await _refreshSyncQueueAndMaybeSync();

      _showMessage(
        title: permanentlyDeleted ? 'Barang Dihapus' : 'Barang Dinonaktifkan',
        message: permanentlyDeleted
            ? '"${item.name}" berhasil dihapus.'
            : '"${item.name}" memiliki riwayat transaksi sehingga dinonaktifkan (soft delete).',
      );
      return true;
    } catch (e) {
      _showMessage(
        title: 'Gagal Menghapus Barang',
        message: _mapError(e),
        isError: true,
      );
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Membersihkan state memori saat logout.
  void clearLocalState() {
    items.clear();
    inactiveItems.clear();
    categories.clear();
    searchQuery.value = '';
    selectedCategoryId.value = null;
    stockStatusFilter.value = ItemStockStatusFilter.all;
    errorMessage.value = null;
  }

  Future<void> _refreshSyncQueueAndMaybeSync() async {
    if (!Get.isRegistered<SyncController>()) return;
    final syncCtrl = Get.find<SyncController>();
    await syncCtrl.refreshPendingStatus();
    if (syncCtrl.isOnline.value) {
      await syncCtrl.syncNow(silent: true);
    }
  }

  Future<void> _evaluateLowStockNotifications() async {
    if (!Get.isRegistered<NotificationController>()) return;
    await Get.find<NotificationController>().evaluateItems(items.toList());
  }

  String? validateRequired(String? value, String fieldLabel) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    return null;
  }

  String? validateNonNegativeInt(String? value, String fieldLabel) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return '$fieldLabel harus berupa angka bulat.';
    }
    if (parsed < 0) {
      return '$fieldLabel tidak boleh kurang dari 0.';
    }
    return null;
  }

  String _mapError(Object error) {
    if (error is PostgrestException) {
      if (error.code == '23505') {
        return 'Data duplikat terdeteksi (SKU atau nama kategori sudah ada).';
      }
      if (error.code == '42P01') {
        return 'Tabel database belum tersedia di Supabase. Jalankan SQL schema terlebih dahulu.';
      }
      return error.message;
    }
    if (error is StorageException) {
      return 'Gagal mengunggah foto ke Supabase Storage (${error.message}). Pastikan bucket "${ItemRepository.imageBucket}" dan policy RLS Storage sudah dibuat.';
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
    LuxuryToast.showStatus(
      title: title,
      message: message,
      isError: isError,
    );
  }
}

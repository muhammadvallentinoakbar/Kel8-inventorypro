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
import '../../notifications/controllers/notification_controller.dart';

/// Controller GetX untuk mengelola daftar barang, filter, foto, CRUD, dan ringkasan stok.
class ItemController extends GetxController {
  ItemController({
    ItemRepository? repository,
    ImagePickerService? imagePickerService,
  }) : _repository = repository ?? Get.find<ItemRepository>(),
       _imagePickerService =
           imagePickerService ??
           (Get.isRegistered<ImagePickerService>()
               ? Get.find<ImagePickerService>()
               : ImagePickerService());

  final ItemRepository _repository;
  final ImagePickerService _imagePickerService;

  final RxList<ItemModel> items = <ItemModel>[].obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isUploadingPhoto = false.obs;
  final RxString searchQuery = ''.obs;
  final RxnString selectedCategoryId = RxnString();
  final RxnString errorMessage = RxnString();

  /// Jumlah total produk aktif (digunakan juga pada Dashboard).
  int get totalProducts => items.length;

  /// Akumulasi total stok seluruh barang aktif (digunakan pada Dashboard).
  int get totalAvailableStock =>
      items.fold<int>(0, (sum, item) => sum + item.stock);

  /// Jumlah produk dengan kondisi stok menipis (`stock <= minStock`).
  int get lowStockCount => items.where((item) => item.isLowStock).length;

  /// Daftar barang setelah diterapkan filter kategori dan pencarian nama/SKU.
  List<ItemModel> get filteredItems {
    final query = searchQuery.value.trim().toLowerCase();
    final categoryId = selectedCategoryId.value;

    return items.where((item) {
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
    if (SupabaseService.isInitialized &&
        Get.isRegistered<SupabaseService>() &&
        SupabaseService.to.isAuthenticated) {
      loadInitialData();
    }
  }

  /// Memuat ulang seluruh barang dan kategori dari Supabase.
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
      final results = await Future.wait([
        _repository.fetchItems(),
        _repository.fetchCategories(),
      ]);
      items.assignAll(results[0] as List<ItemModel>);
      categories.assignAll(results[1] as List<CategoryModel>);
      await _evaluateLowStockNotifications();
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
  Future<PickedImageResult?> pickItemPhoto(ImageSource source) async {
    try {
      return await _imagePickerService.pickAndValidateImage(source);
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

  /// Menambahkan kategori baru ke Supabase dan memperbarui daftar kategori.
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
      _showMessage(
        title: 'Kategori Ditambahkan',
        message: 'Kategori "${created.name}" berhasil disimpan.',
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

  /// Menyimpan barang baru atau memperbarui barang yang sudah ada ke Supabase.
  ///
  /// Jika ada foto baru, foto diunggah terlebih dahulu sebelum menyimpan record
  /// dan sebelum menghapus foto lama agar data tetap aman jika upload gagal.
  Future<ItemModel?> saveItem({
    ItemModel? editingItem,
    required String name,
    required String sku,
    String? categoryId,
    required String unit,
    required int stock,
    required int minStock,
    String? rackLocation,
    Uint8List? imageBytes,
    String? imageFileName,
    String? imageMimeType,
    bool removeExistingImage = false,
  }) async {
    if (isSubmitting.value) return null;
    isSubmitting.value = true;

    final previousImageUrl = editingItem?.imageUrl;

    try {
      String? resolvedImageUrl = removeExistingImage
          ? null
          : (ItemRepository.isValidImageUrl(previousImageUrl)
                ? previousImageUrl!.trim()
                : null);

      final hasNewPhoto = imageBytes != null && imageFileName != null;
      if (hasNewPhoto) {
        resolvedImageUrl = await uploadItemPhoto(
          bytes: imageBytes,
          fileName: imageFileName,
          mimeType: imageMimeType,
        );
      }

      final payload = ItemModel(
        id: editingItem?.id ?? '',
        userId: editingItem?.userId ?? '',
        categoryId: (categoryId == null || categoryId.isEmpty)
            ? null
            : categoryId,
        name: name.trim(),
        sku: sku.trim(),
        unit: unit.trim(),
        stock: stock,
        minStock: minStock,
        rackLocation: rackLocation?.trim(),
        imageUrl: resolvedImageUrl,
        isActive: editingItem?.isActive ?? true,
        hasTransactions: editingItem?.hasTransactions ?? false,
      );

      final ItemModel saved;
      if (editingItem == null) {
        saved = await _repository.createItem(payload);
        items.insert(0, saved);
        _showMessage(
          title: 'Berhasil',
          message: hasNewPhoto
              ? 'Barang "${saved.name}" dan fotonya berhasil disimpan.'
              : 'Barang "${saved.name}" berhasil ditambahkan.',
        );
      } else {
        saved = await _repository.updateItem(payload);
        final index = items.indexWhere((element) => element.id == saved.id);
        if (index != -1) {
          items[index] = saved;
        } else {
          items.insert(0, saved);
        }

        // Hapus foto lama hanya setelah foto pengganti/penghapusan tersimpan di DB.
        if ((hasNewPhoto || removeExistingImage) &&
            previousImageUrl != null &&
            previousImageUrl != resolvedImageUrl) {
          await deleteStoredPhotoSafely(previousImageUrl);
        }

        _showMessage(
          title: 'Berhasil',
          message: 'Perubahan pada "${saved.name}" berhasil disimpan.',
        );
      }

      await _evaluateLowStockNotifications();
      return saved;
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

  /// Menghapus permanen atau menonaktifkan barang jika sudah memiliki riwayat transaksi.
  Future<bool> deleteItem(ItemModel item) async {
    if (isSubmitting.value) return false;
    isSubmitting.value = true;

    try {
      final permanentlyDeleted = await _repository.deleteOrDeactivateItem(item);
      items.removeWhere((element) => element.id == item.id);
      await _evaluateLowStockNotifications();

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

  /// Membersihkan state lokal saat logout.
  void clearLocalState() {
    items.clear();
    categories.clear();
    searchQuery.value = '';
    selectedCategoryId.value = null;
    errorMessage.value = null;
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

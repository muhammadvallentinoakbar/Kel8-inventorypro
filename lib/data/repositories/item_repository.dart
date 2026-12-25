import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../local/local_inventory_store.dart';
import '../local/local_store_factory.dart';
import '../models/category_model.dart';
import '../models/item_model.dart';
import '../remote/supabase_service.dart';
import '../services/local_image_storage.dart';

/// Repository offline-first untuk CRUD barang, kategori, dan upload foto.
///
/// Seluruh perubahan ditulis terlebih dahulu ke penyimpanan lokal (SQLite)
/// dengan status `synced = 0`, kemudian disinkronkan ke Supabase saat online.
class ItemRepository {
  ItemRepository({
    SupabaseService? supabaseService,
    LocalInventoryStore? localStore,
    LocalImageStorage? localImageStorage,
  }) : _supabaseService = supabaseService ?? SupabaseService.to,
       _localStore = localStore ?? createDefaultLocalInventoryStore(),
       _localImageStorage = localImageStorage ?? const LocalImageStorage();

  final SupabaseService _supabaseService;
  final LocalInventoryStore _localStore;
  final LocalImageStorage _localImageStorage;

  static const String _itemsTable = 'items';
  static const String _categoriesTable = 'categories';
  static const String imageBucket = 'item-images';
  static final Random _random = Random();
  static const Uuid _uuid = Uuid();

  LocalInventoryStore get localStore => _localStore;
  LocalImageStorage get localImageStorage => _localImageStorage;

  /// Memvalidasi bahwa URL foto memiliki skema http/https dan host yang valid.
  static bool isValidImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final uri = Uri.tryParse(url.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  SupabaseClient get _client => _supabaseService.client;

  String get _requireUserId {
    final userId = _supabaseService.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw StateError('Pengguna belum login. Silakan login terlebih dahulu.');
    }
    return userId;
  }

  /// Mengambil seluruh barang aktif dari penyimpanan lokal SQLite.
  Future<List<ItemModel>> fetchItems({String? userId}) async {
    final resolvedUserId = userId ?? _requireUserId;
    return _localStore.getItems(resolvedUserId, activeOnly: true);
  }

  /// Mengambil barang yang dinonaktifkan/dihapus (soft delete) dari penyimpanan
  /// lokal SQLite milik pengguna aktif untuk riwayat aktivitas.
  Future<List<ItemModel>> fetchInactiveItems({String? userId}) async {
    if (!SupabaseService.isInitialized || !_supabaseService.isAuthenticated) {
      return const [];
    }
    final resolvedUserId = userId ?? _requireUserId;
    final allItems = await _localStore.getItems(
      resolvedUserId,
      activeOnly: false,
    );
    return allItems.where((item) => !item.isActive || item.isDeleted).toList();
  }

  /// Mengambil daftar kategori dari penyimpanan lokal SQLite.
  Future<List<CategoryModel>> fetchCategories({String? userId}) async {
    final resolvedUserId = userId ?? _requireUserId;
    return _localStore.getCategories(resolvedUserId);
  }

  /// Membuat kategori baru ke SQLite lokal (`synced = 0`).
  Future<CategoryModel> createCategory({
    required String name,
    String? description,
    String? userId,
  }) async {
    final resolvedUserId = userId ?? _requireUserId;
    final trimmedName = name.trim();
    final existing = await _localStore.getCategoryByName(
      resolvedUserId,
      trimmedName,
    );
    if (existing != null) {
      throw StateError('Kategori "$trimmedName" sudah ada.');
    }

    final now = DateTime.now().toUtc();
    final model = CategoryModel(
      id: _uuid.v4(),
      userId: resolvedUserId,
      name: trimmedName,
      description: description?.trim(),
      createdAt: now,
      updatedAt: now,
      synced: false,
      isDeleted: false,
    );

    await _localStore.upsertCategory(model);
    return model;
  }

  /// Menyimpan barang baru atau pembaruan barang ke SQLite lokal (`synced = 0`),
  /// termasuk menyimpan foto secara lokal agar aman saat offline maupun gagal upload.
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
    final resolvedUserId = userId ?? _requireUserId;
    final trimmedSku = sku.trim();

    final duplicate = await _localStore.getItemBySku(resolvedUserId, trimmedSku);
    if (duplicate != null && duplicate.id != editingItem?.id) {
      throw StateError('SKU "$trimmedSku" sudah digunakan oleh barang lain.');
    }

    final now = DateTime.now().toUtc();
    String? localImagePath = editingItem?.localImagePath;
    String? imageUrl = editingItem?.imageUrl;
    bool pendingImageDelete = editingItem?.pendingImageDelete ?? false;

    if (imageBytes != null && imageFileName != null) {
      final previousTempPath = localImagePath;
      localImagePath = await _localImageStorage.saveImageBytes(
        bytes: imageBytes,
        fileName: imageFileName,
      );
      if (previousTempPath != null &&
          previousTempPath.isNotEmpty &&
          previousTempPath != localImagePath) {
        await _localImageStorage.deleteImage(previousTempPath);
      }
      pendingImageDelete = false;
    } else if (removeExistingImage) {
      if (localImagePath != null && localImagePath.isNotEmpty) {
        await _localImageStorage.deleteImage(localImagePath);
      }
      localImagePath = null;
      if (isValidImageUrl(imageUrl)) {
        pendingImageDelete = true;
      }
      imageUrl = null;
    }

    String? resolvedCategoryName = categoryName;
    if ((resolvedCategoryName == null || resolvedCategoryName.isEmpty) &&
        categoryId != null &&
        categoryId.isNotEmpty) {
      final cat = await _localStore.getCategoryById(categoryId);
      resolvedCategoryName = cat?.name;
    }

    final hasTx = editingItem == null
        ? false
        : (editingItem.hasTransactions ||
              await _localStore.hasTransactionsForItem(editingItem.id));

    final model = ItemModel(
      id: editingItem?.id ?? _uuid.v4(),
      userId: resolvedUserId,
      categoryId: (categoryId == null || categoryId.isEmpty)
          ? null
          : categoryId,
      categoryName: resolvedCategoryName,
      name: name.trim(),
      sku: trimmedSku,
      unit: unit.trim(),
      stock: editingItem != null ? editingItem.stock : stock,
      minStock: minStock,
      rackLocation: rackLocation?.trim(),
      latitude: clearLocation ? null : (latitude ?? editingItem?.latitude),
      longitude: clearLocation ? null : (longitude ?? editingItem?.longitude),
      locationAddress: clearLocation
          ? null
          : (locationAddress?.trim() ?? editingItem?.locationAddress),
      locationStreet: clearLocation
          ? null
          : (locationStreet?.trim() ?? editingItem?.locationStreet),
      locationVillage: clearLocation
          ? null
          : (locationVillage?.trim() ?? editingItem?.locationVillage),
      locationDistrict: clearLocation
          ? null
          : (locationDistrict?.trim() ?? editingItem?.locationDistrict),
      locationCity: clearLocation
          ? null
          : (locationCity?.trim() ?? editingItem?.locationCity),
      locationProvince: clearLocation
          ? null
          : (locationProvince?.trim() ?? editingItem?.locationProvince),
      locationPostalCode: clearLocation
          ? null
          : (locationPostalCode?.trim() ?? editingItem?.locationPostalCode),
      imageUrl: imageUrl,
      localImagePath: localImagePath,
      pendingImageDelete: pendingImageDelete,
      isActive: editingItem?.isActive ?? true,
      hasTransactions: hasTx,
      isDeleted: false,
      synced: false,
      syncError: null,
      createdAt: editingItem?.createdAt ?? now,
      updatedAt: now,
    );

    await _localStore.upsertItem(model);
    return (await _localStore.getItemById(model.id)) ?? model;
  }

  /// Menghapus atau menonaktifkan barang secara lokal (`synced = 0`).
  ///
  /// Mengembalikan `true` jika ditandai hapus permanen, `false` jika dinonaktifkan (soft delete).
  Future<bool> deleteOrDeactivateItemLocal(ItemModel item) async {
    final hasHistory =
        item.hasTransactions ||
        await _localStore.hasTransactionsForItem(item.id);
    final now = DateTime.now().toUtc();

    if (hasHistory) {
      await _localStore.upsertItem(
        item.copyWith(
          isActive: false,
          hasTransactions: true,
          synced: false,
          updatedAt: now,
          clearSyncError: true,
        ),
      );
      return false;
    }

    await _localStore.upsertItem(
      item.copyWith(
        isActive: false,
        isDeleted: true,
        synced: false,
        updatedAt: now,
        clearSyncError: true,
      ),
    );
    return true;
  }

  // ===========================================================================
  // Operasi Remote Supabase (digunakan oleh SyncRepository)
  // ===========================================================================

  /// Mengambil seluruh barang aktif dari Supabase untuk pengguna aktif.
  Future<List<ItemModel>> fetchRemoteItems({bool activeOnly = true}) async {
    final userId = _requireUserId;
    var query = _client
        .from(_itemsTable)
        .select('*, categories(name)')
        .eq('user_id', userId);
    if (activeOnly) {
      query = query.eq('is_active', true);
    }
    final response = await query.order('updated_at', ascending: false);

    return (response as List<dynamic>)
        .map(
          (row) => ItemModel.fromJson(
            row as Map<String, dynamic>,
          ).copyWith(synced: true),
        )
        .toList();
  }

  /// Mengambil satu item dari Supabase berdasarkan [itemId], atau `null` jika tidak ada.
  Future<ItemModel?> fetchRemoteItemById(String itemId) async {
    final userId = _requireUserId;
    final response = await _client
        .from(_itemsTable)
        .select('*, categories(name)')
        .eq('id', itemId)
        .eq('user_id', userId)
        .maybeSingle();
    if (response == null) return null;
    return ItemModel.fromJson(response).copyWith(synced: true);
  }

  /// Mencari barang aktif dengan SKU sama di Supabase (untuk deteksi konflik SKU).
  Future<ItemModel?> fetchRemoteItemBySku(String sku) async {
    final userId = _requireUserId;
    final response = await _client
        .from(_itemsTable)
        .select('*, categories(name)')
        .eq('user_id', userId)
        .eq('is_active', true)
        .ilike('sku', sku.trim())
        .maybeSingle();
    if (response == null) return null;
    return ItemModel.fromJson(response).copyWith(synced: true);
  }

  /// Mengambil daftar kategori dari Supabase.
  Future<List<CategoryModel>> fetchRemoteCategories() async {
    final userId = _requireUserId;
    final response = await _client
        .from(_categoriesTable)
        .select()
        .eq('user_id', userId)
        .order('name', ascending: true);

    return (response as List<dynamic>)
        .map(
          (row) => CategoryModel.fromJson(
            row as Map<String, dynamic>,
          ).copyWith(synced: true),
        )
        .toList();
  }

  /// Mencari kategori di Supabase berdasarkan ID.
  Future<CategoryModel?> fetchRemoteCategoryById(String categoryId) async {
    final userId = _requireUserId;
    final response = await _client
        .from(_categoriesTable)
        .select()
        .eq('id', categoryId)
        .eq('user_id', userId)
        .maybeSingle();
    if (response == null) return null;
    return CategoryModel.fromJson(response).copyWith(synced: true);
  }

  /// Mencari kategori di Supabase berdasarkan nama (case-insensitive).
  Future<CategoryModel?> fetchRemoteCategoryByName(String name) async {
    final userId = _requireUserId;
    final response = await _client
        .from(_categoriesTable)
        .select()
        .eq('user_id', userId)
        .ilike('name', name.trim())
        .maybeSingle();
    if (response == null) return null;
    return CategoryModel.fromJson(response).copyWith(synced: true);
  }

  /// Menyimpan atau memperbarui kategori di Supabase dengan ID stabil.
  Future<CategoryModel> upsertRemoteCategory(CategoryModel category) async {
    final userId = _requireUserId;
    final existing = await fetchRemoteCategoryById(category.id);
    if (existing != null) {
      final response = await _client
          .from(_categoriesTable)
          .update({
            'name': category.name.trim(),
            'description': category.description?.trim(),
          })
          .eq('id', category.id)
          .eq('user_id', userId)
          .select()
          .single();
      return CategoryModel.fromJson(response).copyWith(synced: true);
    }

    final payload = category.copyWith(userId: userId).toInsertJson();
    final response = await _client
        .from(_categoriesTable)
        .insert(payload)
        .select()
        .single();
    return CategoryModel.fromJson(response).copyWith(synced: true);
  }

  /// Mengunggah foto barang ke Supabase Storage pada folder `user_id`
  /// dengan nama file unik dan mengembalikan public URL yang valid.
  Future<String> uploadItemImage({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    final userId = _requireUserId;
    final sanitizedName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final uniqueSuffix =
        '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(999999)}';
    final storagePath = '$userId/${uniqueSuffix}_$sanitizedName';

    final extension = sanitizedName.split('.').last.toLowerCase();
    final resolvedContentType =
        contentType ??
        switch (extension) {
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => 'image/jpeg',
        };

    await _client.storage
        .from(imageBucket)
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: resolvedContentType,
            upsert: false,
          ),
        );

    final publicUrl = _client.storage
        .from(imageBucket)
        .getPublicUrl(storagePath);

    if (!isValidImageUrl(publicUrl)) {
      throw const StorageException(
        'URL foto dari Supabase Storage tidak valid.',
      );
    }

    return publicUrl;
  }

  /// Menghapus foto barang milik pengguna dari Supabase Storage berdasarkan [imageUrl].
  Future<void> deleteItemImage(String imageUrl) async {
    final userId = _requireUserId;
    final storagePath = extractStoragePath(imageUrl);
    if (storagePath == null || !storagePath.startsWith('$userId/')) {
      return;
    }

    await _client.storage.from(imageBucket).remove([storagePath]);
  }

  /// Mengekstrak path objek di dalam bucket [imageBucket] dari public/signed URL.
  static String? extractStoragePath(String imageUrl) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return null;

    final markers = [
      '/storage/v1/object/public/$imageBucket/',
      '/storage/v1/object/sign/$imageBucket/',
      '/storage/v1/object/authenticated/$imageBucket/',
    ];

    for (final marker in markers) {
      final idx = trimmed.indexOf(marker);
      if (idx != -1) {
        var relative = trimmed.substring(idx + marker.length);
        final queryIndex = relative.indexOf('?');
        if (queryIndex != -1) {
          relative = relative.substring(0, queryIndex);
        }
        relative = Uri.decodeFull(relative);
        return relative.isEmpty ? null : relative;
      }
    }

    return null;
  }

  /// Menambahkan barang baru ke tabel `items` Supabase dengan ID stabil.
  Future<ItemModel> createItem(ItemModel item) async {
    final userId = _requireUserId;
    final prepared = item.copyWith(userId: userId, isActive: item.isActive);
    final payload = prepared.toPayload(
      includeId: item.id.trim().isNotEmpty,
      includeStock: true,
    );
    payload['image_url'] = isValidImageUrl(item.imageUrl)
        ? item.imageUrl!.trim()
        : null;

    try {
      final response = await _client
          .from(_itemsTable)
          .insert(payload)
          .select('*, categories(name)')
          .single();

      return ItemModel.fromJson(response).copyWith(synced: true);
    } on PostgrestException catch (e) {
      if (!_isMissingLocationColumnError(e)) rethrow;
      // Fallback kompatibel jika kolom GPS belum dimigrasi di database Supabase.
      final legacyPayload = prepared.toPayload(
        includeId: item.id.trim().isNotEmpty,
        includeStock: true,
        includeLocationColumns: false,
      );
      legacyPayload['image_url'] = payload['image_url'];
      final response = await _client
          .from(_itemsTable)
          .insert(legacyPayload)
          .select('*, categories(name)')
          .single();
      return _mergeLocalLocationOnFallback(
        ItemModel.fromJson(response).copyWith(synced: true),
        item,
      );
    }
  }

  /// Memperbarui data barang yang sudah ada di Supabase.
  Future<ItemModel> updateItem(
    ItemModel item, {
    bool includeStock = false,
  }) async {
    final userId = _requireUserId;
    final prepared = item.copyWith(userId: userId);
    final payload = prepared.toPayload(
      includeId: false,
      includeStock: includeStock,
    );
    payload['image_url'] = isValidImageUrl(item.imageUrl)
        ? item.imageUrl!.trim()
        : null;

    try {
      final response = await _client
          .from(_itemsTable)
          .update(payload)
          .eq('id', item.id)
          .eq('user_id', userId)
          .select('*, categories(name)')
          .single();

      return ItemModel.fromJson(response).copyWith(synced: true);
    } on PostgrestException catch (e) {
      if (!_isMissingLocationColumnError(e)) rethrow;
      final legacyPayload = prepared.toPayload(
        includeId: false,
        includeStock: includeStock,
        includeLocationColumns: false,
      );
      legacyPayload['image_url'] = payload['image_url'];
      final response = await _client
          .from(_itemsTable)
          .update(legacyPayload)
          .eq('id', item.id)
          .eq('user_id', userId)
          .select('*, categories(name)')
          .single();
      return _mergeLocalLocationOnFallback(
        ItemModel.fromJson(response).copyWith(synced: true),
        item,
      );
    }
  }

  bool _isMissingLocationColumnError(PostgrestException error) {
    final code = (error.code ?? '').toUpperCase();
    final msg = error.message.toLowerCase();
    final mentionsLocationColumn =
        msg.contains('latitude') ||
        msg.contains('longitude') ||
        msg.contains('location_');
    return mentionsLocationColumn &&
        (code == 'PGRST204' || code == '42703' || msg.contains('column'));
  }

  ItemModel _mergeLocalLocationOnFallback(ItemModel remote, ItemModel local) {
    return remote.copyWith(
      latitude: local.latitude,
      longitude: local.longitude,
      locationAddress: local.locationAddress,
      locationStreet: local.locationStreet,
      locationVillage: local.locationVillage,
      locationDistrict: local.locationDistrict,
      locationCity: local.locationCity,
      locationProvince: local.locationProvince,
      locationPostalCode: local.locationPostalCode,
    );
  }

  /// Memeriksa apakah barang sudah memiliki riwayat transaksi di Supabase.
  Future<bool> hasTransactionHistory(ItemModel item) async {
    if (item.hasTransactions) return true;

    try {
      final rows = await _client
          .from('stock_transactions')
          .select('id')
          .eq('item_id', item.id)
          .limit(1);
      return (rows as List<dynamic>).isNotEmpty;
    } on PostgrestException {
      return item.hasTransactions;
    }
  }

  /// Menghapus permanen atau menonaktifkan barang di Supabase.
  Future<bool> deleteOrDeactivateItem(ItemModel item) async {
    final userId = _requireUserId;
    final hasHistory = await hasTransactionHistory(item);

    if (hasHistory) {
      await _client
          .from(_itemsTable)
          .update({'is_active': false})
          .eq('id', item.id)
          .eq('user_id', userId);
      return false;
    }

    await _client
        .from(_itemsTable)
        .delete()
        .eq('id', item.id)
        .eq('user_id', userId);

    if (item.imageUrl != null && item.imageUrl!.trim().isNotEmpty) {
      try {
        await deleteItemImage(item.imageUrl!);
      } catch (_) {
        // Best-effort cleanup.
      }
    }
    return true;
  }
}

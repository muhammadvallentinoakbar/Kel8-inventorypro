import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category_model.dart';
import '../models/item_model.dart';
import '../remote/supabase_service.dart';

/// Repository untuk operasi CRUD barang, kategori, dan upload foto ke Supabase.
class ItemRepository {
  ItemRepository({SupabaseService? supabaseService})
    : _supabaseService = supabaseService ?? SupabaseService.to;

  final SupabaseService _supabaseService;

  static const String _itemsTable = 'items';
  static const String _categoriesTable = 'categories';
  static const String imageBucket = 'item-images';
  static final Random _random = Random();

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

  /// Mengambil seluruh barang aktif milik pengguna yang sedang login.
  Future<List<ItemModel>> fetchItems() async {
    final userId = _requireUserId;
    final response = await _client
        .from(_itemsTable)
        .select('*, categories(name)')
        .eq('user_id', userId)
        .eq('is_active', true)
        .order('updated_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => ItemModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// Mengambil daftar kategori milik pengguna yang sedang login.
  Future<List<CategoryModel>> fetchCategories() async {
    final userId = _requireUserId;
    final response = await _client
        .from(_categoriesTable)
        .select()
        .eq('user_id', userId)
        .order('name', ascending: true);

    return (response as List<dynamic>)
        .map((row) => CategoryModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// Membuat kategori baru di Supabase.
  Future<CategoryModel> createCategory({
    required String name,
    String? description,
  }) async {
    final userId = _requireUserId;
    final model = CategoryModel(
      id: '',
      userId: userId,
      name: name,
      description: description,
    );

    final response = await _client
        .from(_categoriesTable)
        .insert(model.toInsertJson())
        .select()
        .single();

    return CategoryModel.fromJson(response);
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

  /// Menambahkan barang baru ke tabel `items` Supabase.
  Future<ItemModel> createItem(ItemModel item) async {
    final userId = _requireUserId;
    final payload = item.copyWith(userId: userId, isActive: true).toPayload();
    payload['image_url'] = isValidImageUrl(item.imageUrl)
        ? item.imageUrl!.trim()
        : null;

    final response = await _client
        .from(_itemsTable)
        .insert(payload)
        .select('*, categories(name)')
        .single();

    return ItemModel.fromJson(response);
  }

  /// Memperbarui data barang yang sudah ada di Supabase.
  Future<ItemModel> updateItem(ItemModel item) async {
    final userId = _requireUserId;
    final payload = item.copyWith(userId: userId).toPayload();
    payload['image_url'] = isValidImageUrl(item.imageUrl)
        ? item.imageUrl!.trim()
        : null;

    final response = await _client
        .from(_itemsTable)
        .update(payload)
        .eq('id', item.id)
        .eq('user_id', userId)
        .select('*, categories(name)')
        .single();

    return ItemModel.fromJson(response);
  }

  /// Memeriksa apakah barang sudah memiliki riwayat transaksi.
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
      // Jika tabel stock_transactions belum dibuat, gunakan flag hasTransactions.
      return item.hasTransactions;
    }
  }

  /// Menghapus permanen jika belum ada riwayat transaksi, atau menonaktifkan
  /// (`is_active = false`) jika sudah memiliki riwayat transaksi.
  ///
  /// Mengembalikan `true` jika dihapus permanen, `false` jika dinonaktifkan.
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
        // Penghapusan file storage bersifat best-effort setelah record terhapus.
      }
    }
    return true;
  }
}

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
  static const String _imageBucket = 'item-images';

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

  /// Mengunggah foto barang ke Supabase Storage dan mengembalikan public URL.
  Future<String> uploadItemImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final userId = _requireUserId;
    final sanitizedName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        '$userId/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

    final extension = sanitizedName.split('.').last.toLowerCase();
    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    await _client.storage
        .from(_imageBucket)
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    return _client.storage.from(_imageBucket).getPublicUrl(storagePath);
  }

  /// Menambahkan barang baru ke tabel `items` Supabase.
  Future<ItemModel> createItem(ItemModel item) async {
    final userId = _requireUserId;
    final payload = item.copyWith(userId: userId, isActive: true).toPayload();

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
    return true;
  }
}

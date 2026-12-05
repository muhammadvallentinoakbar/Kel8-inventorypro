import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/category_model.dart';
import '../models/item_model.dart';
import '../models/stock_transaction_model.dart';
import '../models/sync_models.dart';
import 'local_inventory_store.dart';

/// Fallback penyimpanan lokal berbasis `SharedPreferences` untuk Flutter Web
/// ketika `sqflite` native tidak tersedia di browser.
class WebLocalInventoryStore implements LocalInventoryStore {
  WebLocalInventoryStore({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  static const String _usersKey = 'inventorypro_web_users';
  static const String _categoriesKey = 'inventorypro_web_categories';
  static const String _itemsKey = 'inventorypro_web_items';
  static const String _txKey = 'inventorypro_web_transactions';
  static const String _conflictsKey = 'inventorypro_web_conflicts';

  Future<List<Map<String, dynamic>>> _readList(String key) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, dynamic>>[];
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  Future<void> _writeList(String key, List<Map<String, dynamic>> list) async {
    final prefs = await _prefsProvider();
    await prefs.setString(key, jsonEncode(list));
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<void> upsertUserProfile({
    required String id,
    required String email,
    String? fullName,
    String role = 'Admin',
  }) async {
    final rows = await _readList(_usersKey);
    rows.removeWhere((r) => r['id'] == id);
    rows.add({
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'synced': 1,
    });
    await _writeList(_usersKey, rows);
  }

  @override
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final rows = await _readList(_usersKey);
    for (final r in rows) {
      if (r['id'] == userId) return r;
    }
    return null;
  }

  @override
  Future<List<CategoryModel>> getCategories(String userId) async {
    final rows = await _readList(_categoriesKey);
    final list = rows
        .map(CategoryModel.fromSqlite)
        .where((c) => c.userId == userId && !c.isDeleted)
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Future<List<CategoryModel>> getUnsyncedCategories(String userId) async {
    final rows = await _readList(_categoriesKey);
    return rows
        .map(CategoryModel.fromSqlite)
        .where((c) => c.userId == userId && !c.synced)
        .toList();
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    final rows = await _readList(_categoriesKey);
    for (final r in rows) {
      if (r['id'] == id) return CategoryModel.fromSqlite(r);
    }
    return null;
  }

  @override
  Future<CategoryModel?> getCategoryByName(String userId, String name) async {
    final target = name.trim().toLowerCase();
    final categories = await getCategories(userId);
    for (final c in categories) {
      if (c.name.trim().toLowerCase() == target) return c;
    }
    return null;
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    final rows = await _readList(_categoriesKey);
    rows.removeWhere((r) => r['id'] == category.id);
    rows.add(category.toSqlite());
    await _writeList(_categoriesKey, rows);
  }

  @override
  Future<void> markCategorySynced(String id, {DateTime? updatedAt}) async {
    final rows = await _readList(_categoriesKey);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['id'] == id) {
        rows[i]['synced'] = 1;
        if (updatedAt != null) {
          rows[i]['updated_at'] = updatedAt.toUtc().toIso8601String();
        }
      }
    }
    await _writeList(_categoriesKey, rows);
  }

  @override
  Future<void> replaceCategoryId({
    required String userId,
    required String oldId,
    required CategoryModel remoteCategory,
  }) async {
    final catRows = await _readList(_categoriesKey);
    catRows.removeWhere(
      (r) =>
          (r['id'] == oldId || r['id'] == remoteCategory.id) &&
          r['user_id'] == userId,
    );
    catRows.add(remoteCategory.copyWith(synced: true).toSqlite());
    await _writeList(_categoriesKey, catRows);

    final itemRows = await _readList(_itemsKey);
    for (var i = 0; i < itemRows.length; i++) {
      if (itemRows[i]['user_id'] == userId &&
          itemRows[i]['category_id'] == oldId) {
        itemRows[i]['category_id'] = remoteCategory.id;
        itemRows[i]['category_name'] = remoteCategory.name;
      }
    }
    await _writeList(_itemsKey, itemRows);
  }

  @override
  Future<List<ItemModel>> getItems(
    String userId, {
    bool activeOnly = true,
  }) async {
    final categories = await getCategories(userId);
    final catNames = {for (final c in categories) c.id: c.name};
    final rows = await _readList(_itemsKey);
    final items = rows
        .map(ItemModel.fromSqlite)
        .where(
          (i) =>
              i.userId == userId &&
              !i.isDeleted &&
              (!activeOnly || i.isActive),
        )
        .map(
          (i) => i.categoryId != null && catNames.containsKey(i.categoryId)
              ? i.copyWith(categoryName: catNames[i.categoryId])
              : i,
        )
        .toList();
    items.sort(
      (a, b) => (b.updatedAt ?? DateTime(1970)).compareTo(
        a.updatedAt ?? DateTime(1970),
      ),
    );
    return items;
  }

  @override
  Future<List<ItemModel>> getUnsyncedItems(String userId) async {
    final rows = await _readList(_itemsKey);
    return rows
        .map(ItemModel.fromSqlite)
        .where((i) => i.userId == userId && !i.synced)
        .toList();
  }

  @override
  Future<ItemModel?> getItemById(String id) async {
    final rows = await _readList(_itemsKey);
    for (final r in rows) {
      if (r['id'] == id) return ItemModel.fromSqlite(r);
    }
    return null;
  }

  @override
  Future<ItemModel?> getItemBySku(String userId, String sku) async {
    final target = sku.trim().toLowerCase();
    final items = await getItems(userId, activeOnly: true);
    for (final item in items) {
      if (item.sku.trim().toLowerCase() == target) return item;
    }
    return null;
  }

  @override
  Future<void> upsertItem(ItemModel item) async {
    final rows = await _readList(_itemsKey);
    rows.removeWhere((r) => r['id'] == item.id);
    rows.add(item.toSqlite());
    await _writeList(_itemsKey, rows);
  }

  @override
  Future<void> markItemSynced(
    String id, {
    String? imageUrl,
    bool clearImageUrl = false,
    bool clearLocalImagePath = false,
    bool clearPendingImageDelete = false,
    DateTime? updatedAt,
  }) async {
    final rows = await _readList(_itemsKey);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['id'] == id) {
        rows[i]['synced'] = 1;
        rows[i]['sync_error'] = null;
        if (clearImageUrl) {
          rows[i]['image_url'] = null;
        } else if (imageUrl != null) {
          rows[i]['image_url'] = imageUrl;
        }
        if (clearLocalImagePath) {
          rows[i]['local_image_path'] = null;
        }
        if (clearPendingImageDelete) {
          rows[i]['pending_image_delete'] = 0;
        }
        if (updatedAt != null) {
          rows[i]['updated_at'] = updatedAt.toUtc().toIso8601String();
        }
      }
    }
    await _writeList(_itemsKey, rows);
  }

  @override
  Future<void> markItemSyncError(String id, String error) async {
    final rows = await _readList(_itemsKey);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['id'] == id) {
        rows[i]['sync_error'] = error;
      }
    }
    await _writeList(_itemsKey, rows);
  }

  @override
  Future<void> deleteItemHard(String id) async {
    final rows = await _readList(_itemsKey);
    rows.removeWhere((r) => r['id'] == id);
    await _writeList(_itemsKey, rows);
  }

  Future<List<StockTransactionModel>> _enrichTransactions(
    String userId,
    List<StockTransactionModel> list,
  ) async {
    final itemRows = await _readList(_itemsKey);
    final itemLookup = {
      for (final r in itemRows.where((e) => e['user_id'] == userId))
        r['id']?.toString() ?? '': ItemModel.fromSqlite(r),
    };
    return list.map((tx) {
      final item = itemLookup[tx.itemId];
      if (item == null) return tx;
      return tx.copyWith(
        itemName: tx.itemName ?? item.name,
        itemSku: tx.itemSku ?? item.sku,
        itemUnit: tx.itemUnit ?? item.unit,
        itemImageUrl: tx.itemImageUrl ?? item.imageUrl,
        itemLocalImagePath: tx.itemLocalImagePath ?? item.localImagePath,
      );
    }).toList();
  }

  @override
  Future<List<StockTransactionModel>> getTransactions(String userId) async {
    final rows = await _readList(_txKey);
    final list = rows
        .map(StockTransactionModel.fromSqlite)
        .where((t) => t.userId == userId)
        .toList();
    list.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return _enrichTransactions(userId, list);
  }

  @override
  Future<List<StockTransactionModel>> getTransactionsInRange(
    String userId,
    DateTime startUtc,
    DateTime endUtc,
  ) async {
    final all = await getTransactions(userId);
    final s = startUtc.toUtc();
    final e = endUtc.toUtc();
    return all.where((tx) {
      final t = tx.tanggal.toUtc();
      return !t.isBefore(s) && !t.isAfter(e);
    }).toList();
  }

  @override
  Future<List<StockTransactionModel>> getUnsyncedTransactions(
    String userId,
  ) async {
    final rows = await _readList(_txKey);
    final list = rows
        .map(StockTransactionModel.fromSqlite)
        .where((t) => t.userId == userId && !t.synced)
        .toList();
    list.sort(
      (a, b) => (a.createdAt ?? a.tanggal).compareTo(b.createdAt ?? b.tanggal),
    );
    return _enrichTransactions(userId, list);
  }

  @override
  Future<StockTransactionModel?> getTransactionById(String id) async {
    final rows = await _readList(_txKey);
    for (final r in rows) {
      if (r['id'] == id) return StockTransactionModel.fromSqlite(r);
    }
    return null;
  }

  @override
  Future<bool> hasTransactionsForItem(String itemId) async {
    final rows = await _readList(_txKey);
    return rows.any((r) => r['item_id'] == itemId);
  }

  @override
  Future<LocalStockTransactionResult> recordStockTransactionLocal({
    required StockTransactionModel transaction,
    bool validateNonNegative = true,
  }) async {
    if (transaction.jumlah <= 0) {
      throw ArgumentError.value(
        transaction.jumlah,
        'jumlah',
        'Jumlah transaksi harus lebih dari 0.',
      );
    }

    final item = await getItemById(transaction.itemId);
    if (item == null ||
        item.userId != transaction.userId ||
        !item.isActive ||
        item.isDeleted) {
      throw StateError('Barang tidak ditemukan atau sudah dinonaktifkan.');
    }

    final isStockIn = transaction.tipe == StockTransactionType.inType;
    final newStock = isStockIn
        ? item.stock + transaction.jumlah
        : item.stock - transaction.jumlah;

    if (validateNonNegative && newStock < 0) {
      throw StateError(
        'Stok tidak mencukupi. Stok tersedia: ${item.stock}, diminta keluar: ${transaction.jumlah}.',
      );
    }

    final now = DateTime.now().toUtc();
    final savedTx = transaction.copyWith(
      synced: false,
      createdAt: transaction.createdAt ?? now,
      updatedAt: now,
      itemName: transaction.itemName ?? item.name,
      itemSku: transaction.itemSku ?? item.sku,
      itemUnit: transaction.itemUnit ?? item.unit,
      itemImageUrl: transaction.itemImageUrl ?? item.imageUrl,
      itemLocalImagePath: transaction.itemLocalImagePath ?? item.localImagePath,
    );

    final updatedItem = item.copyWith(
      stock: newStock,
      hasTransactions: true,
      updatedAt: now,
    );

    await upsertTransaction(savedTx);
    await upsertItem(updatedItem);

    return LocalStockTransactionResult(
      transaction: savedTx,
      updatedItem: updatedItem,
    );
  }

  @override
  Future<void> upsertTransaction(StockTransactionModel transaction) async {
    final rows = await _readList(_txKey);
    rows.removeWhere((r) => r['id'] == transaction.id);
    rows.add(transaction.toSqlite());
    await _writeList(_txKey, rows);
  }

  @override
  Future<void> markTransactionSynced(
    String id, {
    String? userName,
    DateTime? createdAt,
  }) async {
    final rows = await _readList(_txKey);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['id'] == id) {
        rows[i]['synced'] = 1;
        rows[i]['sync_error'] = null;
        if (userName != null) rows[i]['user_name'] = userName;
        if (createdAt != null) {
          rows[i]['created_at'] = createdAt.toUtc().toIso8601String();
        }
      }
    }
    await _writeList(_txKey, rows);
  }

  @override
  Future<void> markTransactionSyncError(String id, String error) async {
    final rows = await _readList(_txKey);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['id'] == id) {
        rows[i]['sync_error'] = error;
      }
    }
    await _writeList(_txKey, rows);
  }

  @override
  Future<SyncPendingCounts> getPendingCounts(String userId) async {
    final cats = await getUnsyncedCategories(userId);
    final items = await getUnsyncedItems(userId);
    final txs = await getUnsyncedTransactions(userId);
    final photos = items.where((i) => i.hasPendingPhotoUpload).length;
    final conflicts = await getConflicts(userId, unresolvedOnly: true);

    return SyncPendingCounts(
      categories: cats.length,
      items: items.length,
      transactions: txs.length,
      photos: photos,
      unresolvedConflicts: conflicts.length,
    );
  }

  @override
  Future<void> addConflict(SyncConflictModel conflict) async {
    final rows = await _readList(_conflictsKey);
    rows.removeWhere((r) => r['id'] == conflict.id);
    rows.add(conflict.toSqlite());
    await _writeList(_conflictsKey, rows);
  }

  @override
  Future<List<SyncConflictModel>> getConflicts(
    String userId, {
    bool unresolvedOnly = false,
  }) async {
    final rows = await _readList(_conflictsKey);
    return rows
        .map(SyncConflictModel.fromSqlite)
        .where(
          (c) => c.userId == userId && (!unresolvedOnly || !c.resolved),
        )
        .toList();
  }

  @override
  Future<void> resolveConflict(String conflictId) async {
    final rows = await _readList(_conflictsKey);
    for (var i = 0; i < rows.length; i++) {
      if (rows[i]['id'] == conflictId) {
        rows[i]['resolved'] = 1;
      }
    }
    await _writeList(_conflictsKey, rows);
  }

  @override
  Future<void> clearResolvedConflicts(String userId) async {
    final rows = await _readList(_conflictsKey);
    rows.removeWhere((r) => r['user_id'] == userId && r['resolved'] == 1);
    await _writeList(_conflictsKey, rows);
  }
}

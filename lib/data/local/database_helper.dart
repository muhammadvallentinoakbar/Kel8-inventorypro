import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category_model.dart';
import '../models/item_model.dart';
import '../models/stock_transaction_model.dart';
import '../models/sync_models.dart';
import 'local_inventory_store.dart';

/// Helper database SQLite (`sqflite`) untuk penyimpanan offline-first InventoryPro.
class DatabaseHelper implements LocalInventoryStore {
  DatabaseHelper({
    Database? database,
    this.dbName = 'inventory_pro.db',
    this.databaseFactory,
  }) : _injectedDb = database;

  final Database? _injectedDb;
  final String dbName;
  final DatabaseFactory? databaseFactory;

  Database? _db;

  static const int databaseVersion = 3;

  Future<Database> get database async {
    if (_injectedDb != null) return _injectedDb;
    if (_db != null && _db!.isOpen) return _db!;

    final customFactory = databaseFactory;
    if (customFactory != null) {
      final String path;
      if (dbName == inMemoryDatabasePath) {
        path = inMemoryDatabasePath;
      } else {
        final dbDir = await customFactory.getDatabasesPath();
        path = p.join(dbDir, dbName);
      }

      _db = await customFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: databaseVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
      return _db!;
    }

    final String path;
    if (dbName == inMemoryDatabasePath) {
      path = inMemoryDatabasePath;
    } else {
      final dbDir = await getDatabasesPath();
      path = p.join(dbDir, dbName);
    }

    _db = await openDatabase(
      path,
      version: databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  @override
  Future<void> initialize() async {
    await database;
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        full_name TEXT,
        role TEXT NOT NULL DEFAULT 'Admin',
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_categories_user_id ON categories(user_id)
    ''');

    await db.execute('''
      CREATE TABLE items (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        category_id TEXT,
        category_name TEXT,
        name TEXT NOT NULL,
        sku TEXT NOT NULL,
        unit TEXT NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        min_stock INTEGER NOT NULL DEFAULT 0,
        rack_location TEXT,
        latitude REAL,
        longitude REAL,
        location_address TEXT,
        location_street TEXT,
        location_village TEXT,
        location_district TEXT,
        location_city TEXT,
        location_province TEXT,
        location_postal_code TEXT,
        image_url TEXT,
        local_image_path TEXT,
        pending_image_delete INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        has_transactions INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_error TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_items_user_id ON items(user_id)
    ''');
    await db.execute('''
      CREATE INDEX idx_items_synced ON items(synced)
    ''');

    await db.execute('''
      CREATE TABLE stock_transactions (
        id TEXT PRIMARY KEY,
        item_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        tipe TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        catatan TEXT,
        user_name TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_error TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_tx_user_id ON stock_transactions(user_id)
    ''');
    await db.execute('''
      CREATE INDEX idx_tx_item_id ON stock_transactions(item_id)
    ''');
    await db.execute('''
      CREATE INDEX idx_tx_synced ON stock_transactions(synced)
    ''');

    await db.execute('''
      CREATE TABLE sync_conflicts (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        entity_label TEXT NOT NULL,
        conflict_type TEXT NOT NULL,
        local_updated_at TEXT,
        remote_updated_at TEXT,
        resolution TEXT NOT NULL,
        message TEXT NOT NULL,
        resolved INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_conflicts_user_id ON sync_conflicts(user_id)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 3) {
      await _addMissingItemLocationColumns(db);
    }
  }

  Future<void> _addMissingItemLocationColumns(Database db) async {
    final columnsInfo = await db.rawQuery('PRAGMA table_info(items)');
    final existingColumns = columnsInfo
        .map((row) => row['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();

    const targetColumns = <String, String>{
      'latitude': 'REAL',
      'longitude': 'REAL',
      'location_address': 'TEXT',
      'location_street': 'TEXT',
      'location_village': 'TEXT',
      'location_district': 'TEXT',
      'location_city': 'TEXT',
      'location_province': 'TEXT',
      'location_postal_code': 'TEXT',
    };

    for (final entry in targetColumns.entries) {
      if (!existingColumns.contains(entry.key)) {
        await db.execute(
          'ALTER TABLE items ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }
  }

  @override
  Future<void> upsertUserProfile({
    required String id,
    required String email,
    String? fullName,
    String role = 'Admin',
  }) async {
    final db = await database;
    await db.insert('users', {
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'synced': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  @override
  Future<List<CategoryModel>> getCategories(String userId) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'LOWER(name) ASC',
    );
    return rows.map(CategoryModel.fromSqlite).toList();
  }

  @override
  Future<List<CategoryModel>> getUnsyncedCategories(String userId) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: 'user_id = ? AND synced = 0',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );
    return rows.map(CategoryModel.fromSqlite).toList();
  }

  @override
  Future<CategoryModel?> getCategoryById(String id) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromSqlite(rows.first);
  }

  @override
  Future<CategoryModel?> getCategoryByName(String userId, String name) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: 'user_id = ? AND LOWER(name) = LOWER(?) AND is_deleted = 0',
      whereArgs: [userId, name.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromSqlite(rows.first);
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    final db = await database;
    await db.insert(
      'categories',
      category.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> markCategorySynced(String id, {DateTime? updatedAt}) async {
    final db = await database;
    await db.update(
      'categories',
      {
        'synced': 1,
        if (updatedAt != null) 'updated_at': updatedAt.toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> replaceCategoryId({
    required String userId,
    required String oldId,
    required CategoryModel remoteCategory,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert(
        'categories',
        remoteCategory.copyWith(synced: true).toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.update(
        'items',
        {
          'category_id': remoteCategory.id,
          'category_name': remoteCategory.name,
        },
        where: 'user_id = ? AND category_id = ?',
        whereArgs: [userId, oldId],
      );
      if (oldId != remoteCategory.id) {
        await txn.delete(
          'categories',
          where: 'id = ? AND user_id = ?',
          whereArgs: [oldId, userId],
        );
      }
    });
  }

  @override
  Future<List<ItemModel>> getItems(
    String userId, {
    bool activeOnly = true,
  }) async {
    final db = await database;
    final whereClause = activeOnly
        ? 'i.user_id = ? AND i.is_active = 1 AND i.is_deleted = 0'
        : 'i.user_id = ? AND i.is_deleted = 0';
    final rows = await db.rawQuery(
      '''
      SELECT i.*, c.name AS joined_category_name
      FROM items i
      LEFT JOIN categories c ON i.category_id = c.id
      WHERE $whereClause
      ORDER BY i.updated_at DESC
      ''',
      [userId],
    );
    return rows.map(ItemModel.fromSqlite).toList();
  }

  @override
  Future<List<ItemModel>> getUnsyncedItems(String userId) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT i.*, c.name AS joined_category_name
      FROM items i
      LEFT JOIN categories c ON i.category_id = c.id
      WHERE i.user_id = ? AND i.synced = 0
      ORDER BY i.updated_at ASC
      ''',
      [userId],
    );
    return rows.map(ItemModel.fromSqlite).toList();
  }

  @override
  Future<ItemModel?> getItemById(String id) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT i.*, c.name AS joined_category_name
      FROM items i
      LEFT JOIN categories c ON i.category_id = c.id
      WHERE i.id = ?
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return ItemModel.fromSqlite(rows.first);
  }

  @override
  Future<ItemModel?> getItemBySku(String userId, String sku) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT i.*, c.name AS joined_category_name
      FROM items i
      LEFT JOIN categories c ON i.category_id = c.id
      WHERE i.user_id = ? AND LOWER(i.sku) = LOWER(?) AND i.is_active = 1 AND i.is_deleted = 0
      LIMIT 1
      ''',
      [userId, sku.trim()],
    );
    if (rows.isEmpty) return null;
    return ItemModel.fromSqlite(rows.first);
  }

  @override
  Future<void> upsertItem(ItemModel item) async {
    final db = await database;
    await db.insert(
      'items',
      item.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
    final db = await database;
    final values = <String, Object?>{'synced': 1, 'sync_error': null};
    if (clearImageUrl) {
      values['image_url'] = null;
    } else if (imageUrl != null) {
      values['image_url'] = imageUrl;
    }
    if (clearLocalImagePath) {
      values['local_image_path'] = null;
    }
    if (clearPendingImageDelete) {
      values['pending_image_delete'] = 0;
    }
    if (updatedAt != null) {
      values['updated_at'] = updatedAt.toUtc().toIso8601String();
    }

    await db.update('items', values, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> markItemSyncError(String id, String error) async {
    final db = await database;
    await db.update(
      'items',
      {'sync_error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteItemHard(String id) async {
    final db = await database;
    await db.delete('items', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<StockTransactionModel>> getTransactions(String userId) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT t.*, i.name AS item_name, i.sku AS item_sku, i.unit AS item_unit,
             i.image_url AS item_image_url, i.local_image_path AS item_local_image_path
      FROM stock_transactions t
      LEFT JOIN items i ON t.item_id = i.id
      WHERE t.user_id = ?
      ORDER BY t.tanggal DESC, t.created_at DESC
      ''',
      [userId],
    );
    return rows.map(StockTransactionModel.fromSqlite).toList();
  }

  @override
  Future<List<StockTransactionModel>> getTransactionsInRange(
    String userId,
    DateTime startUtc,
    DateTime endUtc,
  ) async {
    final db = await database;
    final startIso = startUtc.toUtc().toIso8601String();
    final endIso = endUtc.toUtc().toIso8601String();
    final rows = await db.rawQuery(
      '''
      SELECT t.*, i.name AS item_name, i.sku AS item_sku, i.unit AS item_unit,
             i.image_url AS item_image_url, i.local_image_path AS item_local_image_path
      FROM stock_transactions t
      LEFT JOIN items i ON t.item_id = i.id
      WHERE t.user_id = ? AND t.tanggal >= ? AND t.tanggal <= ?
      ORDER BY t.tanggal DESC, t.created_at DESC
      ''',
      [userId, startIso, endIso],
    );
    return rows.map(StockTransactionModel.fromSqlite).toList();
  }

  @override
  Future<List<StockTransactionModel>> getUnsyncedTransactions(
    String userId,
  ) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT t.*, i.name AS item_name, i.sku AS item_sku, i.unit AS item_unit,
             i.image_url AS item_image_url, i.local_image_path AS item_local_image_path
      FROM stock_transactions t
      LEFT JOIN items i ON t.item_id = i.id
      WHERE t.user_id = ? AND t.synced = 0
      ORDER BY t.created_at ASC, t.tanggal ASC
      ''',
      [userId],
    );
    return rows.map(StockTransactionModel.fromSqlite).toList();
  }

  @override
  Future<StockTransactionModel?> getTransactionById(String id) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT t.*, i.name AS item_name, i.sku AS item_sku, i.unit AS item_unit,
             i.image_url AS item_image_url, i.local_image_path AS item_local_image_path
      FROM stock_transactions t
      LEFT JOIN items i ON t.item_id = i.id
      WHERE t.id = ?
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return StockTransactionModel.fromSqlite(rows.first);
  }

  @override
  Future<bool> hasTransactionsForItem(String itemId) async {
    final db = await database;
    final rows = await db.query(
      'stock_transactions',
      columns: ['id'],
      where: 'item_id = ?',
      whereArgs: [itemId],
      limit: 1,
    );
    return rows.isNotEmpty;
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

    final db = await database;
    return db.transaction((txn) async {
      final itemRows = await txn.rawQuery(
        '''
        SELECT i.*, c.name AS joined_category_name
        FROM items i
        LEFT JOIN categories c ON i.category_id = c.id
        WHERE i.id = ? AND i.user_id = ? AND i.is_active = 1 AND i.is_deleted = 0
        LIMIT 1
        ''',
        [transaction.itemId, transaction.userId],
      );

      if (itemRows.isEmpty) {
        throw StateError('Barang tidak ditemukan atau sudah dinonaktifkan.');
      }

      final currentItem = ItemModel.fromSqlite(itemRows.first);
      final isStockIn = transaction.tipe == StockTransactionType.inType;
      final newStock = isStockIn
          ? currentItem.stock + transaction.jumlah
          : currentItem.stock - transaction.jumlah;

      if (validateNonNegative && newStock < 0) {
        throw StateError(
          'Stok tidak mencukupi. Stok tersedia: ${currentItem.stock}, diminta keluar: ${transaction.jumlah}.',
        );
      }

      final now = DateTime.now().toUtc();
      final savedTx = transaction.copyWith(
        synced: false,
        createdAt: transaction.createdAt ?? now,
        updatedAt: now,
        itemName: transaction.itemName ?? currentItem.name,
        itemSku: transaction.itemSku ?? currentItem.sku,
        itemUnit: transaction.itemUnit ?? currentItem.unit,
        itemImageUrl: transaction.itemImageUrl ?? currentItem.imageUrl,
        itemLocalImagePath:
            transaction.itemLocalImagePath ?? currentItem.localImagePath,
      );

      await txn.insert(
        'stock_transactions',
        savedTx.toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final updatedItem = currentItem.copyWith(
        stock: newStock,
        hasTransactions: true,
        updatedAt: now,
      );

      await txn.update(
        'items',
        {
          'stock': newStock,
          'has_transactions': 1,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [currentItem.id, currentItem.userId],
      );

      return LocalStockTransactionResult(
        transaction: savedTx,
        updatedItem: updatedItem,
      );
    });
  }

  @override
  Future<void> upsertTransaction(StockTransactionModel transaction) async {
    final db = await database;
    await db.insert(
      'stock_transactions',
      transaction.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> markTransactionSynced(
    String id, {
    String? userName,
    DateTime? createdAt,
  }) async {
    final db = await database;
    await db.update(
      'stock_transactions',
      {
        'synced': 1,
        'sync_error': null,
        'user_name': ?userName,
        'created_at': ?createdAt?.toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> markTransactionSyncError(String id, String error) async {
    final db = await database;
    await db.update(
      'stock_transactions',
      {'sync_error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<SyncPendingCounts> getPendingCounts(String userId) async {
    final db = await database;
    final catCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM categories WHERE user_id = ? AND synced = 0',
            [userId],
          ),
        ) ??
        0;
    final itemCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM items WHERE user_id = ? AND synced = 0',
            [userId],
          ),
        ) ??
        0;
    final txCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM stock_transactions WHERE user_id = ? AND synced = 0',
            [userId],
          ),
        ) ??
        0;
    final photoCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM items WHERE user_id = ? AND local_image_path IS NOT NULL AND TRIM(local_image_path) != ''",
            [userId],
          ),
        ) ??
        0;
    final conflictCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM sync_conflicts WHERE user_id = ? AND resolved = 0',
            [userId],
          ),
        ) ??
        0;

    return SyncPendingCounts(
      categories: catCount,
      items: itemCount,
      transactions: txCount,
      photos: photoCount,
      unresolvedConflicts: conflictCount,
    );
  }

  @override
  Future<void> addConflict(SyncConflictModel conflict) async {
    final db = await database;
    await db.insert(
      'sync_conflicts',
      conflict.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<SyncConflictModel>> getConflicts(
    String userId, {
    bool unresolvedOnly = false,
  }) async {
    final db = await database;
    final rows = await db.query(
      'sync_conflicts',
      where: unresolvedOnly ? 'user_id = ? AND resolved = 0' : 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(SyncConflictModel.fromSqlite).toList();
  }

  @override
  Future<void> resolveConflict(String conflictId) async {
    final db = await database;
    await db.update(
      'sync_conflicts',
      {'resolved': 1},
      where: 'id = ?',
      whereArgs: [conflictId],
    );
  }

  @override
  Future<void> clearResolvedConflicts(String userId) async {
    final db = await database;
    await db.delete(
      'sync_conflicts',
      where: 'user_id = ? AND resolved = 1',
      whereArgs: [userId],
    );
  }
}

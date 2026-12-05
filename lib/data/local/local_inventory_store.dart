import '../models/category_model.dart';
import '../models/item_model.dart';
import '../models/stock_transaction_model.dart';
import '../models/sync_models.dart';

/// Hasil pencatatan transaksi stok lokal yang atomik.
class LocalStockTransactionResult {
  const LocalStockTransactionResult({
    required this.transaction,
    required this.updatedItem,
  });

  final StockTransactionModel transaction;
  final ItemModel updatedItem;
}

/// Kontrak penyimpanan lokal offline-first untuk InventoryPro.
///
/// Diimplementasikan oleh [DatabaseHelper] (SQLite via `sqflite` pada Android/iOS/Desktop/Test)
/// dan [WebLocalInventoryStore] (fallback kompatibel browser pada Flutter Web).
abstract class LocalInventoryStore {
  Future<void> initialize();

  Future<void> upsertUserProfile({
    required String id,
    required String email,
    String? fullName,
    String role = 'Admin',
  });

  Future<Map<String, dynamic>?> getUserProfile(String userId);

  Future<List<CategoryModel>> getCategories(String userId);

  Future<List<CategoryModel>> getUnsyncedCategories(String userId);

  Future<CategoryModel?> getCategoryById(String id);

  Future<CategoryModel?> getCategoryByName(String userId, String name);

  Future<void> upsertCategory(CategoryModel category);

  Future<void> markCategorySynced(String id, {DateTime? updatedAt});

  Future<void> replaceCategoryId({
    required String userId,
    required String oldId,
    required CategoryModel remoteCategory,
  });

  Future<List<ItemModel>> getItems(String userId, {bool activeOnly = true});

  Future<List<ItemModel>> getUnsyncedItems(String userId);

  Future<ItemModel?> getItemById(String id);

  Future<ItemModel?> getItemBySku(String userId, String sku);

  Future<void> upsertItem(ItemModel item);

  Future<void> markItemSynced(
    String id, {
    String? imageUrl,
    bool clearImageUrl = false,
    bool clearLocalImagePath = false,
    bool clearPendingImageDelete = false,
    DateTime? updatedAt,
  });

  Future<void> markItemSyncError(String id, String error);

  Future<void> deleteItemHard(String id);

  Future<List<StockTransactionModel>> getTransactions(String userId);

  Future<List<StockTransactionModel>> getTransactionsInRange(
    String userId,
    DateTime startUtc,
    DateTime endUtc,
  );

  Future<List<StockTransactionModel>> getUnsyncedTransactions(String userId);

  Future<StockTransactionModel?> getTransactionById(String id);

  Future<bool> hasTransactionsForItem(String itemId);

  Future<LocalStockTransactionResult> recordStockTransactionLocal({
    required StockTransactionModel transaction,
    bool validateNonNegative = true,
  });

  Future<void> upsertTransaction(StockTransactionModel transaction);

  Future<void> markTransactionSynced(
    String id, {
    String? userName,
    DateTime? createdAt,
  });

  Future<void> markTransactionSyncError(String id, String error);

  Future<SyncPendingCounts> getPendingCounts(String userId);

  Future<void> addConflict(SyncConflictModel conflict);

  Future<List<SyncConflictModel>> getConflicts(
    String userId, {
    bool unresolvedOnly = false,
  });

  Future<void> resolveConflict(String conflictId);

  Future<void> clearResolvedConflicts(String userId);
}

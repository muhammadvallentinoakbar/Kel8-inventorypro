import '../local/local_inventory_store.dart';
import '../local/local_store_factory.dart';
import '../models/item_model.dart';
import '../models/report_model.dart';
import '../models/stock_transaction_model.dart';
import '../remote/supabase_service.dart';

/// Repository untuk mengambil data laporan dari SQLite lokal secara offline-first
/// sesuai pengguna yang login dan periode tanggal.
class ReportRepository {
  ReportRepository({
    SupabaseService? supabaseService,
    LocalInventoryStore? localStore,
  }) : _supabaseService = supabaseService ?? SupabaseService.to,
       _localStore = localStore ?? createDefaultLocalInventoryStore();

  final SupabaseService _supabaseService;
  final LocalInventoryStore _localStore;

  String get _requireUserId {
    final userId = _supabaseService.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw StateError('Pengguna belum login. Silakan login terlebih dahulu.');
    }
    return userId;
  }

  /// Mengambil daftar barang aktif milik pengguna dari SQLite lokal.
  Future<List<ItemModel>> fetchActiveItems() async {
    final userId = _requireUserId;
    final items = await _localStore.getItems(userId, activeOnly: true);
    items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return items;
  }

  /// Mengambil transaksi stok milik pengguna pada rentang tanggal [dateRange] dari SQLite lokal.
  Future<List<StockTransactionModel>> fetchTransactionsInRange(
    ReportDateRange dateRange,
  ) async {
    final userId = _requireUserId;
    return _localStore.getTransactionsInRange(
      userId,
      dateRange.start.toUtc(),
      dateRange.end.toUtc(),
    );
  }

  /// Mengambil data barang aktif dan transaksi pada periode terpilih secara paralel.
  Future<ReportFetchResult> fetchReportData({
    required ReportDateRange dateRange,
    bool includeItems = true,
    List<ItemModel>? cachedItems,
  }) async {
    final itemsFuture = includeItems || cachedItems == null
        ? fetchActiveItems()
        : Future.value(cachedItems);
    final transactionsFuture = fetchTransactionsInRange(dateRange);

    final results = await Future.wait<dynamic>([
      itemsFuture,
      transactionsFuture,
    ]);

    return ReportFetchResult(
      items: results[0] as List<ItemModel>,
      transactions: results[1] as List<StockTransactionModel>,
    );
  }
}

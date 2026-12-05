import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_model.dart';
import '../models/report_model.dart';
import '../models/stock_transaction_model.dart';
import '../remote/supabase_service.dart';

/// Repository untuk mengambil data laporan dari tabel `items` dan
/// `stock_transactions` di Supabase sesuai pengguna yang login dan periode tanggal.
class ReportRepository {
  ReportRepository({SupabaseService? supabaseService})
    : _supabaseService = supabaseService ?? SupabaseService.to;

  final SupabaseService _supabaseService;

  static const String _itemsTable = 'items';
  static const String _transactionsTable = 'stock_transactions';

  SupabaseClient get _client => _supabaseService.client;

  String get _requireUserId {
    final userId = _supabaseService.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw StateError('Pengguna belum login. Silakan login terlebih dahulu.');
    }
    return userId;
  }

  /// Mengambil daftar barang aktif milik pengguna yang sedang login.
  Future<List<ItemModel>> fetchActiveItems() async {
    final userId = _requireUserId;
    final response = await _client
        .from(_itemsTable)
        .select('*, categories(name)')
        .eq('user_id', userId)
        .eq('is_active', true)
        .order('name', ascending: true);

    return (response as List<dynamic>)
        .map((row) => ItemModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// Mengambil transaksi stok milik pengguna pada rentang tanggal [dateRange].
  ///
  /// Batas tanggal dikonversi ke UTC ISO-8601 agar konsisten dengan kolom
  /// `timestamptz` pada Supabase.
  Future<List<StockTransactionModel>> fetchTransactionsInRange(
    ReportDateRange dateRange,
  ) async {
    final userId = _requireUserId;
    final startUtc = dateRange.start.toUtc().toIso8601String();
    final endUtc = dateRange.end.toUtc().toIso8601String();

    final response = await _client
        .from(_transactionsTable)
        .select('*, items(name, sku, unit, image_url)')
        .eq('user_id', userId)
        .gte('tanggal', startUtc)
        .lte('tanggal', endUtc)
        .order('tanggal', ascending: false)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map(
          (row) => StockTransactionModel.fromJson(row as Map<String, dynamic>),
        )
        .toList();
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

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/stock_transaction_model.dart';
import '../remote/supabase_service.dart';

/// Repository untuk membaca riwayat transaksi stok dan menjalankan RPC atomik
/// `record_stock_transaction` pada Supabase.
class StockTransactionRepository {
  StockTransactionRepository({SupabaseService? supabaseService})
    : _supabaseService = supabaseService ?? SupabaseService.to;

  final SupabaseService _supabaseService;

  static const String _transactionsTable = 'stock_transactions';
  static const String _recordRpcName = 'record_stock_transaction';

  SupabaseClient get _client => _supabaseService.client;

  String get _requireUserId {
    final userId = _supabaseService.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw StateError('Pengguna belum login. Silakan login terlebih dahulu.');
    }
    return userId;
  }

  /// Mengambil seluruh riwayat transaksi milik pengguna dari yang terbaru.
  Future<List<StockTransactionModel>> fetchTransactions() async {
    final userId = _requireUserId;
    final response = await _client
        .from(_transactionsTable)
        .select('*, items(name, sku, unit, image_url)')
        .eq('user_id', userId)
        .order('tanggal', ascending: false)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map(
          (row) => StockTransactionModel.fromJson(row as Map<String, dynamic>),
        )
        .toList();
  }

  /// Mencatat transaksi stok masuk (`IN`) secara atomik melalui RPC database.
  Future<StockTransactionModel> recordStockIn({
    required String itemId,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
  }) {
    return _recordTransaction(
      itemId: itemId,
      tipe: StockTransactionType.inType,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: catatan,
    );
  }

  /// Mencatat transaksi stok keluar (`OUT`) secara atomik melalui RPC database.
  Future<StockTransactionModel> recordStockOut({
    required String itemId,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
  }) {
    return _recordTransaction(
      itemId: itemId,
      tipe: StockTransactionType.outType,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: catatan,
    );
  }

  Future<StockTransactionModel> _recordTransaction({
    required String itemId,
    required StockTransactionType tipe,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
  }) async {
    _requireUserId;

    if (jumlah <= 0) {
      throw ArgumentError.value(
        jumlah,
        'jumlah',
        'Jumlah transaksi harus lebih dari 0.',
      );
    }

    final trimmedNote = catatan?.trim();
    final response = await _client.rpc(
      _recordRpcName,
      params: {
        'p_item_id': itemId,
        'p_tipe': tipe.code,
        'p_jumlah': jumlah,
        'p_tanggal': tanggal.toUtc().toIso8601String(),
        'p_catatan': (trimmedNote == null || trimmedNote.isEmpty)
            ? null
            : trimmedNote,
      },
    );

    if (response is Map<String, dynamic>) {
      return StockTransactionModel.fromJson(response);
    }
    if (response is List && response.isNotEmpty) {
      return StockTransactionModel.fromJson(
        response.first as Map<String, dynamic>,
      );
    }

    throw StateError('Respons RPC transaksi stok tidak dikenali.');
  }
}

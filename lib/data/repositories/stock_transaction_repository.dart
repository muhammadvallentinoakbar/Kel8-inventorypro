import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../local/local_inventory_store.dart';
import '../local/local_store_factory.dart';
import '../models/stock_transaction_model.dart';
import '../remote/supabase_service.dart';

/// Repository offline-first untuk transaksi stok (`stock_transactions`).
///
/// Transaksi stok dicatat terlebih dahulu ke SQLite secara atomik (`synced = 0`)
/// dengan ID UUID stabil untuk menjamin idempotensi saat sinkronisasi ke Supabase.
class StockTransactionRepository {
  StockTransactionRepository({
    SupabaseService? supabaseService,
    LocalInventoryStore? localStore,
  }) : _supabaseService = supabaseService ?? SupabaseService.to,
       _localStore = localStore ?? createDefaultLocalInventoryStore();

  final SupabaseService _supabaseService;
  final LocalInventoryStore _localStore;

  static const String _transactionsTable = 'stock_transactions';
  static const String _recordRpcName = 'record_stock_transaction';
  static const Uuid _uuid = Uuid();

  LocalInventoryStore get localStore => _localStore;

  SupabaseClient get _client => _supabaseService.client;

  String get _requireUserId {
    final userId = _supabaseService.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw StateError('Pengguna belum login. Silakan login terlebih dahulu.');
    }
    return userId;
  }

  String _resolveUserIdentity(String userId) {
    final user = _supabaseService.currentUser;
    final fullName = user?.userMetadata?['full_name']?.toString().trim();
    if (fullName != null && fullName.isNotEmpty) return fullName;
    final email = user?.email?.trim();
    if (email != null && email.isNotEmpty) return email;
    return userId;
  }

  /// Mengambil seluruh riwayat transaksi milik pengguna dari SQLite lokal.
  Future<List<StockTransactionModel>> fetchTransactions({
    String? userId,
  }) async {
    final resolvedUserId = userId ?? _requireUserId;
    return _localStore.getTransactions(resolvedUserId);
  }

  /// Mencatat transaksi stok masuk (`IN`) secara atomik di SQLite lokal (`synced = 0`).
  Future<StockTransactionModel> recordStockIn({
    required String itemId,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
    String? userId,
    String? userName,
  }) {
    return _recordLocalTransaction(
      itemId: itemId,
      tipe: StockTransactionType.inType,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: catatan,
      userId: userId,
      userName: userName,
    );
  }

  /// Mencatat transaksi stok keluar (`OUT`) secara atomik di SQLite lokal (`synced = 0`).
  Future<StockTransactionModel> recordStockOut({
    required String itemId,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
    String? userId,
    String? userName,
  }) {
    return _recordLocalTransaction(
      itemId: itemId,
      tipe: StockTransactionType.outType,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: catatan,
      userId: userId,
      userName: userName,
    );
  }

  Future<StockTransactionModel> _recordLocalTransaction({
    required String itemId,
    required StockTransactionType tipe,
    required int jumlah,
    required DateTime tanggal,
    String? catatan,
    String? userId,
    String? userName,
  }) async {
    final resolvedUserId = userId ?? _requireUserId;
    if (jumlah <= 0) {
      throw ArgumentError.value(
        jumlah,
        'jumlah',
        'Jumlah transaksi harus lebih dari 0.',
      );
    }

    final now = DateTime.now().toUtc();
    final trimmedNote = catatan?.trim();
    final tx = StockTransactionModel(
      id: _uuid.v4(),
      itemId: itemId,
      userId: resolvedUserId,
      tipe: tipe,
      jumlah: jumlah,
      tanggal: tanggal,
      catatan: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      userName: userName ?? _resolveUserIdentity(resolvedUserId),
      synced: false,
      createdAt: now,
      updatedAt: now,
    );

    final result = await _localStore.recordStockTransactionLocal(
      transaction: tx,
      validateNonNegative: true,
    );
    return result.transaction;
  }

  // ===========================================================================
  // Operasi Remote Supabase (digunakan oleh SyncRepository)
  // ===========================================================================

  /// Mengambil seluruh riwayat transaksi dari Supabase untuk pengguna aktif.
  Future<List<StockTransactionModel>> fetchRemoteTransactions() async {
    final userId = _requireUserId;
    final response = await _client
        .from(_transactionsTable)
        .select('*, items(name, sku, unit, image_url)')
        .eq('user_id', userId)
        .order('tanggal', ascending: false)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map(
          (row) => StockTransactionModel.fromJson(
            row as Map<String, dynamic>,
          ).copyWith(synced: true),
        )
        .toList();
  }

  /// Memeriksa apakah transaksi dengan [transactionId] sudah tercatat di Supabase.
  Future<StockTransactionModel?> fetchRemoteTransactionById(
    String transactionId,
  ) async {
    final userId = _requireUserId;
    final response = await _client
        .from(_transactionsTable)
        .select('*, items(name, sku, unit, image_url)')
        .eq('id', transactionId)
        .eq('user_id', userId)
        .maybeSingle();
    if (response == null) return null;
    return StockTransactionModel.fromJson(response).copyWith(synced: true);
  }

  /// Mengirim transaksi lokal ke RPC atomik `record_stock_transaction` Supabase
  /// dengan mekanisme idempotensi `p_id`.
  Future<StockTransactionModel> pushTransactionRemote(
    StockTransactionModel tx,
  ) async {
    _requireUserId;

    // 1. Cek idempotensi terlebih dahulu agar tidak pernah memproses dua kali.
    final existing = await fetchRemoteTransactionById(tx.id);
    if (existing != null) {
      return existing;
    }

    final trimmedNote = tx.catatan?.trim();
    final baseParams = <String, dynamic>{
      'p_item_id': tx.itemId,
      'p_tipe': tx.tipe.code,
      'p_jumlah': tx.jumlah,
      'p_tanggal': tx.tanggal.toUtc().toIso8601String(),
      'p_catatan': (trimmedNote == null || trimmedNote.isEmpty)
          ? null
          : trimmedNote,
    };

    try {
      final response = await _client.rpc(
        _recordRpcName,
        params: {...baseParams, 'p_id': tx.id},
      );
      return _parseRpcResponse(response);
    } on PostgrestException catch (e) {
      // Fallback aman bila schema RPC 6-parameter belum diterapkan di Supabase.
      if (e.code == 'PGRST202') {
        final response = await _client.rpc(_recordRpcName, params: baseParams);
        return _parseRpcResponse(response);
      }
      rethrow;
    }
  }

  StockTransactionModel _parseRpcResponse(dynamic response) {
    if (response is Map<String, dynamic>) {
      return StockTransactionModel.fromJson(response).copyWith(synced: true);
    }
    if (response is List && response.isNotEmpty) {
      return StockTransactionModel.fromJson(
        response.first as Map<String, dynamic>,
      ).copyWith(synced: true);
    }
    throw StateError('Respons RPC transaksi stok tidak dikenali.');
  }
}

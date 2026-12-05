/// Jenis transaksi stok barang.
enum StockTransactionType {
  inType('IN', 'Stok Masuk'),
  outType('OUT', 'Stok Keluar');

  const StockTransactionType(this.code, this.label);

  final String code;
  final String label;

  static StockTransactionType fromCode(String? value) {
    return value?.toUpperCase() == 'OUT'
        ? StockTransactionType.outType
        : StockTransactionType.inType;
  }
}

/// Model transaksi stok barang (`stock_transactions`) di SQLite & Supabase.
class StockTransactionModel {
  final String id;
  final String itemId;
  final String userId;
  final StockTransactionType tipe;
  final int jumlah;
  final DateTime tanggal;
  final String? catatan;
  final String? userName;
  final bool synced;
  final String? syncError;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? itemName;
  final String? itemSku;
  final String? itemUnit;
  final String? itemImageUrl;
  final String? itemLocalImagePath;

  const StockTransactionModel({
    required this.id,
    required this.itemId,
    required this.userId,
    required this.tipe,
    required this.jumlah,
    required this.tanggal,
    this.catatan,
    this.userName,
    this.synced = true,
    this.syncError,
    this.createdAt,
    this.updatedAt,
    this.itemName,
    this.itemSku,
    this.itemUnit,
    this.itemImageUrl,
    this.itemLocalImagePath,
  });

  bool get isStockIn => tipe == StockTransactionType.inType;

  factory StockTransactionModel.fromJson(Map<String, dynamic> json) {
    final itemObj = json['items'];
    String? resolvedItemName;
    String? resolvedItemSku;
    String? resolvedItemUnit;
    String? resolvedItemImage;

    if (itemObj is Map<String, dynamic>) {
      resolvedItemName = itemObj['name']?.toString();
      resolvedItemSku = itemObj['sku']?.toString();
      resolvedItemUnit = itemObj['unit']?.toString();
      resolvedItemImage = (itemObj['image_url'] ?? itemObj['foto_url'])
          ?.toString();
    }

    return StockTransactionModel(
      id: json['id']?.toString() ?? '',
      itemId: json['item_id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      tipe: StockTransactionType.fromCode(json['tipe']?.toString()),
      jumlah: _parseInt(json['jumlah']),
      tanggal:
          DateTime.tryParse(json['tanggal']?.toString() ?? '') ??
          DateTime.now(),
      catatan: json['catatan']?.toString(),
      userName: json['user_name']?.toString(),
      synced: _parseBool(json['synced'], fallback: true),
      syncError: json['sync_error']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      itemName: resolvedItemName ?? json['item_name']?.toString(),
      itemSku: resolvedItemSku ?? json['item_sku']?.toString(),
      itemUnit: resolvedItemUnit ?? json['item_unit']?.toString(),
      itemImageUrl: resolvedItemImage ?? json['item_image_url']?.toString(),
      itemLocalImagePath: json['item_local_image_path']?.toString(),
    );
  }

  factory StockTransactionModel.fromSqlite(Map<String, dynamic> map) {
    return StockTransactionModel(
      id: map['id']?.toString() ?? '',
      itemId: map['item_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      tipe: StockTransactionType.fromCode(map['tipe']?.toString()),
      jumlah: _parseInt(map['jumlah']),
      tanggal:
          DateTime.tryParse(map['tanggal']?.toString() ?? '') ??
          DateTime.now(),
      catatan: map['catatan']?.toString(),
      userName: map['user_name']?.toString(),
      synced: _parseBool(map['synced'], fallback: false),
      syncError: map['sync_error']?.toString(),
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? ''),
      itemName: map['item_name']?.toString(),
      itemSku: map['item_sku']?.toString(),
      itemUnit: map['item_unit']?.toString(),
      itemImageUrl: map['item_image_url']?.toString(),
      itemLocalImagePath: map['item_local_image_path']?.toString(),
    );
  }

  Map<String, dynamic> toSqlite() {
    final now = DateTime.now().toUtc();
    return {
      'id': id,
      'item_id': itemId,
      'user_id': userId,
      'tipe': tipe.code,
      'jumlah': jumlah,
      'tanggal': tanggal.toUtc().toIso8601String(),
      'catatan': (catatan == null || catatan!.trim().isEmpty)
          ? null
          : catatan!.trim(),
      'user_name': userName,
      'synced': synced ? 1 : 0,
      'sync_error': syncError,
      'created_at': (createdAt ?? now).toUtc().toIso8601String(),
      'updated_at': (updatedAt ?? createdAt ?? now).toUtc().toIso8601String(),
    };
  }

  StockTransactionModel copyWith({
    String? id,
    String? itemId,
    String? userId,
    StockTransactionType? tipe,
    int? jumlah,
    DateTime? tanggal,
    String? catatan,
    String? userName,
    bool? synced,
    String? syncError,
    bool clearSyncError = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? itemName,
    String? itemSku,
    String? itemUnit,
    String? itemImageUrl,
    String? itemLocalImagePath,
  }) {
    return StockTransactionModel(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      userId: userId ?? this.userId,
      tipe: tipe ?? this.tipe,
      jumlah: jumlah ?? this.jumlah,
      tanggal: tanggal ?? this.tanggal,
      catatan: catatan ?? this.catatan,
      userName: userName ?? this.userName,
      synced: synced ?? this.synced,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      itemName: itemName ?? this.itemName,
      itemSku: itemSku ?? this.itemSku,
      itemUnit: itemUnit ?? this.itemUnit,
      itemImageUrl: itemImageUrl ?? this.itemImageUrl,
      itemLocalImagePath: itemLocalImagePath ?? this.itemLocalImagePath,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _parseBool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }
}

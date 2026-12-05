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

/// Model transaksi stok barang (`public.stock_transactions`) beserta info barang terkait.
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
  final DateTime? createdAt;
  final String? itemName;
  final String? itemSku;
  final String? itemUnit;
  final String? itemImageUrl;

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
    this.createdAt,
    this.itemName,
    this.itemSku,
    this.itemUnit,
    this.itemImageUrl,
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
      synced: json['synced'] as bool? ?? true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      itemName: resolvedItemName ?? json['item_name']?.toString(),
      itemSku: resolvedItemSku ?? json['item_sku']?.toString(),
      itemUnit: resolvedItemUnit ?? json['item_unit']?.toString(),
      itemImageUrl: resolvedItemImage,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

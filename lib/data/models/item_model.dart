/// Model barang yang tersimpan di tabel `items` Supabase.
class ItemModel {
  final String id;
  final String userId;
  final String? categoryId;
  final String? categoryName;
  final String name;
  final String sku;
  final String unit;
  final int stock;
  final int minStock;
  final String? rackLocation;
  final String? imageUrl;
  final bool isActive;
  final bool hasTransactions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ItemModel({
    required this.id,
    required this.userId,
    this.categoryId,
    this.categoryName,
    required this.name,
    required this.sku,
    required this.unit,
    required this.stock,
    required this.minStock,
    this.rackLocation,
    this.imageUrl,
    this.isActive = true,
    this.hasTransactions = false,
    this.createdAt,
    this.updatedAt,
  });

  /// Mengembalikan `true` jika stok barang menipis (`stock <= minStock`).
  bool get isLowStock => stock <= minStock;

  factory ItemModel.fromJson(Map<String, dynamic> json) {
    final categoryObj = json['categories'];
    String? resolvedCategoryName;
    if (categoryObj is Map<String, dynamic>) {
      resolvedCategoryName = categoryObj['name']?.toString();
    } else if (json['category_name'] != null) {
      resolvedCategoryName = json['category_name']?.toString();
    }

    return ItemModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      categoryId: json['category_id']?.toString(),
      categoryName: resolvedCategoryName,
      name: json['name']?.toString() ?? '',
      sku: json['sku']?.toString() ?? '',
      unit: json['unit']?.toString() ?? '',
      stock: _parseInt(json['stock']),
      minStock: _parseInt(json['min_stock']),
      rackLocation: json['rack_location']?.toString(),
      imageUrl: (json['image_url'] ?? json['foto_url'])?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      hasTransactions: json['has_transactions'] as bool? ?? false,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toPayload() {
    final trimmedRack = rackLocation?.trim();
    return {
      'user_id': userId,
      'category_id': categoryId,
      'name': name.trim(),
      'sku': sku.trim(),
      'unit': unit.trim(),
      'stock': stock,
      'min_stock': minStock,
      'rack_location': (trimmedRack == null || trimmedRack.isEmpty)
          ? null
          : trimmedRack,
      'image_url': imageUrl,
      'is_active': isActive,
    };
  }

  ItemModel copyWith({
    String? id,
    String? userId,
    String? categoryId,
    String? categoryName,
    String? name,
    String? sku,
    String? unit,
    int? stock,
    int? minStock,
    String? rackLocation,
    String? imageUrl,
    bool? isActive,
    bool? hasTransactions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ItemModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      rackLocation: rackLocation ?? this.rackLocation,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
      hasTransactions: hasTransactions ?? this.hasTransactions,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

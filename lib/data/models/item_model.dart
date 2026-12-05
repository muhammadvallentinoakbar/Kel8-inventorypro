/// Model barang yang tersimpan di SQLite lokal dan tabel `items` Supabase.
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
  final String? localImagePath;
  final bool pendingImageDelete;
  final bool isActive;
  final bool hasTransactions;
  final bool isDeleted;
  final bool synced;
  final String? syncError;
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
    this.localImagePath,
    this.pendingImageDelete = false,
    this.isActive = true,
    this.hasTransactions = false,
    this.isDeleted = false,
    this.synced = true,
    this.syncError,
    this.createdAt,
    this.updatedAt,
  });

  /// Mengembalikan `true` jika stok barang menipis (`stock <= minStock`).
  bool get isLowStock => stock <= minStock;

  /// Mengembalikan `true` jika barang memiliki foto lokal yang belum diunggah.
  bool get hasPendingPhotoUpload =>
      localImagePath != null && localImagePath!.trim().isNotEmpty;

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
      localImagePath: (json['local_image_path'] ?? json['foto_path'])
          ?.toString(),
      pendingImageDelete: _parseBool(
        json['pending_image_delete'],
        fallback: false,
      ),
      isActive: _parseBool(json['is_active'], fallback: true),
      hasTransactions: _parseBool(json['has_transactions'], fallback: false),
      isDeleted: _parseBool(json['is_deleted'], fallback: false),
      synced: _parseBool(json['synced'], fallback: true),
      syncError: json['sync_error']?.toString(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  factory ItemModel.fromSqlite(Map<String, dynamic> map) {
    return ItemModel(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      categoryId: map['category_id']?.toString(),
      categoryName:
          map['joined_category_name']?.toString() ??
          map['category_name']?.toString(),
      name: map['name']?.toString() ?? '',
      sku: map['sku']?.toString() ?? '',
      unit: map['unit']?.toString() ?? '',
      stock: _parseInt(map['stock']),
      minStock: _parseInt(map['min_stock']),
      rackLocation: map['rack_location']?.toString(),
      imageUrl: map['image_url']?.toString(),
      localImagePath: map['local_image_path']?.toString(),
      pendingImageDelete: _parseBool(
        map['pending_image_delete'],
        fallback: false,
      ),
      isActive: _parseBool(map['is_active'], fallback: true),
      hasTransactions: _parseBool(map['has_transactions'], fallback: false),
      isDeleted: _parseBool(map['is_deleted'], fallback: false),
      synced: _parseBool(map['synced'], fallback: false),
      syncError: map['sync_error']?.toString(),
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  Map<String, dynamic> toPayload({
    bool includeId = false,
    bool includeStock = true,
  }) {
    final trimmedRack = rackLocation?.trim();
    return {
      if (includeId && id.trim().isNotEmpty) 'id': id.trim(),
      'user_id': userId,
      'category_id': categoryId,
      'name': name.trim(),
      'sku': sku.trim(),
      'unit': unit.trim(),
      if (includeStock) 'stock': stock,
      'min_stock': minStock,
      'rack_location': (trimmedRack == null || trimmedRack.isEmpty)
          ? null
          : trimmedRack,
      'image_url': imageUrl,
      'is_active': isActive,
    };
  }

  Map<String, dynamic> toSqlite() {
    final now = DateTime.now().toUtc();
    return {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'category_name': categoryName,
      'name': name.trim(),
      'sku': sku.trim(),
      'unit': unit.trim(),
      'stock': stock,
      'min_stock': minStock,
      'rack_location': (rackLocation == null || rackLocation!.trim().isEmpty)
          ? null
          : rackLocation!.trim(),
      'image_url': (imageUrl == null || imageUrl!.trim().isEmpty)
          ? null
          : imageUrl!.trim(),
      'local_image_path':
          (localImagePath == null || localImagePath!.trim().isEmpty)
          ? null
          : localImagePath!.trim(),
      'pending_image_delete': pendingImageDelete ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'has_transactions': hasTransactions ? 1 : 0,
      'is_deleted': isDeleted ? 1 : 0,
      'synced': synced ? 1 : 0,
      'sync_error': syncError,
      'created_at': (createdAt ?? now).toUtc().toIso8601String(),
      'updated_at': (updatedAt ?? now).toUtc().toIso8601String(),
    };
  }

  ItemModel copyWith({
    String? id,
    String? userId,
    String? categoryId,
    bool clearCategoryId = false,
    String? categoryName,
    bool clearCategoryName = false,
    String? name,
    String? sku,
    String? unit,
    int? stock,
    int? minStock,
    String? rackLocation,
    String? imageUrl,
    bool clearImageUrl = false,
    String? localImagePath,
    bool clearLocalImagePath = false,
    bool? pendingImageDelete,
    bool? isActive,
    bool? hasTransactions,
    bool? isDeleted,
    bool? synced,
    String? syncError,
    bool clearSyncError = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ItemModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      categoryName: clearCategoryName
          ? null
          : (categoryName ?? this.categoryName),
      name: name ?? this.name,
      sku: sku ?? this.sku,
      unit: unit ?? this.unit,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      rackLocation: rackLocation ?? this.rackLocation,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      localImagePath: clearLocalImagePath
          ? null
          : (localImagePath ?? this.localImagePath),
      pendingImageDelete: pendingImageDelete ?? this.pendingImageDelete,
      isActive: isActive ?? this.isActive,
      hasTransactions: hasTransactions ?? this.hasTransactions,
      isDeleted: isDeleted ?? this.isDeleted,
      synced: synced ?? this.synced,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

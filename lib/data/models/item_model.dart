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
  final double? latitude;
  final double? longitude;
  final String? locationAddress;
  final String? locationStreet;
  final String? locationVillage;
  final String? locationDistrict;
  final String? locationCity;
  final String? locationProvince;
  final String? locationPostalCode;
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
    this.latitude,
    this.longitude,
    this.locationAddress,
    this.locationStreet,
    this.locationVillage,
    this.locationDistrict,
    this.locationCity,
    this.locationProvince,
    this.locationPostalCode,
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

  /// Mengembalikan `true` jika barang memiliki koordinat GPS tersimpan.
  bool get hasCoordinates => latitude != null && longitude != null;

  /// Mengembalikan `true` jika barang memiliki informasi koordinat atau alamat GPS.
  bool get hasLocationDetails =>
      hasCoordinates ||
      (locationAddress != null && locationAddress!.trim().isNotEmpty);

  /// Ringkasan alamat lokasi tersimpan (jika tersedia).
  String? get resolvedLocationSummary {
    final explicit = _cleanString(locationAddress);
    if (explicit != null) return explicit;
    final parts = <String>[
      for (final part in [
        locationStreet,
        locationVillage,
        locationDistrict,
        locationCity,
        locationProvince,
        locationPostalCode,
      ])
        if (_cleanString(part) != null) _cleanString(part)!,
    ];
    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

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
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      locationAddress: _cleanString(json['location_address']?.toString()),
      locationStreet: _cleanString(json['location_street']?.toString()),
      locationVillage: _cleanString(json['location_village']?.toString()),
      locationDistrict: _cleanString(json['location_district']?.toString()),
      locationCity: _cleanString(json['location_city']?.toString()),
      locationProvince: _cleanString(json['location_province']?.toString()),
      locationPostalCode: _cleanString(json['location_postal_code']?.toString()),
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
      latitude: _parseDouble(map['latitude']),
      longitude: _parseDouble(map['longitude']),
      locationAddress: _cleanString(map['location_address']?.toString()),
      locationStreet: _cleanString(map['location_street']?.toString()),
      locationVillage: _cleanString(map['location_village']?.toString()),
      locationDistrict: _cleanString(map['location_district']?.toString()),
      locationCity: _cleanString(map['location_city']?.toString()),
      locationProvince: _cleanString(map['location_province']?.toString()),
      locationPostalCode: _cleanString(map['location_postal_code']?.toString()),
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
    bool includeLocationColumns = true,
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
      if (includeLocationColumns) ...{
        'latitude': latitude,
        'longitude': longitude,
        'location_address': _cleanString(locationAddress),
        'location_street': _cleanString(locationStreet),
        'location_village': _cleanString(locationVillage),
        'location_district': _cleanString(locationDistrict),
        'location_city': _cleanString(locationCity),
        'location_province': _cleanString(locationProvince),
        'location_postal_code': _cleanString(locationPostalCode),
      },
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
      'latitude': latitude,
      'longitude': longitude,
      'location_address': _cleanString(locationAddress),
      'location_street': _cleanString(locationStreet),
      'location_village': _cleanString(locationVillage),
      'location_district': _cleanString(locationDistrict),
      'location_city': _cleanString(locationCity),
      'location_province': _cleanString(locationProvince),
      'location_postal_code': _cleanString(locationPostalCode),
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
    double? latitude,
    double? longitude,
    String? locationAddress,
    String? locationStreet,
    String? locationVillage,
    String? locationDistrict,
    String? locationCity,
    String? locationProvince,
    String? locationPostalCode,
    bool clearLocation = false,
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
      latitude: clearLocation ? null : (latitude ?? this.latitude),
      longitude: clearLocation ? null : (longitude ?? this.longitude),
      locationAddress: clearLocation
          ? null
          : (locationAddress ?? this.locationAddress),
      locationStreet: clearLocation
          ? null
          : (locationStreet ?? this.locationStreet),
      locationVillage: clearLocation
          ? null
          : (locationVillage ?? this.locationVillage),
      locationDistrict: clearLocation
          ? null
          : (locationDistrict ?? this.locationDistrict),
      locationCity: clearLocation ? null : (locationCity ?? this.locationCity),
      locationProvince: clearLocation
          ? null
          : (locationProvince ?? this.locationProvince),
      locationPostalCode: clearLocation
          ? null
          : (locationPostalCode ?? this.locationPostalCode),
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

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static String? _cleanString(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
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

/// Model kategori barang yang tersimpan di SQLite lokal dan tabel `categories` Supabase.
class CategoryModel {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool synced;
  final bool isDeleted;

  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    this.createdAt,
    this.updatedAt,
    this.synced = true,
    this.isDeleted = false,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      synced: _parseBool(json['synced'], fallback: true),
      isDeleted: _parseBool(json['is_deleted'], fallback: false),
    );
  }

  factory CategoryModel.fromSqlite(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      description: map['description']?.toString(),
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
      synced: _parseBool(map['synced'], fallback: false),
      isDeleted: _parseBool(map['is_deleted'], fallback: false),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      if (id.trim().isNotEmpty) 'id': id.trim(),
      'user_id': userId,
      'name': name.trim(),
      if (description != null && description!.trim().isNotEmpty)
        'description': description!.trim(),
    };
  }

  Map<String, dynamic> toSqlite() {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return {
      'id': id,
      'user_id': userId,
      'name': name.trim(),
      'description': description?.trim(),
      'created_at': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
      'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'synced': synced ? 1 : 0,
      'is_deleted': isDeleted ? 1 : 0,
    }..['updated_at'] ??= nowIso;
  }

  CategoryModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? synced,
    bool? isDeleted,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      synced: synced ?? this.synced,
      isDeleted: isDeleted ?? this.isDeleted,
    );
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

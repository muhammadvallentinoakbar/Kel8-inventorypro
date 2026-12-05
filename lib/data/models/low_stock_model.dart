import 'item_model.dart';

/// Status notifikasi stok menipis yang disimpan secara persisten per barang.
class LowStockNotificationState {
  final String itemId;
  final bool isNotified;
  final bool isRead;
  final int lastAlertStock;
  final DateTime? notifiedAt;
  final DateTime? readAt;

  const LowStockNotificationState({
    required this.itemId,
    required this.isNotified,
    this.isRead = false,
    required this.lastAlertStock,
    this.notifiedAt,
    this.readAt,
  });

  factory LowStockNotificationState.fromJson(Map<String, dynamic> json) {
    return LowStockNotificationState(
      itemId: json['item_id']?.toString() ?? '',
      isNotified: json['is_notified'] as bool? ?? false,
      isRead: json['is_read'] as bool? ?? false,
      lastAlertStock: _parseInt(json['last_alert_stock']),
      notifiedAt: _parseDate(json['notified_at']),
      readAt: _parseDate(json['read_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'item_id': itemId,
      'is_notified': isNotified,
      'is_read': isRead,
      'last_alert_stock': lastAlertStock,
      'notified_at': notifiedAt?.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
    };
  }

  LowStockNotificationState copyWith({
    String? itemId,
    bool? isNotified,
    bool? isRead,
    int? lastAlertStock,
    DateTime? notifiedAt,
    DateTime? readAt,
  }) {
    return LowStockNotificationState(
      itemId: itemId ?? this.itemId,
      isNotified: isNotified ?? this.isNotified,
      isRead: isRead ?? this.isRead,
      lastAlertStock: lastAlertStock ?? this.lastAlertStock,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      readAt: readAt ?? this.readAt,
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

/// Model gabungan barang dengan status notifikasi stok menipis.
class LowStockModel {
  final ItemModel item;
  final bool isNotified;
  final bool isRead;
  final DateTime? notifiedAt;
  final DateTime? readAt;

  const LowStockModel({
    required this.item,
    this.isNotified = true,
    this.isRead = false,
    this.notifiedAt,
    this.readAt,
  });

  String get itemId => item.id;
  int get currentStock => item.stock;
  int get minStock => item.minStock;

  /// Selisih kekurangan stok terhadap batas minimum (`0` jika tepat di batas minimum).
  int get shortage {
    final diff = item.minStock - item.stock;
    return diff > 0 ? diff : 0;
  }

  bool get isOutOfStock => item.stock <= 0;
  bool get isLowStock => item.isLowStock;

  String get statusLabel => isOutOfStock ? 'Stok Habis' : 'Stok Menipis';

  String get notificationTitle => 'Peringatan Stok Menipis!';

  String get notificationBody {
    final unit = item.unit.trim();
    final unitSuffix = unit.isEmpty ? '' : ' $unit';
    return 'Stok ${item.name} tersisa ${item.stock}$unitSuffix, '
        'batas minimum ${item.minStock}$unitSuffix. Segera lakukan restock.';
  }

  LowStockModel copyWith({
    ItemModel? item,
    bool? isNotified,
    bool? isRead,
    DateTime? notifiedAt,
    DateTime? readAt,
  }) {
    return LowStockModel(
      item: item ?? this.item,
      isNotified: isNotified ?? this.isNotified,
      isRead: isRead ?? this.isRead,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      readAt: readAt ?? this.readAt,
    );
  }
}

/// Hasil evaluasi deteksi stok menipis untuk satu siklus pemuatan data.
class LowStockDetectionResult {
  final List<LowStockModel> activeLowStockItems;
  final List<LowStockModel> newlyTriggeredAlerts;
  final List<String> recoveredItemIds;

  const LowStockDetectionResult({
    required this.activeLowStockItems,
    required this.newlyTriggeredAlerts,
    required this.recoveredItemIds,
  });
}

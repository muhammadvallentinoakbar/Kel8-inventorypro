import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/low_stock_model.dart';

/// Repository untuk menyimpan dan memuat status notifikasi stok menipis
/// secara persisten per pengguna di Android dan Web (`SharedPreferences`).
class NotificationRepository {
  NotificationRepository({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  static const String _storageKeyPrefix = 'inventorypro_low_stock_states_';

  String _storageKeyForUser(String userId) => '$_storageKeyPrefix$userId';

  /// Memuat peta status notifikasi (`itemId -> LowStockNotificationState`) untuk [userId].
  Future<Map<String, LowStockNotificationState>> loadStates(
    String userId,
  ) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) return <String, LowStockNotificationState>{};

    final prefs = await _prefsProvider();
    final raw = prefs.getString(_storageKeyForUser(trimmedUserId));
    if (raw == null || raw.trim().isEmpty) {
      return <String, LowStockNotificationState>{};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return <String, LowStockNotificationState>{};
      }

      final result = <String, LowStockNotificationState>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          final state = LowStockNotificationState.fromJson(value);
          if (state.itemId.isNotEmpty) {
            result[state.itemId] = state;
          }
        }
      }
      return result;
    } catch (_) {
      return <String, LowStockNotificationState>{};
    }
  }

  /// Menyimpan peta status notifikasi (`itemId -> LowStockNotificationState`) untuk [userId].
  Future<void> saveStates(
    String userId,
    Map<String, LowStockNotificationState> states,
  ) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) return;

    final prefs = await _prefsProvider();
    final encoded = jsonEncode({
      for (final entry in states.entries) entry.key: entry.value.toJson(),
    });
    await prefs.setString(_storageKeyForUser(trimmedUserId), encoded);
  }

  /// Menghapus seluruh status notifikasi tersimpan untuk [userId].
  Future<void> clearStates(String userId) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) return;

    final prefs = await _prefsProvider();
    await prefs.remove(_storageKeyForUser(trimmedUserId));
  }
}

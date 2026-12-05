/// Status fase sinkronisasi antara SQLite lokal dan Supabase.
enum SyncStatePhase {
  idle('Siap'),
  syncing('Menyinkronkan...'),
  success('Tersinkron'),
  partialError('Sebagian Gagal'),
  error('Gagal'),
  offline('Offline');

  const SyncStatePhase(this.label);

  final String label;
}

/// Catatan konflik data saat sinkronisasi antara SQLite lokal dan Supabase.
class SyncConflictModel {
  const SyncConflictModel({
    required this.id,
    required this.userId,
    required this.entityType,
    required this.entityId,
    required this.entityLabel,
    required this.conflictType,
    this.localUpdatedAt,
    this.remoteUpdatedAt,
    required this.resolution,
    required this.message,
    this.resolved = false,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String entityType;
  final String entityId;
  final String entityLabel;
  final String conflictType;
  final DateTime? localUpdatedAt;
  final DateTime? remoteUpdatedAt;
  final String resolution;
  final String message;
  final bool resolved;
  final DateTime createdAt;

  factory SyncConflictModel.fromSqlite(Map<String, dynamic> map) {
    final resolvedVal = map['resolved'];
    return SyncConflictModel(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      entityType: map['entity_type']?.toString() ?? '',
      entityId: map['entity_id']?.toString() ?? '',
      entityLabel: map['entity_label']?.toString() ?? '',
      conflictType: map['conflict_type']?.toString() ?? '',
      localUpdatedAt: DateTime.tryParse(
        map['local_updated_at']?.toString() ?? '',
      ),
      remoteUpdatedAt: DateTime.tryParse(
        map['remote_updated_at']?.toString() ?? '',
      ),
      resolution: map['resolution']?.toString() ?? 'manual_required',
      message: map['message']?.toString() ?? '',
      resolved: resolvedVal is bool ? resolvedVal : (resolvedVal == 1),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'user_id': userId,
      'entity_type': entityType,
      'entity_id': entityId,
      'entity_label': entityLabel,
      'conflict_type': conflictType,
      'local_updated_at': localUpdatedAt?.toUtc().toIso8601String(),
      'remote_updated_at': remoteUpdatedAt?.toUtc().toIso8601String(),
      'resolution': resolution,
      'message': message,
      'resolved': resolved ? 1 : 0,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }
}

/// Ringkasan antrean data lokal yang menunggu sinkronisasi (`synced = 0`).
class SyncPendingCounts {
  const SyncPendingCounts({
    this.categories = 0,
    this.items = 0,
    this.transactions = 0,
    this.photos = 0,
    this.unresolvedConflicts = 0,
  });

  final int categories;
  final int items;
  final int transactions;
  final int photos;
  final int unresolvedConflicts;

  int get totalPending => categories + items + transactions;
}

/// Hasil satu siklus sinkronisasi penuh (push + pull).
class SyncRunResult {
  const SyncRunResult({
    required this.phase,
    required this.successCount,
    required this.failedCount,
    required this.pulledCount,
    required this.uploadedPhotosCount,
    required this.conflicts,
    required this.errors,
    required this.finishedAt,
    this.skippedBecauseLocked = false,
  });

  final SyncStatePhase phase;
  final int successCount;
  final int failedCount;
  final int pulledCount;
  final int uploadedPhotosCount;
  final List<SyncConflictModel> conflicts;
  final List<String> errors;
  final DateTime finishedAt;
  final bool skippedBecauseLocked;

  bool get hasErrors => failedCount > 0 || errors.isNotEmpty;
}

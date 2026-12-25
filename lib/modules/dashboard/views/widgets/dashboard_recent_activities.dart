import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/models/item_model.dart';
import '../../../../data/models/stock_transaction_model.dart';

/// Jenis aktivitas inventaris yang ditampilkan pada section Aktivitas Terbaru.
enum DashboardActivityType {
  itemAdded(
    label: 'Barang Ditambahkan',
    icon: Icons.add_box_rounded,
    accentColor: Color(0xFFD4AF37),
    textColor: Color(0xFFFFD76A),
  ),
  itemUpdated(
    label: 'Barang Diperbarui',
    icon: Icons.edit_note_rounded,
    accentColor: Color(0xFFF59E0B),
    textColor: Color(0xFFFBBF24),
  ),
  stockIn(
    label: 'Stok Masuk',
    icon: Icons.download_rounded,
    accentColor: Color(0xFF22C55E),
    textColor: Color(0xFF4ADE80),
  ),
  stockOut(
    label: 'Stok Keluar',
    icon: Icons.upload_rounded,
    accentColor: Color(0xFFF43F5E),
    textColor: Color(0xFFFCA5A5),
  ),
  itemDeleted(
    label: 'Barang Dihapus',
    icon: Icons.disabled_by_default_rounded,
    accentColor: Color(0xFFEF4444),
    textColor: Color(0xFFFCA5A5),
  );

  const DashboardActivityType({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.textColor,
  });

  final String label;
  final IconData icon;
  final Color accentColor;
  final Color textColor;
}

/// Representasi satu entri aktivitas nyata yang berasal dari tabel `items`
/// dan `stock_transactions`.
class DashboardActivityEntry {
  const DashboardActivityEntry({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.itemName,
    required this.timestamp,
    this.sku,
    this.quantityText,
    this.description,
    this.relatedItem,
    this.isStockTransaction = false,
  });

  final String id;
  final DashboardActivityType type;
  final String typeLabel;
  final String itemName;
  final DateTime timestamp;
  final String? sku;
  final String? quantityText;
  final String? description;
  final ItemModel? relatedItem;
  final bool isStockTransaction;
}

/// Pembentuk daftar Aktivitas Terbaru murni dari data nyata barang & transaksi
/// dengan deduplikasi dan pengurutan terbaru ke terlama.
class DashboardActivityBuilder {
  DashboardActivityBuilder._();

  static List<DashboardActivityEntry> build({
    required List<ItemModel> activeItems,
    required List<ItemModel> inactiveItems,
    required List<StockTransactionModel> transactions,
    int limit = 8,
  }) {
    final allItems = <ItemModel>[...activeItems, ...inactiveItems];
    final itemById = <String, ItemModel>{
      for (final item in allItems)
        if (item.id.isNotEmpty) item.id: item,
    };

    // Indeks waktu transaksi per itemId untuk mencegah duplikasi aktivitas
    // "Barang Diperbarui" ketika RPC transaksi menaikkan `items.updated_at`.
    final txTimestampsByItem = <String, List<DateTime>>{};
    for (final tx in transactions) {
      final list = txTimestampsByItem.putIfAbsent(tx.itemId, () => []);
      list.add(tx.tanggal.toLocal());
      if (tx.updatedAt != null) {
        list.add(tx.updatedAt!.toLocal());
      }
      if (tx.createdAt != null) {
        list.add(tx.createdAt!.toLocal());
      }
    }

    final seenIds = <String>{};
    final result = <DashboardActivityEntry>[];

    void addUnique(DashboardActivityEntry entry) {
      if (seenIds.add(entry.id)) {
        result.add(entry);
      }
    }

    // 1. Transaksi Stok Masuk & Stok Keluar (`stock_transactions`).
    for (final tx in transactions) {
      final linkedItem = itemById[tx.itemId];
      final resolvedName = _firstNonEmpty([
        tx.itemName,
        linkedItem?.name,
        'Barang',
      ])!;
      final resolvedSku = _firstNonEmpty([tx.itemSku, linkedItem?.sku]);
      final resolvedUnit = _firstNonEmpty([tx.itemUnit, linkedItem?.unit]);
      final sign = tx.isStockIn ? '+' : '-';
      final qtyText = resolvedUnit != null
          ? '$sign${tx.jumlah} $resolvedUnit'
          : '$sign${tx.jumlah}';

      final noteParts = <String>[
        if (_clean(tx.catatan) != null) _clean(tx.catatan)!,
        if (_clean(tx.userName) != null) 'Oleh ${_clean(tx.userName)!}',
      ];

      addUnique(
        DashboardActivityEntry(
          id: 'tx:${tx.id}',
          type: tx.isStockIn
              ? DashboardActivityType.stockIn
              : DashboardActivityType.stockOut,
          typeLabel: tx.isStockIn ? 'Stok Masuk' : 'Stok Keluar',
          itemName: resolvedName,
          timestamp: tx.tanggal.toLocal(),
          sku: resolvedSku,
          quantityText: qtyText,
          description: noteParts.isEmpty ? null : noteParts.join(' • '),
          relatedItem: linkedItem != null && linkedItem.isActive
              ? linkedItem
              : null,
          isStockTransaction: true,
        ),
      );
    }

    // 2. Aktivitas lifecycle barang (`items` aktif & nonaktif/soft-delete).
    for (final item in allItems) {
      final createdLocal = item.createdAt?.toLocal();
      final updatedLocal = item.updatedAt?.toLocal();

      // Barang dihapus atau dinonaktifkan (soft delete).
      if (!item.isActive || item.isDeleted) {
        final inactiveTime = updatedLocal ?? createdLocal;
        if (inactiveTime != null) {
          addUnique(
            DashboardActivityEntry(
              id: 'deleted:${item.id}',
              type: DashboardActivityType.itemDeleted,
              typeLabel: item.isDeleted
                  ? 'Barang Dihapus'
                  : 'Barang Dinonaktifkan',
              itemName: item.name,
              timestamp: inactiveTime,
              sku: _clean(item.sku),
              description: item.isDeleted
                  ? 'Dihapus dari daftar inventaris'
                  : 'Dinonaktifkan karena memiliki riwayat transaksi',
              relatedItem: null,
            ),
          );
        }
      } else if (updatedLocal != null &&
          (createdLocal == null ||
              updatedLocal.difference(createdLocal).inSeconds.abs() > 5)) {
        // Barang diperbarui — abaikan jika waktunya bersamaan dengan transaksi stok.
        final txTimes = txTimestampsByItem[item.id] ?? const <DateTime>[];
        final causedByStockTx = txTimes.any(
          (t) => updatedLocal.difference(t).inSeconds.abs() <= 10,
        );
        if (!causedByStockTx) {
          final descParts = <String>[
            if (_clean(item.categoryName) != null) _clean(item.categoryName)!,
            if (_clean(item.rackLocation) != null)
              'Rak ${_clean(item.rackLocation)!}',
          ];
          addUnique(
            DashboardActivityEntry(
              id: 'updated:${item.id}',
              type: DashboardActivityType.itemUpdated,
              typeLabel: 'Barang Diperbarui',
              itemName: item.name,
              timestamp: updatedLocal,
              sku: _clean(item.sku),
              description: descParts.isEmpty
                  ? 'Informasi barang diperbarui'
                  : descParts.join(' • '),
              relatedItem: item,
            ),
          );
        }
      }

      // Barang pertama kali ditambahkan.
      if (createdLocal != null) {
        final descParts = <String>[
          if (_clean(item.categoryName) != null) _clean(item.categoryName)!,
          if (_clean(item.rackLocation) != null)
            'Rak ${_clean(item.rackLocation)!}',
        ];
        addUnique(
          DashboardActivityEntry(
            id: 'added:${item.id}',
            type: DashboardActivityType.itemAdded,
            typeLabel: 'Barang Ditambahkan',
            itemName: item.name,
            timestamp: createdLocal,
            sku: _clean(item.sku),
            description: descParts.isEmpty
                ? 'Terdaftar di inventaris'
                : descParts.join(' • '),
            relatedItem: item.isActive ? item : null,
          ),
        );
      }
    }

    result.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (limit > 0 && result.length > limit) {
      return result.sublist(0, limit);
    }
    return result;
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String? _firstNonEmpty(List<String?> candidates) {
    for (final c in candidates) {
      final cleaned = _clean(c);
      if (cleaned != null) return cleaned;
    }
    return null;
  }
}

/// Section **Aktivitas Terbaru** bertema Dark Elegan Luxury Gold pada Dashboard.
class DashboardRecentActivitiesSection extends StatelessWidget {
  const DashboardRecentActivitiesSection({
    super.key,
    required this.activities,
    required this.isLoading,
    this.errorMessage,
    required this.onSeeAll,
    required this.onRetry,
    this.onTapActivity,
  });

  final List<DashboardActivityEntry> activities;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onSeeAll;
  final VoidCallback onRetry;
  final ValueChanged<DashboardActivityEntry>? onTapActivity;

  static const Color _bgSecondary = Color(0xFF151515);
  static const Color _cardBg = Color(0xFF1C1C1C);
  static const Color _cardInner = Color(0xFF121212);
  static const Color _goldPrimary = Color(0xFFD4AF37);
  static const Color _goldHighlight = Color(0xFFFFD76A);
  static const Color _textPrimary = Color(0xFFFFFFFF);
  static const Color _textSecondary = Color(0xFFA3A3A3);
  static const Color _roseAlert = Color(0xFFF43F5E);

  String _formatDateTime(DateTime dt) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt.toLocal());
    } catch (_) {
      final local = dt.toLocal();
      final dd = local.day.toString().padLeft(2, '0');
      final mm = local.month.toString().padLeft(2, '0');
      final hh = local.hour.toString().padLeft(2, '0');
      final min = local.minute.toString().padLeft(2, '0');
      return '$dd/$mm/${local.year} $hh:$min';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('dashboard_recent_activities_section'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _cardBg.withValues(alpha: 0.96),
            _bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _goldPrimary.withValues(alpha: 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: _goldPrimary.withValues(alpha: 0.04),
            blurRadius: 16,
            spreadRadius: -2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.all(7.5),
                      decoration: BoxDecoration(
                        color: _bgSecondary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _goldHighlight.withValues(alpha: 0.35),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _goldHighlight.withValues(alpha: 0.14),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.timeline_rounded,
                        size: 17,
                        color: _goldHighlight,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Aktivitas Terbaru',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: _textPrimary,
                                  letterSpacing: -0.2,
                                ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Pantau aktivitas inventaris terkini.',
                            style: TextStyle(
                              color: _textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  foregroundColor: _goldHighlight,
                ),
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isLoading && activities.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: CircularProgressIndicator(color: _goldHighlight),
              ),
            )
          else if (errorMessage != null &&
              errorMessage!.trim().isNotEmpty &&
              activities.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFF281316),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _roseAlert.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFFCA5A5),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(color: Color(0xFFFEE2E2)),
                    ),
                  ),
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: _goldHighlight,
                    ),
                    child: const Text(
                      'Coba Lagi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            )
          else if (activities.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              decoration: BoxDecoration(
                color: _bgSecondary,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _goldPrimary.withValues(alpha: 0.22),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _cardInner,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _goldPrimary.withValues(alpha: 0.30),
                      ),
                    ),
                    child: const Icon(
                      Icons.history_toggle_off_rounded,
                      size: 32,
                      color: _goldPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada aktivitas terbaru',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Aktivitas penambahan, pembaruan, serta transaksi stok barang akan tampil otomatis di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < activities.length; i++) ...[
                  _ActivityTimelineCard(
                    activity: activities[i],
                    formattedTime: _formatDateTime(activities[i].timestamp),
                    isLast: i == activities.length - 1,
                    onTap: onTapActivity == null
                        ? null
                        : () => onTapActivity!(activities[i]),
                  ),
                  if (i < activities.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _ActivityTimelineCard extends StatefulWidget {
  const _ActivityTimelineCard({
    required this.activity,
    required this.formattedTime,
    required this.isLast,
    this.onTap,
  });

  final DashboardActivityEntry activity;
  final String formattedTime;
  final bool isLast;
  final VoidCallback? onTap;

  @override
  State<_ActivityTimelineCard> createState() => _ActivityTimelineCardState();
}

class _ActivityTimelineCardState extends State<_ActivityTimelineCard> {
  bool _hovered = false;

  static const Color _cardInner = Color(0xFF121212);
  static const Color _textPrimary = Color(0xFFFFFFFF);
  static const Color _textSecondary = Color(0xFFA3A3A3);

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final accent = activity.type.accentColor;
    final textAccent = activity.type.textColor;
    final canOpen =
        widget.onTap != null &&
        (activity.isStockTransaction || activity.relatedItem != null);

    return MouseRegion(
      cursor: canOpen ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: canOpen ? widget.onTap : null,
          borderRadius: BorderRadius.circular(14),
          splashColor: accent.withValues(alpha: 0.14),
          highlightColor: accent.withValues(alpha: 0.06),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _hovered
                  ? Color.lerp(_cardInner, accent, 0.08)
                  : _cardInner,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hovered
                    ? accent.withValues(alpha: 0.45)
                    : accent.withValues(alpha: 0.20),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: accent.withValues(alpha: 0.36)),
                  ),
                  child: Icon(
                    activity.type.icon,
                    size: 19,
                    color: textAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8.5,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.38),
                              ),
                            ),
                            child: Text(
                              activity.typeLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: textAccent,
                              ),
                            ),
                          ),
                          if (activity.quantityText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                activity.quantityText!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: textAccent,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activity.itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          if (activity.sku != null)
                            Text(
                              'SKU: ${activity.sku!}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (activity.sku != null &&
                              activity.description != null)
                            const Text(
                              '•',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _textSecondary,
                              ),
                            ),
                          if (activity.description != null)
                            Text(
                              activity.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: _textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.formattedTime,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (canOpen) ...[
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: _hovered ? textAccent : _textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

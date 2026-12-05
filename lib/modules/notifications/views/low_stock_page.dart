import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/low_stock_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../data/services/notification_service.dart';
import '../../../widgets/item_image_box.dart';
import '../../items/controllers/item_controller.dart';
import '../controllers/notification_controller.dart';

/// Halaman daftar peringatan barang dengan stok menipis (`stok <= stok_min`).
class LowStockPage extends StatefulWidget {
  const LowStockPage({super.key});

  @override
  State<LowStockPage> createState() => _LowStockPageState();
}

class _LowStockPageState extends State<LowStockPage> {
  final TextEditingController _searchController = TextEditingController();

  NotificationController get _notificationController =>
      Get.find<NotificationController>();
  ItemController get _itemController => Get.find<ItemController>();
  NotificationService? get _notificationService =>
      Get.isRegistered<NotificationService>()
      ? Get.find<NotificationService>()
      : null;

  @override
  void initState() {
    super.initState();
    _searchController.text = _notificationController.searchQuery.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_itemController.items.isEmpty && !_itemController.isLoading.value) {
        _itemController.loadInitialData();
      } else {
        _notificationController.evaluateItems(
          _itemController.items.toList(),
          notifyNewAlerts: false,
        );
      }
      _notificationService?.refreshPlatformStatus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await _notificationController.refreshLowStockData();
  }

  Future<void> _requestPermission() async {
    final granted = await _notificationController
        .requestDeviceNotificationPermission();
    if (!mounted) return;
    Get.snackbar(
      granted ? 'Notifikasi Diaktifkan' : 'Izin Belum Diberikan',
      granted
          ? 'Notifikasi perangkat untuk peringatan stok menipis telah aktif.'
          : (_notificationService?.platformLimitationMessage.value ??
                'Izin notifikasi belum aktif. Peringatan tetap tampil di dalam aplikasi.'),
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: granted
          ? InventoryPalette.accentEmerald
          : InventoryPalette.slateDark,
      colorText: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventoryPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        title: const Text(
          'Notifikasi Stok Menipis',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Obx(() {
            if (_notificationController.unreadCount == 0) {
              return const SizedBox.shrink();
            }
            return IconButton(
              tooltip: 'Tandai Semua Dibaca',
              onPressed: () => _notificationController.markAllAsRead(),
              icon: const Icon(Icons.done_all_rounded),
            );
          }),
          Obx(() {
            final isBusy =
                _itemController.isLoading.value ||
                _notificationController.isLoading.value;
            return IconButton(
              tooltip: 'Muat Ulang Data',
              onPressed: isBusy ? null : _onRefresh,
              icon: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded),
            );
          }),
        ],
      ),
      body: Column(
        children: [
          _buildPlatformNoticeBanner(),
          _buildSummaryStrip(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Obx(
              () => TextField(
                controller: _searchController,
                onChanged: (value) =>
                    _notificationController.searchQuery.value = value,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Cari nama barang atau SKU...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon:
                      _notificationController.searchQuery.value.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus Pencarian',
                          onPressed: () {
                            _searchController.clear();
                            _notificationController.searchQuery.value = '';
                          },
                          icon: const Icon(Icons.clear_rounded),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: InventoryPalette.inputBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: InventoryPalette.cardBorder,
                    ),
                  ),
                  isDense: true,
                ),
              ),
            ),
          ),
          Obx(() {
            final categories = _itemController.categories;
            final selectedId =
                _notificationController.selectedCategoryId.value;
            return SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: selectedId == null,
                      onSelected: (_) =>
                          _notificationController.selectedCategoryId.value =
                              null,
                    ),
                  ),
                  ...categories.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: selectedId == category.id,
                        onSelected: (selected) {
                          _notificationController.selectedCategoryId.value =
                              selected ? category.id : null;
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          Expanded(
            child: Obx(() {
              if (_itemController.isLoading.value &&
                  _itemController.items.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final allLowStock = _notificationController.lowStockItems;
              final filtered = _notificationController.filteredLowStockItems;

              if (allLowStock.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 48),
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: InventoryPalette.cardBorder,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: InventoryPalette.accentEmerald
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                size: 48,
                                color: InventoryPalette.accentEmerald,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Semua Stok Aman',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: InventoryPalette.slateDark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Tidak ada barang dengan stok di bawah atau sama dengan batas minimum.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: InventoryPalette.textMuted,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _onRefresh,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Muat Ulang'),
                                ),
                                FilledButton.icon(
                                  onPressed: () => Get.toNamed(Routes.items),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: InventoryPalette.slateDark,
                                  ),
                                  icon: const Icon(Icons.inventory_2_outlined),
                                  label: const Text('Lihat Semua Barang'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (filtered.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 48),
                      const Icon(
                        Icons.search_off_rounded,
                        size: 64,
                        color: InventoryPalette.textMuted,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Barang tidak ditemukan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: InventoryPalette.slateDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Coba ubah kata kunci pencarian atau filter kategori.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: InventoryPalette.textMuted),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _searchController.clear();
                            _notificationController.resetFilters();
                          },
                          icon: const Icon(Icons.filter_alt_off_outlined),
                          label: const Text('Reset Filter'),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _onRefresh,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final alert = filtered[index];
                    return _LowStockCard(
                      alert: alert,
                      onOpenDetail: () async {
                        await _notificationController.markAsRead(alert.itemId);
                        await Get.toNamed(
                          Routes.itemDetail,
                          arguments: alert.item,
                        );
                      },
                      onRestockIn: () async {
                        await _notificationController.markAsRead(alert.itemId);
                        await Get.toNamed(
                          Routes.stockTransaction,
                          arguments: {
                            'initialType': StockTransactionType.inType,
                            'item': alert.item,
                          },
                        );
                      },
                      onMarkRead: alert.isRead
                          ? null
                          : () => _notificationController.markAsRead(
                              alert.itemId,
                            ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformNoticeBanner() {
    final service = _notificationService;
    if (service == null) return const SizedBox.shrink();

    return Obx(() {
      final reason = service.platformLimitationMessage.value;
      if (reason == null || reason.isEmpty) return const SizedBox.shrink();

      final canRequest = service.canRequestPermission.value;
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.notifications_paused_rounded,
              color: Color(0xFFB45309),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reason,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  if (canRequest) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      onPressed: _requestPermission,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFEF3C7),
                        foregroundColor: const Color(0xFF92400E),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 16,
                      ),
                      label: const Text('Aktifkan Notifikasi'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildSummaryStrip() {
    return Obx(() {
      final totalLow = _notificationController.lowStockCount;
      final unread = _notificationController.unreadCount;
      final outOfStock = _notificationController.outOfStockCount;

      return Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: InventoryPalette.cardBorder),
        ),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _SummaryPill(
              icon: Icons.warning_amber_rounded,
              color: InventoryPalette.accentAmber,
              label: '$totalLow Barang Menipis',
            ),
            _SummaryPill(
              icon: Icons.mark_email_unread_outlined,
              color: InventoryPalette.accentIndigo,
              label: '$unread Belum Dibaca',
            ),
            if (outOfStock > 0)
              _SummaryPill(
                icon: Icons.error_outline_rounded,
                color: InventoryPalette.accentRose,
                label: '$outOfStock Stok Habis',
              ),
          ],
        ),
      );
    });
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({
    required this.alert,
    required this.onOpenDetail,
    required this.onRestockIn,
    this.onMarkRead,
  });

  final LowStockModel alert;
  final VoidCallback onOpenDetail;
  final VoidCallback onRestockIn;
  final VoidCallback? onMarkRead;

  @override
  Widget build(BuildContext context) {
    final item = alert.item;
    final isOutOfStock = alert.isOutOfStock;
    final badgeBg = isOutOfStock
        ? Colors.red.shade50
        : Colors.orange.shade50;
    final badgeBorder = isOutOfStock
        ? Colors.red.shade200
        : Colors.orange.shade200;
    final badgeText = isOutOfStock
        ? Colors.red.shade900
        : Colors.orange.shade900;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: !alert.isRead
              ? InventoryPalette.accentAmber
              : InventoryPalette.cardBorder,
          width: !alert.isRead ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: InventoryPalette.slateDark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ItemImageBox(
                imageUrl: item.imageUrl,
                localImagePath: item.localImagePath,
                width: 64,
                height: 64,
                borderRadius: 12,
                placeholderIconSize: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: InventoryPalette.slateDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: badgeBorder),
                          ),
                          child: Text(
                            alert.statusLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: badgeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SKU: ${item.sku}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: InventoryPalette.slateMid,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.categoryName ?? 'Tanpa Kategori'} • Satuan: ${item.unit}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: InventoryPalette.textMuted,
                      ),
                    ),
                    if (!alert.isRead) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: InventoryPalette.accentIndigo.withValues(
                            alpha: 0.10,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Belum Dibaca',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: InventoryPalette.accentIndigo,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: InventoryPalette.inputFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: InventoryPalette.cardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MetricColumn(
                    label: 'Stok Saat Ini',
                    value: '${item.stock} ${item.unit}',
                    valueColor: isOutOfStock
                        ? InventoryPalette.accentRose
                        : Colors.orange.shade900,
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: InventoryPalette.cardBorder,
                ),
                Expanded(
                  child: _MetricColumn(
                    label: 'Batas Minimum',
                    value: '${item.minStock} ${item.unit}',
                    valueColor: InventoryPalette.slateDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: InventoryPalette.cardBorder,
                ),
                Expanded(
                  child: _MetricColumn(
                    label: 'Selisih Kurang',
                    value: alert.shortage > 0
                        ? '${alert.shortage} ${item.unit}'
                        : '0 ${item.unit}',
                    valueColor: InventoryPalette.accentRose,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              if (onMarkRead != null)
                TextButton.icon(
                  onPressed: onMarkRead,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Tandai Dibaca'),
                ),
              OutlinedButton.icon(
                onPressed: onOpenDetail,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Detail Barang'),
              ),
              FilledButton.icon(
                onPressed: onRestockIn,
                style: FilledButton.styleFrom(
                  backgroundColor: InventoryPalette.accentEmerald,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                label: const Text('Stok Masuk'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: InventoryPalette.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

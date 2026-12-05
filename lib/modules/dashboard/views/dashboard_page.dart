import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/item_image_box.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../items/controllers/item_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';
import '../../transactions/controllers/stock_transaction_controller.dart';

/// Halaman utama Dashboard InventoryPro setelah pengguna berhasil login.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  AuthController get _authController => Get.find<AuthController>();
  ItemController get _itemController => Get.find<ItemController>();
  NotificationController? get _notificationController =>
      Get.isRegistered<NotificationController>()
      ? Get.find<NotificationController>()
      : null;
  StockTransactionController get _txController =>
      Get.find<StockTransactionController>();
  SyncController? get _syncController => Get.isRegistered<SyncController>()
      ? Get.find<SyncController>()
      : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_itemController.items.isEmpty && !_itemController.isLoading.value) {
        _itemController.loadInitialData();
      }
      if (_txController.transactions.isEmpty &&
          !_txController.isLoading.value) {
        _txController.fetchTransactions();
      }
    });
  }

  Future<void> _refreshAll() async {
    final syncCtrl = _syncController;
    if (syncCtrl != null && syncCtrl.isOnline.value) {
      await syncCtrl.syncNow(silent: true);
    }
    await Future.wait([
      _itemController.loadFromLocalOnly(),
      _txController.loadFromLocalOnly(),
    ]);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari InventoryPro?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InventoryPalette.slateDark,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authController.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventoryPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: InventoryPalette.accentAmber,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                size: 18,
                color: InventoryPalette.slateDark,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Dashboard InventoryPro',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ),
          ],
        ),
        actions: [
          Obx(() {
            final lowCount = _itemController.lowStockCount;
            final unreadCount = _notificationController?.unreadCount ?? lowCount;
            return _NotificationBellButton(
              lowStockCount: lowCount,
              unreadCount: unreadCount,
              onPressed: () => Get.toNamed(Routes.notifications),
            );
          }),
          Obx(() {
            final isBusy =
                _itemController.isLoading.value ||
                _txController.isLoading.value ||
                (_syncController?.isSyncing.value ?? false);
            return IconButton(
              tooltip: 'Muat Ulang Data',
              onPressed: isBusy ? null : _refreshAll,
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
          IconButton(
            tooltip: 'Profil & Sinkronisasi',
            onPressed: () => Get.toNamed(Routes.profile),
            icon: const Icon(Icons.manage_accounts_rounded),
          ),
          Obx(
            () => IconButton(
              tooltip: 'Logout',
              onPressed: _authController.isLoading.value
                  ? null
                  : () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTabletOrDesktop = constraints.maxWidth >= 720;
            final isWideDesktop = constraints.maxWidth >= 960;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isTabletOrDesktop ? 28 : 16,
                vertical: 20,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1160),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Obx(
                          () => _HeroWelcomeCard(
                            displayName: _authController.displayName,
                            userEmail: _authController.userEmail,
                            categoryCount: _itemController.categories.length,
                            isOnline: _syncController?.isOnline.value ?? true,
                            pendingSyncCount:
                                _syncController?.pendingCount.value ?? 0,
                            isWide: isTabletOrDesktop,
                            onAddItem: () => Get.toNamed(Routes.itemForm),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Obx(() {
                          final err =
                              _itemController.errorMessage.value ??
                              _txController.errorMessage.value;
                          if (err == null || err.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: _ErrorBannerCard(
                              message: err,
                              onRetry: _refreshAll,
                            ),
                          );
                        }),
                        const _SectionHeader(
                          title: 'Ringkasan Stok Barang',
                          subtitle:
                              'Pantau total produk dan status ketersediaan stok',
                        ),
                        const SizedBox(height: 12),
                        Obx(
                          () => _SummaryKpiGrid(
                            isWide: isTabletOrDesktop,
                            totalProducts: _itemController.totalProducts,
                            totalAvailableStock:
                                _itemController.totalAvailableStock,
                            lowStockCount: _itemController.lowStockCount,
                            unreadNotificationCount:
                                _notificationController?.unreadCount ?? 0,
                            totalInToday: _txController.totalInToday,
                            totalOutToday: _txController.totalOutToday,
                            onOpenItems: () => Get.toNamed(Routes.items),
                            onOpenHistory: () =>
                                Get.toNamed(Routes.transactionHistory),
                            onOpenNotifications: () =>
                                Get.toNamed(Routes.notifications),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (isWideDesktop)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  children: [
                                    Obx(
                                      () => _LowStockSection(
                                        allItems: _itemController.items
                                            .toList(),
                                        isLoading:
                                            _itemController.isLoading.value,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Obx(
                                      () => _RecentItemsSection(
                                        allItems: _itemController.items
                                            .toList(),
                                        isLoading:
                                            _itemController.isLoading.value,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 4,
                                child: _QuickActionsSection(
                                  onRefresh: _refreshAll,
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _QuickActionsSection(onRefresh: _refreshAll),
                          const SizedBox(height: 20),
                          Obx(
                            () => _LowStockSection(
                              allItems: _itemController.items.toList(),
                              isLoading: _itemController.isLoading.value,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Obx(
                            () => _RecentItemsSection(
                              allItems: _itemController.items.toList(),
                              isLoading: _itemController.isLoading.value,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeroWelcomeCard extends StatelessWidget {
  const _HeroWelcomeCard({
    required this.displayName,
    required this.userEmail,
    required this.categoryCount,
    required this.isOnline,
    required this.pendingSyncCount,
    required this.isWide,
    required this.onAddItem,
  });

  final String displayName;
  final String userEmail;
  final int categoryCount;
  final bool isOnline;
  final int pendingSyncCount;
  final bool isWide;
  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'U';

    final userInfoRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: InventoryPalette.accentAmber,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: InventoryPalette.slateDark,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, $displayName',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                userEmail,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatusChip(
                    icon: isOnline
                        ? Icons.cloud_done_rounded
                        : Icons.cloud_off_rounded,
                    label: isOnline
                        ? (pendingSyncCount > 0
                              ? '$pendingSyncCount Menunggu Sync'
                              : 'Online • Tersinkron')
                        : 'Mode Offline ($pendingSyncCount Pending)',
                    color: isOnline
                        ? (pendingSyncCount > 0
                              ? InventoryPalette.accentAmber
                              : InventoryPalette.accentEmerald)
                        : InventoryPalette.accentRose,
                  ),
                  _StatusChip(
                    icon: Icons.category_rounded,
                    label: '$categoryCount Kategori',
                    color: InventoryPalette.accentAmber,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final addButton = FilledButton.icon(
      onPressed: onAddItem,
      style: FilledButton.styleFrom(
        backgroundColor: InventoryPalette.accentAmber,
        foregroundColor: InventoryPalette.slateDark,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(Icons.add_box_rounded, size: 20),
      label: const Text(
        'Tambah Barang',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            InventoryPalette.slateDark,
            InventoryPalette.slateMid,
            Color(0xFF1E1B4B),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: InventoryPalette.slateDark.withValues(alpha: 0.14),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.all(isWide ? 24 : 18),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: userInfoRow),
                const SizedBox(width: 16),
                addButton,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [userInfoRow, const SizedBox(height: 16), addButton],
            ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBannerCard extends StatelessWidget {
  const _ErrorBannerCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colorScheme.onErrorContainer),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: InventoryPalette.slateDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            color: InventoryPalette.textMuted,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _SummaryKpiGrid extends StatelessWidget {
  const _SummaryKpiGrid({
    required this.isWide,
    required this.totalProducts,
    required this.totalAvailableStock,
    required this.lowStockCount,
    required this.unreadNotificationCount,
    required this.totalInToday,
    required this.totalOutToday,
    required this.onOpenItems,
    required this.onOpenHistory,
    required this.onOpenNotifications,
  });

  final bool isWide;
  final int totalProducts;
  final int totalAvailableStock;
  final int lowStockCount;
  final int unreadNotificationCount;
  final int totalInToday;
  final int totalOutToday;
  final VoidCallback onOpenItems;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern();
    final cards = [
      _KpiCard(
        title: 'Total Produk',
        value: fmt.format(totalProducts),
        subtitle: 'Lihat daftar barang',
        icon: Icons.inventory_2_rounded,
        accentColor: InventoryPalette.accentIndigo,
        onTap: onOpenItems,
      ),
      _KpiCard(
        title: 'Total Stok Tersedia',
        value: fmt.format(totalAvailableStock),
        subtitle: 'Akumulasi seluruh barang',
        icon: Icons.warehouse_rounded,
        accentColor: const Color(0xFF0284C7),
        onTap: onOpenItems,
      ),
      _KpiCard(
        title: 'Barang Masuk Hari Ini',
        value: fmt.format(totalInToday),
        subtitle: 'Lihat riwayat masuk',
        icon: Icons.arrow_downward_rounded,
        accentColor: InventoryPalette.accentEmerald,
        onTap: onOpenHistory,
      ),
      _KpiCard(
        title: 'Barang Keluar Hari Ini',
        value: fmt.format(totalOutToday),
        subtitle: 'Lihat riwayat keluar',
        icon: Icons.arrow_upward_rounded,
        accentColor: InventoryPalette.accentRose,
        onTap: onOpenHistory,
      ),
      _KpiCard(
        title: 'Stok Menipis',
        value: fmt.format(lowStockCount),
        subtitle: unreadNotificationCount > 0
            ? '$unreadNotificationCount notifikasi belum dibaca'
            : (lowStockCount > 0 ? 'Perlu segera restock' : 'Semua aman'),
        icon: Icons.warning_amber_rounded,
        accentColor: InventoryPalette.accentAmber,
        onTap: onOpenNotifications,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 12),
            Expanded(child: cards[3]),
          ],
        ),
        const SizedBox(height: 12),
        cards[4],
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
        boxShadow: [
          BoxShadow(
            color: InventoryPalette.slateDark.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: accentColor, size: 22),
                    ),
                    if (onTap != null)
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: InventoryPalette.textMuted,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: InventoryPalette.slateDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: InventoryPalette.slateDark,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: InventoryPalette.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LowStockSection extends StatelessWidget {
  const _LowStockSection({required this.allItems, required this.isLoading});

  final List<ItemModel> allItems;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final lowStockItems = allItems
        .where((item) => item.isLowStock)
        .take(5)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: _SectionHeader(
                  title: 'Perlu Perhatian Stok',
                  subtitle: 'Barang dengan stok mendekati atau di bawah minimum',
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(Routes.items),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLoading && allItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (allItems.isEmpty)
            _EmptyLowStockState(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada data barang',
              subtitle:
                  'Tambahkan barang pertama Anda untuk memantau stok gudang.',
              actionLabel: 'Tambah Barang',
              onAction: () => Get.toNamed(Routes.itemForm),
            )
          else if (lowStockItems.isEmpty)
            const _EmptyLowStockState(
              icon: Icons.verified_outlined,
              title: 'Semua stok dalam kondisi aman',
              subtitle:
                  'Tidak ada barang yang berada di bawah batas stok minimum.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: lowStockItems.length,
              separatorBuilder: (_, _) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final item = lowStockItems[index];
                return InkWell(
                  onTap: () => Get.toNamed(Routes.itemDetail, arguments: item),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        ItemImageBox(
                          imageUrl: item.imageUrl,
                          localImagePath: item.localImagePath,
                          width: 44,
                          height: 44,
                          borderRadius: 12,
                          placeholderIconSize: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: InventoryPalette.slateDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: InventoryPalette.textMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Text(
                            '${item.stock}/${item.minStock} ${item.unit}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RecentItemsSection extends StatelessWidget {
  const _RecentItemsSection({
    required this.allItems,
    required this.isLoading,
  });

  final List<ItemModel> allItems;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final recentItems = allItems.take(5).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: _SectionHeader(
                  title: 'Barang Terbaru',
                  subtitle: 'Daftar barang yang terakhir diperbarui',
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(Routes.items),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLoading && allItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (recentItems.isEmpty)
            _EmptyLowStockState(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada barang terbaru',
              subtitle:
                  'Tambahkan barang beserta fotonya untuk melihat daftar terbaru di sini.',
              actionLabel: 'Tambah Barang',
              onAction: () => Get.toNamed(Routes.itemForm),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recentItems.length,
              separatorBuilder: (_, _) => const Divider(height: 16),
              itemBuilder: (context, index) {
                final item = recentItems[index];
                final isLow = item.isLowStock;

                return InkWell(
                  onTap: () => Get.toNamed(Routes.itemDetail, arguments: item),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        ItemImageBox(
                          imageUrl: item.imageUrl,
                          localImagePath: item.localImagePath,
                          width: 48,
                          height: 48,
                          borderRadius: 12,
                          placeholderIconSize: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: InventoryPalette.slateDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: InventoryPalette.textMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isLow
                                ? Colors.orange.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isLow
                                  ? Colors.orange.shade200
                                  : Colors.green.shade200,
                            ),
                          ),
                          child: Text(
                            '${item.stock} ${item.unit}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isLow
                                  ? Colors.orange.shade900
                                  : Colors.green.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _EmptyLowStockState extends StatelessWidget {
  const _EmptyLowStockState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: InventoryPalette.inputFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: InventoryPalette.textMuted),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: InventoryPalette.slateDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: InventoryPalette.textMuted,
              fontSize: 12.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: InventoryPalette.slateDark,
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'Manajemen Barang & Stok',
            subtitle: 'Akses cepat modul inventaris dan transaksi',
          ),
          const SizedBox(height: 14),
          _ActionTile(
            icon: Icons.swap_vert_rounded,
            color: InventoryPalette.accentEmerald,
            title: 'Transaksi Stok (Masuk / Keluar)',
            subtitle: 'Catat barang masuk dan barang keluar',
            onTap: () => Get.toNamed(Routes.stockTransaction),
          ),
          const SizedBox(height: 10),
          Obx(() {
            final itemCtrl = Get.find<ItemController>();
            final notifCtrl = Get.isRegistered<NotificationController>()
                ? Get.find<NotificationController>()
                : null;
            final lowCount = itemCtrl.lowStockCount;
            final unreadCount = notifCtrl?.unreadCount ?? 0;
            final subtitle = unreadCount > 0
                ? '$lowCount barang menipis • $unreadCount belum dibaca'
                : (lowCount > 0
                      ? '$lowCount barang di bawah batas minimum'
                      : 'Pantau barang yang perlu segera restock');
            return _ActionTile(
              icon: Icons.notifications_active_outlined,
              color: InventoryPalette.accentAmber,
              title: 'Notifikasi Stok Menipis',
              subtitle: subtitle,
              badgeCount: unreadCount > 0 ? unreadCount : lowCount,
              onTap: () => Get.toNamed(Routes.notifications),
            );
          }),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.history_rounded,
            color: const Color(0xFF0284C7),
            title: 'Riwayat Transaksi',
            subtitle: 'Filter IN/OUT, tanggal, dan cari SKU',
            onTap: () => Get.toNamed(Routes.transactionHistory),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.assessment_rounded,
            color: const Color(0xFF7C3AED),
            title: 'Laporan InventoryPro',
            subtitle: 'Ringkasan periode, grafik stok & ekspor PDF',
            onTap: () => Get.toNamed(Routes.reports),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.list_alt_rounded,
            color: InventoryPalette.accentIndigo,
            title: 'Daftar Barang',
            subtitle: 'Lihat, cari SKU, dan filter kategori',
            onTap: () => Get.toNamed(Routes.items),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.add_box_outlined,
            color: InventoryPalette.accentAmber,
            title: 'Tambah Barang',
            subtitle: 'Input barang baru, stok awal & foto',
            onTap: () => Get.toNamed(Routes.itemForm),
          ),
          const SizedBox(height: 10),
          Obx(() {
            final syncCtrl = Get.isRegistered<SyncController>()
                ? Get.find<SyncController>()
                : null;
            final pending = syncCtrl?.pendingCount.value ?? 0;
            final isOnline = syncCtrl?.isOnline.value ?? true;
            return _ActionTile(
              icon: Icons.sync_rounded,
              color: InventoryPalette.slateMid,
              title: 'Profil & Sinkronisasi Data',
              subtitle: isOnline
                  ? (pending > 0
                        ? '$pending perubahan menunggu dikirim ke Supabase'
                        : 'Kelola status sync SQLite & Supabase')
                  : 'Mode offline • $pending perubahan lokal tersimpan',
              badgeCount: pending,
              onTap: () => Get.toNamed(Routes.profile),
            );
          }),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.badgeCount = 0,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: InventoryPalette.inputFill,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: InventoryPalette.slateDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: InventoryPalette.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: InventoryPalette.accentRose,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: InventoryPalette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  const _NotificationBellButton({
    required this.lowStockCount,
    required this.unreadCount,
    required this.onPressed,
  });

  final int lowStockCount;
  final int unreadCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final displayCount = unreadCount > 0 ? unreadCount : lowStockCount;
    final badgeColor = unreadCount > 0
        ? InventoryPalette.accentRose
        : InventoryPalette.accentAmber;

    return IconButton(
      tooltip: 'Notifikasi Stok Menipis',
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            displayCount > 0
                ? Icons.notifications_active_rounded
                : Icons.notifications_outlined,
          ),
          if (displayCount > 0)
            Positioned(
              right: -6,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 16),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: InventoryPalette.slateDark,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  displayCount > 99 ? '99+' : '$displayCount',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: unreadCount > 0
                        ? Colors.white
                        : InventoryPalette.slateDark,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

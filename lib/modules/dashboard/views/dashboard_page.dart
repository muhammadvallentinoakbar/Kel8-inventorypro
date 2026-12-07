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

class _DashColors {
  _DashColors._();

  static const Color oceanDark = Color(0xFF0B1F2E);
  static const Color oceanMid = Color(0xFF102E42);
  static const Color oceanTeal = Color(0xFF134154);
  static const Color pageBg = Color(0xFFF4F7FA);
  static const Color surfaceTint = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE2E8F0);
  static const Color accentTeal = Color(0xFF0D9488);
}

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari InventoryPro?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _DashColors.oceanDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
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
      backgroundColor: _DashColors.pageBg,
      appBar: AppBar(
        backgroundColor: _DashColors.oceanDark,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 66,
        titleSpacing: 20,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    _DashColors.accentTeal,
                    InventoryPalette.accentEmerald,
                  ],
                ),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: _DashColors.accentTeal.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            const Flexible(
              child: Text(
                'Dashboard InventoryPro',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  letterSpacing: -0.2,
                ),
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
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: _DashColors.accentTeal,
        onRefresh: _refreshAll,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final isTablet = w >= 720;
            final isDesktop = w >= 960;
            final isTriple = w >= 1280;
            final isKpiRow = w >= 1000;
            final hPad = w >= 1280 ? 32.0 : (isTablet ? 24.0 : 16.0);

            final lowStock = Obx(
              () => _LowStockSection(
                allItems: _itemController.items.toList(),
                isLoading: _itemController.isLoading.value,
              ),
            );
            final recent = Obx(
              () => _RecentItemsSection(
                allItems: _itemController.items.toList(),
                isLoading: _itemController.isLoading.value,
              ),
            );
            final quick = _QuickActionsSection(onRefresh: _refreshAll);

            Widget bodyLayout;
            if (isTriple) {
              bodyLayout = IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: lowStock),
                    const SizedBox(width: 20),
                    Expanded(flex: 4, child: recent),
                    const SizedBox(width: 20),
                    Expanded(flex: 3, child: quick),
                  ],
                ),
              );
            } else if (isDesktop) {
              bodyLayout = IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          lowStock,
                          const SizedBox(height: 20),
                          recent,
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(flex: 4, child: quick),
                  ],
                ),
              );
            } else {
              bodyLayout = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  quick,
                  const SizedBox(height: 20),
                  lowStock,
                  const SizedBox(height: 20),
                  recent,
                ],
              );
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 24),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1800),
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
                            isWide: isTablet,
                            onAddItem: () => Get.toNamed(Routes.itemForm),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Obx(() {
                          final err =
                              _itemController.errorMessage.value ??
                              _txController.errorMessage.value;
                          if (err == null || err.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 20),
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
                          leadingIcon: Icons.analytics_outlined,
                          accentColor: _DashColors.accentTeal,
                        ),
                        const SizedBox(height: 14),
                        Obx(
                          () => _SummaryKpiGrid(
                            isWide: isKpiRow,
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
                        const SizedBox(height: 28),
                        bodyLayout,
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
    final today = DateFormat('EEEE, d MMMM y').format(DateTime.now());

    final userInfoRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_DashColors.accentTeal, InventoryPalette.accentEmerald],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _DashColors.accentTeal.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 12,
                    color: Color(0xFF99F6E4),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      today,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF99F6E4),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Halo, $displayName',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                userEmail,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 12),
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
                    color: const Color(0xFF5EEAD4),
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
        backgroundColor: Colors.white,
        foregroundColor: _DashColors.oceanDark,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(
        Icons.add_box_rounded,
        size: 20,
        color: _DashColors.accentTeal,
      ),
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
            _DashColors.oceanDark,
            _DashColors.oceanMid,
            _DashColors.oceanTeal,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: _DashColors.oceanDark.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _HeroGridPainter())),
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _DashColors.accentTeal.withValues(alpha: 0.16),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 30 : 18,
              vertical: isWide ? 26 : 18,
            ),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: userInfoRow),
                      const SizedBox(width: 20),
                      addButton,
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      userInfoRow,
                      const SizedBox(height: 16),
                      addButton,
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _HeroGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1;

    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.leadingIcon,
    this.accentColor = _DashColors.accentTeal,
  });

  final String title;
  final String subtitle;
  final IconData? leadingIcon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leadingIcon != null) ...[
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(leadingIcon, size: 17, color: accentColor),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: _DashColors.oceanDark,
                  letterSpacing: -0.2,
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
      ],
    );
  }
}

/// Wadah kartu seragam bergaya SaaS untuk semua section.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _DashColors.border),
        boxShadow: [
          BoxShadow(
            color: _DashColors.oceanDark.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: child,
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
        accentColor: _DashColors.accentTeal,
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
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: 14),
            ],
          ],
        ),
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
        border: Border.all(color: _DashColors.border),
        boxShadow: [
          BoxShadow(
            color: _DashColors.oceanDark.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: Container(
                  height: 3.5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accentColor, accentColor.withValues(alpha: 0.5)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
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
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _DashColors.surfaceTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 12,
                              color: InventoryPalette.textMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      value,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _DashColors.oceanDark,
                            letterSpacing: -0.5,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _DashColors.oceanDark,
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris barang yang dipakai bersama oleh section "Perlu Perhatian" & "Terbaru".
class _StockItemRow extends StatelessWidget {
  const _StockItemRow({
    required this.item,
    required this.imageSize,
    required this.showMinStock,
  });

  final ItemModel item;
  final double imageSize;
  final bool showMinStock;

  @override
  Widget build(BuildContext context) {
    final isLow = showMinStock ? true : item.isLowStock;

    return InkWell(
      onTap: () => Get.toNamed(Routes.itemDetail, arguments: item),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            ItemImageBox(
              imageUrl: item.imageUrl,
              localImagePath: item.localImagePath,
              width: imageSize,
              height: imageSize,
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
                      color: _DashColors.oceanDark,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isLow
                    ? const Color(0xFFFEF3C7)
                    : const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isLow
                      ? const Color(0xFFFDE68A)
                      : const Color(0xFFBBF7D0),
                ),
              ),
              child: Text(
                showMinStock
                    ? '${item.stock}/${item.minStock} ${item.unit}'
                    : '${item.stock} ${item.unit}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isLow
                      ? const Color(0xFFB45309)
                      : const Color(0xFF15803D),
                ),
              ),
            ),
          ],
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

    return _SectionCard(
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
                  leadingIcon: Icons.warning_amber_rounded,
                  accentColor: InventoryPalette.accentAmber,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(Routes.items),
                style: TextButton.styleFrom(
                  foregroundColor: _DashColors.accentTeal,
                ),
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
            Column(
              children: [
                for (var i = 0; i < lowStockItems.length; i++) ...[
                  _StockItemRow(
                    item: lowStockItems[i],
                    imageSize: 46,
                    showMinStock: true,
                  ),
                  if (i < lowStockItems.length - 1)
                    const Divider(height: 14, color: Color(0xFFF1F5F9)),
                ],
              ],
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

    return _SectionCard(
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
                  leadingIcon: Icons.inventory_2_outlined,
                  accentColor: InventoryPalette.accentIndigo,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(Routes.items),
                style: TextButton.styleFrom(
                  foregroundColor: _DashColors.accentTeal,
                ),
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
            Column(
              children: [
                for (var i = 0; i < recentItems.length; i++) ...[
                  _StockItemRow(
                    item: recentItems[i],
                    imageSize: 46,
                    showMinStock: false,
                  ),
                  if (i < recentItems.length - 1)
                    const Divider(height: 14, color: Color(0xFFF1F5F9)),
                ],
              ],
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      decoration: BoxDecoration(
        color: _DashColors.surfaceTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DashColors.border),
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
              color: _DashColors.oceanDark,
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
                backgroundColor: _DashColors.oceanDark,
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
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(
            title: 'Manajemen Barang & Stok',
            subtitle: 'Akses cepat modul inventaris dan transaksi',
            leadingIcon: Icons.grid_view_rounded,
            accentColor: _DashColors.accentTeal,
          ),
          const SizedBox(height: 16),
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
            color: _DashColors.accentTeal,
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
              color: _DashColors.oceanMid,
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
    return Container(
      decoration: BoxDecoration(
        color: _DashColors.surfaceTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _DashColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _DashColors.oceanDark,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: InventoryPalette.textMuted,
                          fontSize: 12,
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
                    color: _DashColors.oceanDark,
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
                        : _DashColors.oceanDark,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
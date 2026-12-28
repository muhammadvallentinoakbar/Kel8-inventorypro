import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/inventory_navigation_sidebar.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../items/controllers/item_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';
import '../../transactions/controllers/stock_transaction_controller.dart';
import 'widgets/dashboard_greeting_clock.dart';
import 'widgets/dashboard_recent_activities.dart';

/// Palet warna Luxury Dark Gold untuk Dashboard InventoryPro.
class _DashColors {
  _DashColors._();

  static const Color bgPrimary = Color(0xFF080809);
  static const Color sidebarBg = Color(0xFF0C0C0E);
  static const Color bgSecondary = Color(0xFF121215);
  static const Color cardBg = Color(0xFF16161A);
  static const Color cardInner = Color(0xFF101013);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFF3CE68);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA1A1AA);

  static const Color divider = Color(0xFF232328);
  static const Color emeraldStock = Color(0xFF22C55E);
  static const Color roseAlert = Color(0xFFEF4444);
  static const Color blueInfo = Color(0xFF3B82F6);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF3CE68), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

/// Halaman utama Dashboard InventoryPro dengan desain Luxury Dark Gold.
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
  SyncController? get _syncController =>
      Get.isRegistered<SyncController>() ? Get.find<SyncController>() : null;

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
      Theme(
        data: _buildLuxuryDarkTheme(context),
        child: AlertDialog(
          backgroundColor: _DashColors.bgSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: _DashColors.goldPrimary.withValues(alpha: 0.35),
            ),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.logout_rounded,
                color: _DashColors.goldHighlight,
                size: 22,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Konfirmasi Logout',
                  style: TextStyle(
                    color: _DashColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari InventoryPro?',
            style: TextStyle(color: _DashColors.textSecondary, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              style: TextButton.styleFrom(
                foregroundColor: _DashColors.textSecondary,
              ),
              child: const Text('Batal'),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: _DashColors.goldGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: _DashColors.bgPrimary,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: () => Get.back(result: true),
                child: const Text(
                  'Logout',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (shouldLogout == true) {
      await _authController.logout();
    }
  }

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _DashColors.bgPrimary,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _DashColors.goldPrimary,
        onPrimary: _DashColors.bgPrimary,
        secondary: _DashColors.goldHighlight,
        surface: _DashColors.cardBg,
        onSurface: _DashColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, viewport) {
        final screenWidth = viewport.maxWidth.isFinite
            ? viewport.maxWidth
            : MediaQuery.sizeOf(context).width;
        final showPermanentSidebar = screenWidth >= 1080;

        return Theme(
          data: _buildLuxuryDarkTheme(context),
          child: Scaffold(
            backgroundColor: _DashColors.bgPrimary,
            drawer: showPermanentSidebar
                ? null
                : Drawer(
                    width: 276,
                    backgroundColor: _DashColors.sidebarBg,
                    surfaceTintColor: Colors.transparent,
                    child: SafeArea(
                      child: Obx(
                        () => InventoryNavigationSidebar(
                          activeRoute: Routes.dashboard,
                          isDrawer: true,
                          displayName: _authController.displayName,
                          userEmail: _authController.userEmail,
                          lowStockCount: _itemController.lowStockCount,
                          unreadCount:
                              _notificationController?.unreadCount ??
                              _itemController.lowStockCount,
                          pendingSyncCount:
                              _syncController?.pendingCount.value ?? 0,
                          isOnline: _syncController?.isOnline.value ?? true,
                          onLogout: () => _confirmLogout(context),
                        ),
                      ),
                    ),
                  ),
            appBar: AppBar(
              backgroundColor: _DashColors.sidebarBg,
              foregroundColor: _DashColors.textPrimary,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              toolbarHeight: 64,
              titleSpacing: showPermanentSidebar ? 22 : 8,
              leading: showPermanentSidebar
                  ? null
                  : Builder(
                      builder: (drawerContext) => _LuxuryNavAction(
                        child: IconButton(
                          key: const ValueKey('dashboard_drawer_button'),
                          tooltip: 'Menu Navigasi',
                          onPressed: () =>
                              Scaffold.of(drawerContext).openDrawer(),
                          color: _DashColors.goldHighlight,
                          icon: const Icon(Icons.menu_rounded),
                        ),
                      ),
                    ),
              automaticallyImplyLeading: false,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(
                  height: 1,
                  color: _DashColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _DashColors.goldHighlight,
                          _DashColors.goldPrimary,
                          _DashColors.goldDeep,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _DashColors.goldHighlight.withValues(
                          alpha: 0.45,
                        ),
                        width: 0.8,
                      ),
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      size: 19,
                      color: _DashColors.bgPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Dashboard InventoryPro',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _DashColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 16.5,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (screenWidth >= 520)
                          const Text(
                            'Manajemen Stok & Operasional Gudang',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _DashColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                Obx(() {
                  final lowCount = _itemController.lowStockCount;
                  final unreadCount =
                      _notificationController?.unreadCount ?? lowCount;
                  return _LuxuryNavAction(
                    child: _NotificationBellButton(
                      lowStockCount: lowCount,
                      unreadCount: unreadCount,
                      onPressed: () => Get.toNamed(Routes.notifications),
                    ),
                  );
                }),
                const SizedBox(width: 4),
                Obx(() {
                  final isBusy =
                      _itemController.isLoading.value ||
                      _txController.isLoading.value ||
                      (_syncController?.isSyncing.value ?? false);
                  return _LuxuryNavAction(
                    child: IconButton(
                      tooltip: 'Muat Ulang Data',
                      onPressed: isBusy ? null : _refreshAll,
                      color: _DashColors.goldHighlight,
                      icon: isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _DashColors.goldHighlight,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded),
                    ),
                  );
                }),
                const SizedBox(width: 4),
                _LuxuryNavAction(
                  child: IconButton(
                    tooltip: 'Profil & Sinkronisasi',
                    onPressed: () => Get.toNamed(Routes.profile),
                    color: _DashColors.goldHighlight,
                    icon: const Icon(Icons.manage_accounts_rounded),
                  ),
                ),
                const SizedBox(width: 4),
                Obx(
                  () => _LuxuryNavAction(
                    hoverColor: _DashColors.roseAlert,
                    child: IconButton(
                      tooltip: 'Logout',
                      onPressed: _authController.isLoading.value
                          ? null
                          : () => _confirmLogout(context),
                      color: _DashColors.textSecondary,
                      icon: const Icon(Icons.logout_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showPermanentSidebar)
                  Container(
                    key: const ValueKey('dashboard_desktop_sidebar'),
                    width: 256,
                    decoration: BoxDecoration(
                      color: _DashColors.sidebarBg,
                      border: Border(
                        right: BorderSide(
                          color: _DashColors.goldPrimary.withValues(
                            alpha: 0.14,
                          ),
                        ),
                      ),
                    ),
                    child: Obx(
                      () => InventoryNavigationSidebar(
                        activeRoute: Routes.dashboard,
                        isDrawer: false,
                        displayName: _authController.displayName,
                        userEmail: _authController.userEmail,
                        lowStockCount: _itemController.lowStockCount,
                        unreadCount:
                            _notificationController?.unreadCount ??
                            _itemController.lowStockCount,
                        pendingSyncCount:
                            _syncController?.pendingCount.value ?? 0,
                        isOnline: _syncController?.isOnline.value ?? true,
                        onLogout: () => _confirmLogout(context),
                      ),
                    ),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned(
                        top: -140,
                        right: -120,
                        child: IgnorePointer(
                          child: Container(
                            width: 340,
                            height: 340,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  _DashColors.goldPrimary.withValues(
                                    alpha: 0.05,
                                  ),
                                  _DashColors.goldPrimary.withValues(
                                    alpha: 0.0,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      RefreshIndicator(
                    color: _DashColors.goldHighlight,
                    backgroundColor: _DashColors.cardBg,
                    onRefresh: _refreshAll,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final isTablet = w >= 640;
                        final isDesktop = w >= 880;
                        final isTriple = w >= 1140;
                        final isKpiRow = w >= 860;
                        final hPad = w >= 1140
                            ? 28.0
                            : (isTablet ? 22.0 : 16.0);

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
                        final recentActivities = Obx(() {
                          final activities = DashboardActivityBuilder.build(
                            activeItems: _itemController.items.toList(),
                            inactiveItems: _itemController.inactiveItems
                                .toList(),
                            transactions: _txController.transactions.toList(),
                            limit: 8,
                          );
                          final isLoading =
                              _itemController.isLoading.value ||
                              _txController.isLoading.value;
                          final err =
                              _itemController.errorMessage.value ??
                              _txController.errorMessage.value;
                          return DashboardRecentActivitiesSection(
                            activities: activities,
                            isLoading: isLoading,
                            errorMessage: err,
                            onSeeAll: () =>
                                Get.toNamed(Routes.transactionHistory),
                            onRetry: _refreshAll,
                            onTapActivity: (activity) {
                              if (activity.isStockTransaction) {
                                Get.toNamed(Routes.transactionHistory);
                              } else if (activity.relatedItem != null) {
                                Get.toNamed(
                                  Routes.itemDetail,
                                  arguments: activity.relatedItem,
                                );
                              }
                            },
                          );
                        });

                        Widget bodyLayout;
                        if (isTriple) {
                          bodyLayout = IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(flex: 4, child: lowStock),
                                const SizedBox(width: 18),
                                Expanded(flex: 4, child: recent),
                                const SizedBox(width: 18),
                                Expanded(flex: 4, child: recentActivities),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      lowStock,
                                      const SizedBox(height: 18),
                                      recent,
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(flex: 5, child: recentActivities),
                              ],
                            ),
                          );
                        } else {
                          bodyLayout = Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              lowStock,
                              const SizedBox(height: 18),
                              recent,
                              const SizedBox(height: 18),
                              recentActivities,
                            ],
                          );
                        }

                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: hPad,
                            vertical: 22,
                          ),
                          children: [
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1680,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SaasEntrance(
                                      child: Obx(
                                        () => _HeroWelcomeCard(
                                          displayName:
                                              _authController.displayName,
                                          userEmail: _authController.userEmail,
                                          categoryCount: _itemController
                                              .categories
                                              .length,
                                          isOnline:
                                              _syncController?.isOnline.value ??
                                              true,
                                          pendingSyncCount:
                                              _syncController
                                                  ?.pendingCount
                                                  .value ??
                                              0,
                                          isWide: isTablet,
                                          onAddItem: () =>
                                              Get.toNamed(Routes.itemForm),
                                        ),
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
                                        padding: const EdgeInsets.only(
                                          bottom: 18,
                                        ),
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
                                      accentColor: _DashColors.goldHighlight,
                                    ),
                                    const SizedBox(height: 14),
                                    Obx(
                                      () => _SummaryKpiGrid(
                                        isWide: isKpiRow,
                                        totalProducts:
                                            _itemController.totalProducts,
                                        totalAvailableStock:
                                            _itemController.totalAvailableStock,
                                        lowStockCount:
                                            _itemController.lowStockCount,
                                        unreadNotificationCount:
                                            _notificationController
                                                ?.unreadCount ??
                                            0,
                                        totalInToday:
                                            _txController.totalInToday,
                                        totalOutToday:
                                            _txController.totalOutToday,
                                        onOpenItems: () =>
                                            Get.toNamed(Routes.items),
                                        onOpenHistory: () => Get.toNamed(
                                          Routes.transactionHistory,
                                        ),
                                        onOpenNotifications: () =>
                                            Get.toNamed(Routes.notifications),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    SaasEntrance(
                                      delay: const Duration(milliseconds: 120),
                                      child: bodyLayout,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

/// Pembungkus tombol navbar dengan animasi hover bingkai & kilau gold halus.
class _LuxuryNavAction extends StatefulWidget {
  const _LuxuryNavAction({
    required this.child,
    this.hoverColor = _DashColors.goldPrimary,
  });

  final Widget child;
  final Color hoverColor;

  @override
  State<_LuxuryNavAction> createState() => _LuxuryNavActionState();
}

class _LuxuryNavActionState extends State<_LuxuryNavAction> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: _hovered
              ? widget.hoverColor.withValues(alpha: 0.14)
              : _DashColors.bgSecondary.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: _hovered
                ? widget.hoverColor.withValues(alpha: 0.45)
                : _DashColors.goldPrimary.withValues(alpha: 0.16),
          ),
        ),
        child: widget.child,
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _DashColors.goldHighlight,
                _DashColors.goldPrimary,
                _DashColors.goldDeep,
              ],
            ),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: _DashColors.goldHighlight.withValues(alpha: 0.45),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: _DashColors.bgPrimary,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DashboardPersonalizedGreeting(displayName: displayName),
              const SizedBox(height: 6),
              Text(
                userEmail,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _DashColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 11),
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
                              ? _DashColors.blueInfo
                              : _DashColors.emeraldStock)
                        : _DashColors.roseAlert,
                  ),
                  _StatusChip(
                    icon: Icons.category_rounded,
                    label: '$categoryCount Kategori',
                    color: _DashColors.blueInfo,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final addButton = SaasActionButton(
      onPressed: onAddItem,
      backgroundColor: _DashColors.goldPrimary,
      foregroundColor: _DashColors.bgPrimary,
      gradient: _DashColors.goldGradient,
      borderRadius: 14,
      verticalPadding: 14,
      icon: Icons.add_box_rounded,
      label: 'Tambah Barang',
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.60, 1.0],
          colors: [
            Color(0xFF0E0E11),
            _DashColors.bgSecondary,
            Color(0xFF1A160D),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.24),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Latar ilustrasi gudang modern bertonasi gelap hangat & elegan
          Positioned.fill(
            child: Opacity(
              opacity: 0.16,
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.36,
                  0.48,
                  0.16,
                  0,
                  0,
                  0.30,
                  0.44,
                  0.14,
                  0,
                  0,
                  0.20,
                  0.30,
                  0.12,
                  0,
                  0,
                  0,
                  0,
                  0,
                  1,
                  0,
                ]),
                child: Image.asset(
                  'assets/images/warehouse_bg.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    _DashColors.bgPrimary.withValues(alpha: 0.88),
                    _DashColors.bgSecondary.withValues(alpha: 0.65),
                    const Color(0xFF1E190E).withValues(alpha: 0.72),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _HeroGridPainter())),
          Positioned(
            right: -60,
            top: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _DashColors.goldPrimary.withValues(alpha: 0.18),
                    _DashColors.goldPrimary.withValues(alpha: 0.0),
                  ],
                ),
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
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const DashboardLiveClock(compact: false),
                          const SizedBox(height: 12),
                          addButton,
                        ],
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      userInfoRow,
                      const SizedBox(height: 14),
                      const DashboardLiveClock(compact: true),
                      const SizedBox(height: 12),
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
      ..color = _DashColors.goldPrimary.withValues(alpha: 0.045)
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
        color: _DashColors.bgPrimary.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.28),
        ),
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
                color: _DashColors.textPrimary,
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
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF281316),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _DashColors.roseAlert.withValues(alpha: 0.45),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFFCA5A5)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFFFEE2E2)),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: _DashColors.goldHighlight,
            ),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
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
    this.accentColor = _DashColors.goldHighlight,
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
            padding: const EdgeInsets.all(7.5),
            decoration: BoxDecoration(
              color: _DashColors.bgSecondary,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accentColor.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.14),
                  blurRadius: 8,
                ),
              ],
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
                  color: _DashColors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _DashColors.textSecondary,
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

/// Wadah kartu Luxury Dark Gold glassmorphism untuk semua section dashboard.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_DashColors.cardBg, _DashColors.bgSecondary],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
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
    final rawCards = [
      _KpiCard(
        staggerIndex: 0,
        title: 'Total Produk',
        numericValue: totalProducts,
        subtitle: 'Lihat daftar barang',
        icon: Icons.inventory_2_rounded,
        accentColor: _DashColors.goldHighlight,
        onTap: onOpenItems,
      ),
      _KpiCard(
        staggerIndex: 1,
        title: 'Total Stok Tersedia',
        numericValue: totalAvailableStock,
        subtitle: 'Akumulasi seluruh barang',
        icon: Icons.warehouse_rounded,
        accentColor: _DashColors.blueInfo,
        onTap: onOpenItems,
      ),
      _KpiCard(
        staggerIndex: 2,
        title: 'Barang Masuk Hari Ini',
        numericValue: totalInToday,
        subtitle: 'Lihat riwayat masuk',
        icon: Icons.arrow_downward_rounded,
        accentColor: _DashColors.emeraldStock,
        onTap: onOpenHistory,
      ),
      _KpiCard(
        staggerIndex: 3,
        title: 'Barang Keluar Hari Ini',
        numericValue: totalOutToday,
        subtitle: 'Lihat riwayat keluar',
        icon: Icons.arrow_upward_rounded,
        accentColor: _DashColors.roseAlert,
        onTap: onOpenHistory,
      ),
      _KpiCard(
        staggerIndex: 4,
        title: 'Stok Menipis',
        numericValue: lowStockCount,
        subtitle: unreadNotificationCount > 0
            ? '$unreadNotificationCount notifikasi belum dibaca'
            : (lowStockCount > 0 ? 'Perlu segera restock' : 'Semua aman'),
        icon: Icons.warning_amber_rounded,
        accentColor: lowStockCount > 0
            ? _DashColors.goldHighlight
            : _DashColors.emeraldStock,
        onTap: onOpenNotifications,
      ),
    ];

    final cards = List<Widget>.generate(
      rawCards.length,
      (i) => SaasEntrance(
        key: ValueKey('kpi_stagger_$i'),
        delay: Duration(milliseconds: 80 * i),
        duration: const Duration(milliseconds: 460),
        offsetY: 16,
        child: rawCards[i],
      ),
    );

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

class _KpiCard extends StatefulWidget {
  const _KpiCard({
    required this.staggerIndex,
    required this.title,
    required this.numericValue,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
  });

  final int staggerIndex;
  final String title;
  final int numericValue;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  State<_KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<_KpiCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = (_hovered || _pressed)
        ? widget.accentColor.withValues(alpha: 0.48)
        : _DashColors.goldPrimary.withValues(alpha: 0.16);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(
            0,
            _pressed ? 0 : (_hovered ? -2.5 : 0),
            0,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: (_hovered || _pressed)
                  ? [
                      Color.lerp(_DashColors.cardBg, widget.accentColor, 0.06)!,
                      _DashColors.bgSecondary,
                    ]
                  : [_DashColors.cardBg, _DashColors.bgSecondary],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: (_hovered || _pressed) ? 1.15 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: _pressed ? 0.28 : (_hovered ? 0.44 : 0.30),
                ),
                blurRadius: _pressed ? 10 : (_hovered ? 18 : 12),
                offset: Offset(0, _pressed ? 3 : (_hovered ? 8 : 5)),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: widget.onTap != null
                  ? (highlighted) {
                      if (_pressed != highlighted) {
                        setState(() => _pressed = highlighted);
                      }
                    }
                  : null,
              splashColor: widget.accentColor.withValues(alpha: 0.14),
              highlightColor: widget.accentColor.withValues(alpha: 0.06),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: Container(
                      height: 2.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            widget.accentColor,
                            widget.accentColor.withValues(alpha: 0.25),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0.80, end: 1.0),
                              duration: Duration(
                                milliseconds: 480 + widget.staggerIndex * 70,
                              ),
                              curve: Curves.easeOutBack,
                              builder: (context, scale, child) =>
                                  Transform.scale(scale: scale, child: child),
                              child: Container(
                                padding: const EdgeInsets.all(9.5),
                                decoration: BoxDecoration(
                                  color: widget.accentColor.withValues(
                                    alpha: 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: widget.accentColor.withValues(
                                      alpha: 0.28,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  widget.icon,
                                  color: widget.accentColor,
                                  size: 20,
                                ),
                              ),
                            ),
                            if (widget.onTap != null)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: (_hovered || _pressed)
                                      ? widget.accentColor.withValues(
                                          alpha: 0.16,
                                        )
                                      : _DashColors.cardInner,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: (_hovered || _pressed)
                                        ? widget.accentColor.withValues(
                                            alpha: 0.42,
                                          )
                                        : _DashColors.goldPrimary.withValues(
                                            alpha: 0.14,
                                          ),
                                  ),
                                ),
                                child: Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 11.5,
                                  color: (_hovered || _pressed)
                                      ? widget.accentColor
                                      : _DashColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _AnimatedStatNumber(
                          value: widget.numericValue,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: _DashColors.textPrimary,
                                letterSpacing: -0.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _DashColors.textPrimary,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _DashColors.textSecondary,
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
        ),
      ),
    );
  }
}

/// Widget angka statistik dengan animasi Count-Up halus dari 0 (atau dari nilai
/// sebelumnya saat data diperbarui) tepat menuju nilai asli dengan kurva easeOutCubic.
class _AnimatedStatNumber extends StatefulWidget {
  const _AnimatedStatNumber({required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  State<_AnimatedStatNumber> createState() => _AnimatedStatNumberState();
}

class _AnimatedStatNumberState extends State<_AnimatedStatNumber>
    with SingleTickerProviderStateMixin {
  static final NumberFormat _formatter = NumberFormat.decimalPattern();

  late final AnimationController _controller;
  late Animation<double> _animation;
  int _displayedValue = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _startCountUp(from: 0, to: widget.value);
  }

  @override
  void didUpdateWidget(covariant _AnimatedStatNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _startCountUp(from: _displayedValue, to: widget.value);
    }
  }

  void _startCountUp({required int from, required int to}) {
    if (from == to) {
      _displayedValue = to;
      _animation = AlwaysStoppedAnimation<double>(to.toDouble());
      return;
    }

    _animation = Tween<double>(
      begin: from.toDouble(),
      end: to.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final raw = _controller.isAnimating
            ? _animation.value.round()
            : widget.value;
        _displayedValue = raw;
        return Text(_formatter.format(raw), style: widget.style);
      },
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
    final isOut = item.stock <= 0;
    final isLow = showMinStock ? true : item.isLowStock;
    final badgeBg = isOut
        ? _DashColors.roseAlert.withValues(alpha: 0.13)
        : (isLow
              ? _DashColors.goldPrimary.withValues(alpha: 0.14)
              : _DashColors.emeraldStock.withValues(alpha: 0.13));
    final badgeBorder = isOut
        ? _DashColors.roseAlert.withValues(alpha: 0.45)
        : (isLow
              ? _DashColors.goldPrimary.withValues(alpha: 0.45)
              : _DashColors.emeraldStock.withValues(alpha: 0.42));
    final badgeText = isOut
        ? const Color(0xFFFCA5A5)
        : (isLow ? _DashColors.goldHighlight : const Color(0xFF6EE7B7));

    return InkWell(
      onTap: () => Get.toNamed(Routes.itemDetail, arguments: item),
      borderRadius: BorderRadius.circular(12),
      hoverColor: _DashColors.goldPrimary.withValues(alpha: 0.08),
      splashColor: _DashColors.goldPrimary.withValues(alpha: 0.14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Row(
          children: [
            ItemImageBox(
              imageUrl: item.imageUrl,
              localImagePath: item.localImagePath,
              width: imageSize,
              height: imageSize,
              borderRadius: 12,
              placeholderIconSize: 22,
              backgroundColor: _DashColors.cardInner,
              borderColor: _DashColors.goldPrimary.withValues(alpha: 0.22),
              placeholderIconColor: _DashColors.goldPrimary,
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
                      color: _DashColors.textPrimary,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _DashColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5.5,
              ),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: badgeBorder),
              ),
              child: Text(
                showMinStock
                    ? '${item.stock}/${item.minStock} ${item.unit}'
                    : '${item.stock} ${item.unit}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: badgeText,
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
                  subtitle:
                      'Barang dengan stok mendekati atau di bawah minimum',
                  leadingIcon: Icons.warning_amber_rounded,
                  accentColor: _DashColors.goldHighlight,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(Routes.items),
                style: TextButton.styleFrom(
                  foregroundColor: _DashColors.goldHighlight,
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
              child: Center(
                child: CircularProgressIndicator(
                  color: _DashColors.goldHighlight,
                ),
              ),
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
                    const Divider(height: 14, color: _DashColors.divider),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _RecentItemsSection extends StatelessWidget {
  const _RecentItemsSection({required this.allItems, required this.isLoading});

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
                  accentColor: _DashColors.goldPrimary,
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed(Routes.items),
                style: TextButton.styleFrom(
                  foregroundColor: _DashColors.goldHighlight,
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
              child: Center(
                child: CircularProgressIndicator(
                  color: _DashColors.goldHighlight,
                ),
              ),
            )
          else if (recentItems.isEmpty)
            _EmptyLowStockState(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada barang terbaru',
              subtitle: 'Tambahkan barang beserta fotonya untuk melihat daftar terbaru di sini.',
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
                    const Divider(height: 14, color: _DashColors.divider),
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
        color: _DashColors.bgSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _DashColors.cardInner,
              shape: BoxShape.circle,
              border: Border.all(
                color: _DashColors.goldPrimary.withValues(alpha: 0.30),
              ),
            ),
            child: Icon(icon, size: 32, color: _DashColors.goldPrimary),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _DashColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _DashColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            SaasActionButton(
              onPressed: onAction,
              backgroundColor: _DashColors.goldPrimary,
              foregroundColor: _DashColors.bgPrimary,
              gradient: _DashColors.goldGradient,
              borderRadius: 12,
              verticalPadding: 12,
              icon: Icons.add_rounded,
              label: actionLabel!,
            ),
          ],
        ],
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
        ? _DashColors.roseAlert
        : _DashColors.goldHighlight;

    return IconButton(
      tooltip: 'Notifikasi Stok Menipis',
      onPressed: onPressed,
      color: _DashColors.goldHighlight,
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
                  border: Border.all(color: _DashColors.bgPrimary, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  displayCount > 99 ? '99+' : '$displayCount',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: unreadCount > 0
                        ? _DashColors.textPrimary
                        : _DashColors.bgPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

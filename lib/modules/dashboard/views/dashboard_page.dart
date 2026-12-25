import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../items/controllers/item_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';
import '../../transactions/controllers/stock_transaction_controller.dart';

/// Palet warna Luxury Dark Gold untuk Dashboard InventoryPro.
class _DashColors {
  _DashColors._();

  static const Color bgPrimary = Color(0xFF090909);
  static const Color bgSecondary = Color(0xFF151515);
  static const Color cardBg = Color(0xFF1C1C1C);
  static const Color cardInner = Color(0xFF121212);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD76A);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);

  static const Color divider = Color(0xFF262626);
  static const Color emeraldStock = Color(0xFF22C55E);
  static const Color roseAlert = Color(0xFFF43F5E);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD76A), Color(0xFFD4AF37), Color(0xFFA67C1E)],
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
    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Scaffold(
        backgroundColor: _DashColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: _DashColors.bgPrimary,
          foregroundColor: _DashColors.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 68,
          titleSpacing: 20,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF060606), Color(0xFF101010)],
              ),
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    _DashColors.goldPrimary.withValues(alpha: 0.42),
                    _DashColors.goldHighlight.withValues(alpha: 0.52),
                    _DashColors.goldPrimary.withValues(alpha: 0.42),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.5),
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
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _DashColors.goldHighlight.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _DashColors.goldPrimary.withValues(alpha: 0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  size: 20,
                  color: _DashColors.bgPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Text(
                  'Dashboard InventoryPro',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _DashColors.textPrimary,
                    fontWeight: FontWeight.w800,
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
        body: Stack(
          children: [
            // Subtle luxury radial gold aura behind the dark dashboard canvas
            Positioned(
              top: -120,
              right: -100,
              child: IgnorePointer(
                child: Container(
                  width: 380,
                  height: 380,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _DashColors.goldPrimary.withValues(alpha: 0.08),
                        _DashColors.goldPrimary.withValues(alpha: 0.0),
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
                    padding: EdgeInsets.symmetric(
                      horizontal: hPad,
                      vertical: 24,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1800),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SaasEntrance(
                                child: Obx(
                                  () => _HeroWelcomeCard(
                                    displayName: _authController.displayName,
                                    userEmail: _authController.userEmail,
                                    categoryCount:
                                        _itemController.categories.length,
                                    isOnline:
                                        _syncController?.isOnline.value ?? true,
                                    pendingSyncCount:
                                        _syncController?.pendingCount.value ??
                                        0,
                                    isWide: isTablet,
                                    onAddItem: () =>
                                        Get.toNamed(Routes.itemForm),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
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
                                accentColor: _DashColors.goldHighlight,
                              ),
                              const SizedBox(height: 14),
                              SaasEntrance(
                                delay: const Duration(milliseconds: 70),
                                child: Obx(
                                  () => _SummaryKpiGrid(
                                    isWide: isKpiRow,
                                    totalProducts:
                                        _itemController.totalProducts,
                                    totalAvailableStock:
                                        _itemController.totalAvailableStock,
                                    lowStockCount:
                                        _itemController.lowStockCount,
                                    unreadNotificationCount:
                                        _notificationController?.unreadCount ??
                                        0,
                                    totalInToday: _txController.totalInToday,
                                    totalOutToday: _txController.totalOutToday,
                                    onOpenItems: () =>
                                        Get.toNamed(Routes.items),
                                    onOpenHistory: () => Get.toNamed(
                                      Routes.transactionHistory,
                                    ),
                                    onOpenNotifications: () =>
                                        Get.toNamed(Routes.notifications),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              SaasEntrance(
                                delay: const Duration(milliseconds: 130),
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
              : _DashColors.bgSecondary.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hovered
                ? widget.hoverColor.withValues(alpha: 0.55)
                : _DashColors.goldPrimary.withValues(alpha: 0.18),
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: widget.hoverColor.withValues(alpha: 0.18),
                    blurRadius: 10,
                  ),
                ]
              : const [],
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
    final today = DateFormat('EEEE, d MMMM y').format(DateTime.now());

    final userInfoRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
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
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: _DashColors.goldHighlight.withValues(alpha: 0.55),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: _DashColors.goldPrimary.withValues(alpha: 0.34),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w900,
              color: _DashColors.bgPrimary,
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
                    size: 12.5,
                    color: _DashColors.goldHighlight,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      today,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _DashColors.goldHighlight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.25,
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
                  color: _DashColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                userEmail,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _DashColors.textSecondary,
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
                              ? _DashColors.goldHighlight
                              : _DashColors.emeraldStock)
                        : _DashColors.roseAlert,
                  ),
                  _StatusChip(
                    icon: Icons.category_rounded,
                    label: '$categoryCount Kategori',
                    color: _DashColors.goldHighlight,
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
      borderRadius: 15,
      verticalPadding: 15,
      icon: Icons.add_box_rounded,
      label: 'Tambah Barang',
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.55, 1.0],
          colors: [
            Color(0xFF0C0C0E),
            _DashColors.bgSecondary,
            Color(0xFF211B10),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.36),
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: _DashColors.goldPrimary.withValues(alpha: 0.08),
            blurRadius: 24,
            spreadRadius: -2,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Latar ilustrasi gudang modern bertonasi gelap hangat & elegan
          Positioned.fill(
            child: Opacity(
              opacity: 0.24,
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.36, 0.48, 0.16, 0, 0,
                  0.30, 0.44, 0.14, 0, 0,
                  0.20, 0.30, 0.12, 0, 0,
                  0, 0, 0, 1, 0,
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
                          const _DashboardLiveClock(compact: false),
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
                      const _DashboardLiveClock(compact: true),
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
        border: Border.all(color: _DashColors.roseAlert.withValues(alpha: 0.45)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFFCA5A5),
          ),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _DashColors.cardBg.withValues(alpha: 0.96),
            _DashColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: _DashColors.goldPrimary.withValues(alpha: 0.04),
            blurRadius: 16,
            spreadRadius: -2,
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
        accentColor: _DashColors.goldHighlight,
        onTap: onOpenItems,
      ),
      _KpiCard(
        title: 'Total Stok Tersedia',
        value: fmt.format(totalAvailableStock),
        subtitle: 'Akumulasi seluruh barang',
        icon: Icons.warehouse_rounded,
        accentColor: _DashColors.goldPrimary,
        onTap: onOpenItems,
      ),
      _KpiCard(
        title: 'Barang Masuk Hari Ini',
        value: fmt.format(totalInToday),
        subtitle: 'Lihat riwayat masuk',
        icon: Icons.arrow_downward_rounded,
        accentColor: _DashColors.emeraldStock,
        onTap: onOpenHistory,
      ),
      _KpiCard(
        title: 'Barang Keluar Hari Ini',
        value: fmt.format(totalOutToday),
        subtitle: 'Lihat riwayat keluar',
        icon: Icons.arrow_upward_rounded,
        accentColor: _DashColors.roseAlert,
        onTap: onOpenHistory,
      ),
      _KpiCard(
        title: 'Stok Menipis',
        value: fmt.format(lowStockCount),
        subtitle: unreadNotificationCount > 0
            ? '$unreadNotificationCount notifikasi belum dibaca'
            : (lowStockCount > 0 ? 'Perlu segera restock' : 'Semua aman'),
        icon: Icons.warning_amber_rounded,
        accentColor: _DashColors.goldHighlight,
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

class _KpiCard extends StatefulWidget {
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
  State<_KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<_KpiCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final borderColor = _hovered
        ? _DashColors.goldHighlight.withValues(alpha: 0.62)
        : _DashColors.goldPrimary.withValues(alpha: 0.25);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [const Color(0xFF242118), _DashColors.bgSecondary]
                : [_DashColors.cardBg, _DashColors.bgSecondary],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: _hovered ? 1.2 : 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.60 : 0.45),
              blurRadius: _hovered ? 24 : 16,
              offset: Offset(0, _hovered ? 10 : 6),
            ),
            BoxShadow(
              color: _DashColors.goldPrimary.withValues(
                alpha: _hovered ? 0.16 : 0.05,
              ),
              blurRadius: _hovered ? 20 : 12,
              spreadRadius: -2,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            splashColor: _DashColors.goldPrimary.withValues(alpha: 0.14),
            highlightColor: _DashColors.goldPrimary.withValues(alpha: 0.06),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          widget.accentColor,
                          _DashColors.goldPrimary.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -24,
                  top: -24,
                  child: IgnorePointer(
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            _DashColors.goldPrimary.withValues(
                              alpha: _hovered ? 0.16 : 0.07,
                            ),
                            Colors.transparent,
                          ],
                        ),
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
                              color: _DashColors.cardInner,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: widget.accentColor.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: widget.accentColor.withValues(
                                    alpha: 0.14,
                                  ),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              widget.icon,
                              color: widget.accentColor,
                              size: 21,
                            ),
                          ),
                          if (widget.onTap != null)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: _hovered
                                    ? _DashColors.goldPrimary.withValues(
                                        alpha: 0.18,
                                      )
                                    : _DashColors.cardInner,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _DashColors.goldPrimary.withValues(
                                    alpha: _hovered ? 0.45 : 0.16,
                                  ),
                                ),
                              ),
                              child: Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 12,
                                color: _hovered
                                    ? _DashColors.goldHighlight
                                    : _DashColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.value,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: _DashColors.textPrimary,
                              letterSpacing: -0.5,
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
      hoverColor: _DashColors.goldPrimary.withValues(alpha: 0.08),
      splashColor: _DashColors.goldPrimary.withValues(alpha: 0.14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: [
            ItemImageBox(
              imageUrl: item.imageUrl,
              localImagePath: item.localImagePath,
              width: imageSize,
              height: imageSize,
              borderRadius: 12,
              placeholderIconSize: 22,
              backgroundColor: _DashColors.bgSecondary,
              borderColor: _DashColors.goldPrimary.withValues(alpha: 0.25),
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
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _DashColors.textSecondary,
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
                    ? const Color(0xFF2B210B)
                    : const Color(0xFF0E261A),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isLow
                      ? _DashColors.goldPrimary.withValues(alpha: 0.55)
                      : _DashColors.emeraldStock.withValues(alpha: 0.50),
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
                      ? _DashColors.goldHighlight
                      : const Color(0xFF6EE7B7),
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
            accentColor: _DashColors.goldHighlight,
          ),
          const SizedBox(height: 16),
          _ActionTile(
            icon: Icons.swap_vert_rounded,
            color: _DashColors.emeraldStock,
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
              color: _DashColors.goldHighlight,
              title: 'Notifikasi Stok Menipis',
              subtitle: subtitle,
              badgeCount: unreadCount > 0 ? unreadCount : lowCount,
              onTap: () => Get.toNamed(Routes.notifications),
            );
          }),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.history_rounded,
            color: _DashColors.goldPrimary,
            title: 'Riwayat Transaksi',
            subtitle: 'Filter IN/OUT, tanggal, dan cari SKU',
            onTap: () => Get.toNamed(Routes.transactionHistory),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.assessment_rounded,
            color: _DashColors.goldHighlight,
            title: 'Laporan InventoryPro',
            subtitle: 'Ringkasan periode, grafik stok & ekspor PDF',
            onTap: () => Get.toNamed(Routes.reports),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.list_alt_rounded,
            color: _DashColors.goldPrimary,
            title: 'Daftar Barang',
            subtitle: 'Lihat, cari SKU, dan filter kategori',
            onTap: () => Get.toNamed(Routes.items),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.add_box_outlined,
            color: _DashColors.goldHighlight,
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
              color: _DashColors.goldPrimary,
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

class _ActionTile extends StatefulWidget {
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
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: _hovered ? const Color(0xFF232018) : _DashColors.bgSecondary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered
                ? _DashColors.goldHighlight.withValues(alpha: 0.50)
                : _DashColors.goldPrimary.withValues(alpha: 0.20),
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: _DashColors.goldPrimary.withValues(alpha: 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            splashColor: _DashColors.goldPrimary.withValues(alpha: 0.14),
            highlightColor: _DashColors.goldPrimary.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _DashColors.cardInner,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: widget.color.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(widget.icon, color: widget.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                          style: const TextStyle(
                            color: _DashColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.badgeCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _DashColors.roseAlert,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.badgeCount > 99 ? '99+' : '${widget.badgeCount}',
                        style: const TextStyle(
                          color: _DashColors.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: _hovered
                        ? _DashColors.goldHighlight
                        : _DashColors.textSecondary,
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
                  border: Border.all(
                    color: _DashColors.bgPrimary,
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

/// Komponen jam digital 24 jam, hari, dan tanggal berbahasa Indonesia secara
/// real-time yang diperbarui setiap detik pada Dashboard InventoryPro.
class _DashboardLiveClock extends StatefulWidget {
  const _DashboardLiveClock({required this.compact});

  final bool compact;

  @override
  State<_DashboardLiveClock> createState() => _DashboardLiveClockState();
}

class _DashboardLiveClockState extends State<_DashboardLiveClock> {
  static const List<String> _idDays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _idMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  String _formatTime24(DateTime dt) {
    try {
      return DateFormat('HH:mm:ss', 'id_ID').format(dt);
    } catch (_) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      final ss = dt.second.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
  }

  String _formatIndonesianDay(DateTime dt) {
    try {
      return DateFormat('EEEE', 'id_ID').format(dt);
    } catch (_) {
      return _idDays[dt.weekday - 1];
    }
  }

  String _formatIndonesianDate(DateTime dt) {
    try {
      return DateFormat('d MMMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      final month = _idMonths[dt.month - 1];
      return '${dt.day} $month ${dt.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeText = _formatTime24(_now);
    final dayText = _formatIndonesianDay(_now);
    final dateText = _formatIndonesianDate(_now);

    return Container(
      key: const ValueKey('dashboard_live_clock'),
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 14 : 16,
        vertical: widget.compact ? 10 : 11,
      ),
      decoration: BoxDecoration(
        color: _DashColors.cardInner.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _DashColors.goldPrimary.withValues(alpha: 0.34),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: _DashColors.goldPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            spreadRadius: -2,
          ),
        ],
      ),
      child: widget.compact
          ? Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7.5),
                  decoration: BoxDecoration(
                    color: _DashColors.goldPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _DashColors.goldPrimary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    size: 17,
                    color: _DashColors.goldHighlight,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  timeText,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _DashColors.textPrimary,
                    letterSpacing: 1.0,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        dayText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _DashColors.goldHighlight,
                        ),
                      ),
                      Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _DashColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8.5),
                  decoration: BoxDecoration(
                    color: _DashColors.goldPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: _DashColors.goldPrimary.withValues(alpha: 0.30),
                    ),
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: _DashColors.goldHighlight,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeText,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _DashColors.textPrimary,
                        letterSpacing: 1.1,
                        height: 1.1,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          dayText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _DashColors.goldHighlight,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '•',
                            style: TextStyle(
                              fontSize: 11,
                              color: _DashColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          dateText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _DashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

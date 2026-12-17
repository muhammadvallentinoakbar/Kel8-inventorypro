import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/low_stock_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../data/services/notification_service.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../../items/controllers/item_controller.dart';
import '../controllers/notification_controller.dart';

/// Palet warna Luxury Dark Gold untuk halaman Notifikasi Stok Menipis.
class _NotifColors {
  _NotifColors._();

  static const Color bgPrimary = Color(0xFF090909);
  static const Color bgSecondary = Color(0xFF151515);
  static const Color cardBg = Color(0xFF1C1C1C);
  static const Color cardInner = Color(0xFF111111);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD978);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);

  static const Color emeraldSafe = Color(0xFF22C55E);
  static const Color emeraldText = Color(0xFF4ADE80);
  static const Color amberLow = Color(0xFFF59E0B);
  static const Color amberText = Color(0xFFFBBF24);
  static const Color roseCritical = Color(0xFFF43F5E);
  static const Color roseText = Color(0xFFFCA5A5);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD978), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

/// Halaman daftar peringatan barang dengan stok menipis (`stok <= stok_min`)
/// bertema Premium Luxury Dark Gold.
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
          ? const Color(0xFF0E291C)
          : _NotifColors.bgSecondary,
      colorText: _NotifColors.textPrimary,
    );
  }

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _NotifColors.bgPrimary,
      canvasColor: _NotifColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _NotifColors.goldPrimary,
        onPrimary: _NotifColors.bgPrimary,
        secondary: _NotifColors.goldHighlight,
        surface: _NotifColors.cardBg,
        onSurface: _NotifColors.textPrimary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _NotifColors.goldHighlight,
        selectionColor: _NotifColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: _NotifColors.goldHighlight,
      ),
    );
  }

  bool _isCriticalAlert(LowStockModel alert) {
    if (alert.isOutOfStock) return true;
    final min = alert.minStock;
    return min > 0 && alert.currentStock * 2 < min;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Scaffold(
        backgroundColor: _NotifColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: _NotifColors.bgPrimary,
          foregroundColor: _NotifColors.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 68,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF060606), Color(0xFF101010)],
              ),
            ),
          ),
          leading: _LuxuryAppBarIconButton(
            tooltip: 'Kembali',
            icon: Icons.arrow_back_rounded,
            onPressed: () => Get.back(),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    _NotifColors.goldPrimary.withValues(alpha: 0.42),
                    _NotifColors.goldHighlight.withValues(alpha: 0.55),
                    _NotifColors.goldPrimary.withValues(alpha: 0.42),
                    Colors.transparent,
                  ],
                ),
              ),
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
                      _NotifColors.goldHighlight,
                      _NotifColors.goldPrimary,
                      _NotifColors.goldDeep,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _NotifColors.goldHighlight.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _NotifColors.goldPrimary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  size: 19,
                  color: _NotifColors.bgPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifikasi Stok Menipis',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: _NotifColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _NotifColors.goldHighlight,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Obx(() {
              if (_notificationController.unreadCount == 0) {
                return const SizedBox.shrink();
              }
              return _LuxuryAppBarIconButton(
                tooltip: 'Tandai Semua Dibaca',
                icon: Icons.done_all_rounded,
                onPressed: () => _notificationController.markAllAsRead(),
              );
            }),
            Obx(() {
              final isBusy =
                  _itemController.isLoading.value ||
                  _notificationController.isLoading.value;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _LuxuryAppBarIconButton(
                  tooltip: 'Muat Ulang Data',
                  icon: Icons.refresh_rounded,
                  isLoading: isBusy,
                  onPressed: isBusy ? null : _onRefresh,
                ),
              );
            }),
          ],
        ),
        body: Stack(
          children: [
            // Subtle radial gold glow on deep black canvas
            Positioned(
              top: -120,
              right: -90,
              child: IgnorePointer(
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _NotifColors.goldPrimary.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final isWide = w >= 900;
                final columns = w >= 1040 ? 2 : 1;
                final hPad = w >= 1280 ? 32.0 : (w >= 720 ? 24.0 : 16.0);

                return RefreshIndicator(
                  color: _NotifColors.goldHighlight,
                  backgroundColor: _NotifColors.cardBg,
                  onRefresh: _onRefresh,
                  child: Obx(() {
                    final isLoadingInitial =
                        _itemController.isLoading.value &&
                        _itemController.items.isEmpty;
                    final allLowStock = _notificationController.lowStockItems;
                    final filtered =
                        _notificationController.filteredLowStockItems;

                    final totalNotif = allLowStock.length;
                    final criticalCount =
                        allLowStock.where(_isCriticalAlert).length;
                    final warningCount =
                        (totalNotif - criticalCount).clamp(0, totalNotif);
                    final unreadCount = _notificationController.unreadCount;
                    final rowCount = (filtered.length / columns).ceil();

                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 12),
                          sliver: SliverToBoxAdapter(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1800,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildPlatformNoticeBanner(),
                                    SaasEntrance(
                                      child: _NotificationStatsGrid(
                                        isWide: isWide,
                                        totalCount: totalNotif,
                                        criticalCount: criticalCount,
                                        lowWarningCount: warningCount,
                                        unreadCount: unreadCount,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    SaasEntrance(
                                      delay: const Duration(milliseconds: 60),
                                      child: _NotificationFilterPanel(
                                        searchController: _searchController,
                                        notificationController:
                                            _notificationController,
                                        itemController: _itemController,
                                        isWide: isWide,
                                        unreadCount: unreadCount,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (isLoadingInitial)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: _NotifColors.goldHighlight,
                              ),
                            ),
                          )
                        else if (allLowStock.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                hPad,
                                8,
                                hPad,
                                32,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 500,
                                  ),
                                  child: SaasEntrance(
                                    delay: const Duration(milliseconds: 90),
                                    child: _EmptyAllSafeCard(
                                      onRefresh: _onRefresh,
                                      onOpenItems: () =>
                                          Get.toNamed(Routes.items),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else if (filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                hPad,
                                8,
                                hPad,
                                32,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  child: SaasEntrance(
                                    delay: const Duration(milliseconds: 90),
                                    child: _EmptyFilterResultCard(
                                      onReset: () {
                                        _searchController.clear();
                                        _notificationController.resetFilters();
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 32),
                            sliver: SliverList.separated(
                              itemCount: rowCount,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, rowIndex) {
                                Widget buildAlertCard(LowStockModel alert) {
                                  return _LowStockCard(
                                    alert: alert,
                                    isCritical: _isCriticalAlert(alert),
                                    onOpenDetail: () async {
                                      await _notificationController.markAsRead(
                                        alert.itemId,
                                      );
                                      await Get.toNamed(
                                        Routes.itemDetail,
                                        arguments: alert.item,
                                      );
                                    },
                                    onRestockIn: () async {
                                      await _notificationController.markAsRead(
                                        alert.itemId,
                                      );
                                      await Get.toNamed(
                                        Routes.stockTransaction,
                                        arguments: {
                                          'initialType':
                                              StockTransactionType.inType,
                                          'item': alert.item,
                                        },
                                      );
                                    },
                                    onMarkRead: alert.isRead
                                        ? null
                                        : () => _notificationController
                                              .markAsRead(alert.itemId),
                                  );
                                }

                                Widget rowWidget;
                                if (columns == 1) {
                                  rowWidget = buildAlertCard(
                                    filtered[rowIndex],
                                  );
                                } else {
                                  final start = rowIndex * columns;
                                  rowWidget = IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (
                                          var col = 0;
                                          col < columns;
                                          col++
                                        ) ...[
                                          if (col > 0)
                                            const SizedBox(width: 14),
                                          Expanded(
                                            child: (start + col) < filtered.length
                                                ? buildAlertCard(
                                                    filtered[start + col],
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                }

                                return Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1800,
                                    ),
                                    child: rowWidget,
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  }),
                );
              },
            ),
          ],
        ),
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
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF261E0C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _NotifColors.goldPrimary.withValues(alpha: 0.42),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.notifications_paused_rounded,
              color: _NotifColors.goldHighlight,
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
                      color: _NotifColors.goldHighlight,
                    ),
                  ),
                  if (canRequest) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _requestPermission,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _NotifColors.bgSecondary,
                        foregroundColor: _NotifColors.goldHighlight,
                        side: BorderSide(
                          color: _NotifColors.goldPrimary.withValues(
                            alpha: 0.50,
                          ),
                        ),
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 16,
                      ),
                      label: const Text(
                        'Aktifkan Notifikasi',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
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
}

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    required this.tooltip,
    required this.icon,
    this.onPressed,
    this.isLoading = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  State<_LuxuryAppBarIconButton> createState() =>
      _LuxuryAppBarIconButtonState();
}

class _LuxuryAppBarIconButtonState extends State<_LuxuryAppBarIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: IconButton(
        tooltip: widget.tooltip,
        onPressed: widget.onPressed,
        icon: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: _hovered
                ? _NotifColors.goldPrimary.withValues(alpha: 0.16)
                : _NotifColors.bgSecondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _NotifColors.goldPrimary.withValues(
                alpha: _hovered ? 0.55 : 0.22,
              ),
            ),
          ),
          child: widget.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _NotifColors.goldHighlight,
                  ),
                )
              : Icon(widget.icon, size: 18, color: _NotifColors.goldHighlight),
        ),
      ),
    );
  }
}

class _NotificationStatsGrid extends StatelessWidget {
  const _NotificationStatsGrid({
    required this.isWide,
    required this.totalCount,
    required this.criticalCount,
    required this.lowWarningCount,
    required this.unreadCount,
  });

  final bool isWide;
  final int totalCount;
  final int criticalCount;
  final int lowWarningCount;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _NotifStatCard(
        title: 'Total Notifikasi',
        value: '$totalCount',
        icon: Icons.notifications_active_outlined,
        accentColor: _NotifColors.goldHighlight,
      ),
      _NotifStatCard(
        title: 'Stok Kritis',
        value: '$criticalCount',
        icon: Icons.error_outline_rounded,
        accentColor: _NotifColors.roseText,
      ),
      _NotifStatCard(
        title: 'Stok Menipis',
        value: '$lowWarningCount',
        icon: Icons.warning_amber_rounded,
        accentColor: _NotifColors.amberText,
      ),
      _NotifStatCard(
        title: 'Belum Dibaca',
        value: '$unreadCount',
        icon: Icons.mark_email_unread_outlined,
        accentColor: _NotifColors.goldPrimary,
      ),
    ];

    if (isWide) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: 12),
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
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }
}

class _NotifStatCard extends StatefulWidget {
  const _NotifStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;

  @override
  State<_NotifStatCard> createState() => _NotifStatCardState();
}

class _NotifStatCardState extends State<_NotifStatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [const Color(0xFF232018), _NotifColors.bgSecondary]
                : [_NotifColors.cardBg, _NotifColors.bgSecondary],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? _NotifColors.goldHighlight.withValues(alpha: 0.55)
                : _NotifColors.goldPrimary.withValues(alpha: 0.24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.44),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: _NotifColors.goldPrimary.withValues(
                alpha: _hovered ? 0.14 : 0.04,
              ),
              blurRadius: 14,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: _NotifColors.cardInner,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: widget.accentColor.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(widget.icon, size: 19, color: widget.accentColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.value,
                    style: const TextStyle(
                      color: _NotifColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _NotifColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationFilterPanel extends StatelessWidget {
  const _NotificationFilterPanel({
    required this.searchController,
    required this.notificationController,
    required this.itemController,
    required this.isWide,
    required this.unreadCount,
  });

  final TextEditingController searchController;
  final NotificationController notificationController;
  final ItemController itemController;
  final bool isWide;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final searchField = Obx(
      () => SaasFocusField(
        focusColor: _NotifColors.goldPrimary,
        borderRadius: 14,
        child: TextField(
          controller: searchController,
          onChanged: (value) =>
              notificationController.searchQuery.value = value,
          style: const TextStyle(
            color: _NotifColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: _NotifColors.goldHighlight,
          decoration: InputDecoration(
            filled: true,
            fillColor: _NotifColors.cardInner.withValues(alpha: 0.90),
            hintText: 'Cari nama barang atau SKU...',
            hintStyle: const TextStyle(color: Color(0xFF6B665D), fontSize: 13.5),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _NotifColors.goldPrimary,
            ),
            suffixIcon: notificationController.searchQuery.value.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus Pencarian',
                    onPressed: () {
                      searchController.clear();
                      notificationController.searchQuery.value = '';
                    },
                    color: _NotifColors.goldHighlight,
                    icon: const Icon(Icons.clear_rounded),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _NotifColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _NotifColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _NotifColors.goldHighlight,
                width: 1.7,
              ),
            ),
            isDense: true,
          ),
        ),
      ),
    );

    final markAllButton = unreadCount > 0
        ? OutlinedButton.icon(
            onPressed: () => notificationController.markAllAsRead(),
            style: OutlinedButton.styleFrom(
              backgroundColor: _NotifColors.cardInner,
              foregroundColor: _NotifColors.goldHighlight,
              side: BorderSide(
                color: _NotifColors.goldPrimary.withValues(alpha: 0.45),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.done_all_rounded, size: 17),
            label: const Text(
              'Tandai Semua Dibaca',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          )
        : const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _NotifColors.cardBg.withValues(alpha: 0.96),
            _NotifColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _NotifColors.goldPrimary.withValues(alpha: 0.26),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.all(isWide ? 18 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWide)
            Row(
              children: [
                Expanded(child: searchField),
                if (unreadCount > 0) ...[
                  const SizedBox(width: 14),
                  markAllButton,
                ],
              ],
            )
          else ...[
            searchField,
            if (unreadCount > 0) ...[
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerRight, child: markAllButton),
            ],
          ],
          const SizedBox(height: 12),
          Obx(() {
            final categories = itemController.categories;
            final selectedId =
                notificationController.selectedCategoryId.value;
            return SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _LuxuryCategoryPill(
                      label: 'Semua',
                      isSelected: selectedId == null,
                      onTap: () =>
                          notificationController.selectedCategoryId.value =
                              null,
                    ),
                  ),
                  ...categories.map((category) {
                    final isSelected = selectedId == category.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _LuxuryCategoryPill(
                        label: category.name,
                        isSelected: isSelected,
                        onTap: () {
                          notificationController.selectedCategoryId.value =
                              isSelected ? null : category.id;
                        },
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _LuxuryCategoryPill extends StatefulWidget {
  const _LuxuryCategoryPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_LuxuryCategoryPill> createState() => _LuxuryCategoryPillState();
}

class _LuxuryCategoryPillState extends State<_LuxuryCategoryPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: widget.isSelected ? _NotifColors.goldGradient : null,
            color: widget.isSelected
                ? null
                : (_hovered ? const Color(0xFF222019) : _NotifColors.cardInner),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected
                  ? _NotifColors.goldHighlight
                  : (_hovered
                        ? _NotifColors.goldPrimary.withValues(alpha: 0.45)
                        : _NotifColors.goldPrimary.withValues(alpha: 0.22)),
            ),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: _NotifColors.goldPrimary.withValues(alpha: 0.24),
                      blurRadius: 10,
                    ),
                  ]
                : const [],
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.isSelected
                  ? _NotifColors.bgPrimary
                  : (_hovered
                        ? _NotifColors.textPrimary
                        : _NotifColors.textSecondary),
              fontWeight: widget.isSelected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyAllSafeCard extends StatelessWidget {
  const _EmptyAllSafeCard({
    required this.onRefresh,
    required this.onOpenItems,
  });

  final VoidCallback onRefresh;
  final VoidCallback onOpenItems;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _NotifColors.cardBg.withValues(alpha: 0.96),
            _NotifColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _NotifColors.goldPrimary.withValues(alpha: 0.28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _NotifColors.cardInner,
              shape: BoxShape.circle,
              border: Border.all(
                color: _NotifColors.goldPrimary.withValues(alpha: 0.40),
              ),
              boxShadow: [
                BoxShadow(
                  color: _NotifColors.goldPrimary.withValues(alpha: 0.16),
                  blurRadius: 18,
                ),
              ],
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 46,
              color: _NotifColors.goldHighlight,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0E291C),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _NotifColors.emeraldSafe.withValues(alpha: 0.48),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 13.5,
                  color: _NotifColors.emeraldText,
                ),
                SizedBox(width: 5),
                Text(
                  'Semua Stok Aman',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _NotifColors.emeraldText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Tidak Ada Notifikasi Stok Menipis',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _NotifColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Seluruh stok barang berada dalam kondisi aman dan mencukupi batas minimum.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _NotifColors.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onRefresh,
                style: OutlinedButton.styleFrom(
                  backgroundColor: _NotifColors.bgSecondary,
                  foregroundColor: _NotifColors.goldHighlight,
                  side: BorderSide(
                    color: _NotifColors.goldPrimary.withValues(alpha: 0.48),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Muat Ulang',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              SaasActionButton(
                onPressed: onOpenItems,
                backgroundColor: _NotifColors.goldPrimary,
                foregroundColor: _NotifColors.bgPrimary,
                gradient: _NotifColors.goldGradient,
                borderRadius: 12,
                verticalPadding: 12,
                icon: Icons.inventory_2_outlined,
                label: 'Lihat Semua Barang',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyFilterResultCard extends StatelessWidget {
  const _EmptyFilterResultCard({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _NotifColors.cardBg.withValues(alpha: 0.96),
            _NotifColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _NotifColors.goldPrimary.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _NotifColors.cardInner,
              shape: BoxShape.circle,
              border: Border.all(
                color: _NotifColors.goldPrimary.withValues(alpha: 0.35),
              ),
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 40,
              color: _NotifColors.goldHighlight,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Barang tidak ditemukan',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: _NotifColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Coba ubah kata kunci pencarian atau filter kategori.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _NotifColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onReset,
            style: OutlinedButton.styleFrom(
              backgroundColor: _NotifColors.bgSecondary,
              foregroundColor: _NotifColors.goldHighlight,
              side: BorderSide(
                color: _NotifColors.goldPrimary.withValues(alpha: 0.50),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text(
              'Reset Filter',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _LowStockCard extends StatefulWidget {
  const _LowStockCard({
    required this.alert,
    required this.isCritical,
    required this.onOpenDetail,
    required this.onRestockIn,
    this.onMarkRead,
  });

  final LowStockModel alert;
  final bool isCritical;
  final VoidCallback onOpenDetail;
  final VoidCallback onRestockIn;
  final VoidCallback? onMarkRead;

  @override
  State<_LowStockCard> createState() => _LowStockCardState();
}

class _LowStockCardState extends State<_LowStockCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final item = alert.item;
    final isOutOfStock = alert.isOutOfStock;
    final isCritical = widget.isCritical;
    final isSafe = !item.isLowStock;

    final Color urgencyColor;
    final Color urgencyBorder;
    final Color urgencyBg;
    final String urgencyLabel;

    if (isSafe) {
      urgencyColor = _NotifColors.emeraldText;
      urgencyBorder = _NotifColors.emeraldSafe;
      urgencyBg = const Color(0xFF0E291C);
      urgencyLabel = 'Stok Aman';
    } else if (isCritical) {
      urgencyColor = _NotifColors.roseText;
      urgencyBorder = _NotifColors.roseCritical;
      urgencyBg = const Color(0xFF281316);
      urgencyLabel = isOutOfStock ? 'Stok Kritis • Habis' : 'Stok Kritis';
    } else {
      urgencyColor = _NotifColors.amberText;
      urgencyBorder = _NotifColors.amberLow;
      urgencyBg = const Color(0xFF2B1F08);
      urgencyLabel = 'Stok Menipis';
    }

    final ratio = item.minStock <= 0
        ? (item.stock > 0 ? 1.0 : 0.0)
        : (item.stock / item.minStock).clamp(0.0, 1.0);
    final ratioPercent = (ratio * 100).round();
    final notifiedLabel = alert.notifiedAt != null
        ? DateFormat('dd MMM yyyy, HH:mm').format(alert.notifiedAt!.toLocal())
        : 'Aktif saat ini';
    final hasRack =
        item.rackLocation != null && item.rackLocation!.trim().isNotEmpty;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2.5 : 0, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [const Color(0xFF232018), _NotifColors.bgSecondary]
                : [_NotifColors.cardBg, _NotifColors.bgSecondary],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: !alert.isRead
                ? (_hovered
                      ? _NotifColors.goldHighlight
                      : _NotifColors.goldPrimary.withValues(alpha: 0.55))
                : (_hovered
                      ? _NotifColors.goldHighlight.withValues(alpha: 0.50)
                      : _NotifColors.goldPrimary.withValues(alpha: 0.22)),
            width: !alert.isRead ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.56 : 0.44),
              blurRadius: _hovered ? 22 : 14,
              offset: Offset(0, _hovered ? 10 : 5),
            ),
            BoxShadow(
              color: _NotifColors.goldPrimary.withValues(
                alpha: !alert.isRead ? 0.10 : 0.04,
              ),
              blurRadius: 14,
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
                  width: 68,
                  height: 68,
                  borderRadius: 13,
                  placeholderIconSize: 28,
                  backgroundColor: _NotifColors.cardInner,
                  borderColor: _NotifColors.goldPrimary.withValues(alpha: 0.30),
                  placeholderIconColor: _NotifColors.goldPrimary,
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
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: _NotifColors.textPrimary,
                                letterSpacing: -0.2,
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
                              color: urgencyBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: urgencyBorder.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Text(
                              urgencyLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: urgencyColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'SKU: ${item.sku}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _NotifColors.goldHighlight,
                            ),
                          ),
                          Text(
                            'Kategori: ${item.categoryName ?? 'Tanpa Kategori'} • Satuan: ${item.unit}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _NotifColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (hasRack)
                            _MetaTag(
                              icon: Icons.shelves,
                              label: item.rackLocation!,
                              color: _NotifColors.textSecondary,
                            ),
                          _MetaTag(
                            icon: Icons.schedule_rounded,
                            label: notifiedLabel,
                            color: _NotifColors.textSecondary,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: !alert.isRead
                                  ? const Color(0xFF28200D)
                                  : _NotifColors.cardInner,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _NotifColors.goldPrimary.withValues(
                                  alpha: !alert.isRead ? 0.50 : 0.18,
                                ),
                              ),
                            ),
                            child: Text(
                              !alert.isRead ? 'Belum Dibaca' : 'Sudah Dibaca',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: !alert.isRead
                                    ? _NotifColors.goldHighlight
                                    : _NotifColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _NotifColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _NotifColors.goldPrimary.withValues(alpha: 0.20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MetricColumn(
                          label: 'Stok Saat Ini',
                          value: '${item.stock} ${item.unit}',
                          valueColor: urgencyColor,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: const Color(0xFF262626),
                      ),
                      Expanded(
                        child: _MetricColumn(
                          label: 'Batas Minimum',
                          value: '${item.minStock} ${item.unit}',
                          valueColor: _NotifColors.textPrimary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: const Color(0xFF262626),
                      ),
                      Expanded(
                        child: _MetricColumn(
                          label: 'Selisih Kurang',
                          value: alert.shortage > 0
                              ? '${alert.shortage} ${item.unit}'
                              : '0 ${item.unit}',
                          valueColor: _NotifColors.roseText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Rasio Stok vs Minimum',
                        style: TextStyle(
                          fontSize: 11,
                          color: _NotifColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '$ratioPercent%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: urgencyColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Container(
                      height: 6,
                      color: const Color(0xFF262626),
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        widthFactor: ratio,
                        child: Container(
                          decoration: BoxDecoration(
                            color: urgencyBorder,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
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
                if (widget.onMarkRead != null)
                  TextButton.icon(
                    onPressed: widget.onMarkRead,
                    style: TextButton.styleFrom(
                      foregroundColor: _NotifColors.goldHighlight,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 17),
                    label: const Text(
                      'Tandai Dibaca',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: widget.onOpenDetail,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: _NotifColors.bgSecondary,
                    foregroundColor: _NotifColors.goldHighlight,
                    side: BorderSide(
                      color: _NotifColors.goldPrimary.withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text(
                    'Detail Barang',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                SaasActionButton(
                  onPressed: widget.onRestockIn,
                  backgroundColor: _NotifColors.goldPrimary,
                  foregroundColor: _NotifColors.bgPrimary,
                  gradient: _NotifColors.goldGradient,
                  borderRadius: 11,
                  verticalPadding: 11,
                  icon: Icons.arrow_downward_rounded,
                  label: 'Stok Masuk',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _NotifColors.cardInner,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _NotifColors.goldPrimary.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: _NotifColors.goldPrimary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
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
              color: _NotifColors.textSecondary,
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

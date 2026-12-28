import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/sync_models.dart';
import '../../../data/services/notification_service.dart';
import '../../../widgets/luxury_toast.dart';
import '../../../widgets/saas_motion.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';

/// Palet warna dinamis untuk halaman Profil & Pengaturan InventoryPro.
class _ProfileColors {
  _ProfileColors._();

  static AppThemeTokens get _t => AppThemeTokens.current;

  static Color get bgPrimary => _t.bgPrimary;
  static Color get sidebarBg => _t.sidebarBg;
  static Color get bgSecondary => _t.bgSecondary;
  static Color get cardBg => _t.cardBg;
  static Color get cardInner => _t.cardInner;

  static Color get goldPrimary => _t.accentPrimary;
  static Color get goldHighlight => _t.accentHighlight;
  static Color get goldDeep => _t.accentDeep;

  static Color get textPrimary => _t.textPrimary;
  static Color get textSecondary => _t.textSecondary;
  static Color get textOnAccent => _t.textOnAccent;

  static Color get emeraldSafe => _t.emeraldSafe;
  static Color get emeraldText => _t.emeraldText;
  static Color get amberLow => _t.amberLow;
  static Color get amberText => _t.amberText;
  static Color get roseCritical => _t.roseCritical;
  static Color get roseText => _t.roseText;

  static LinearGradient get goldGradient => _t.accentGradient;
}

enum _ProfileSection {
  all('Semua', 'Semua Bagian', Icons.dashboard_customize_outlined),
  account('Profil', 'Profil & Akun', Icons.person_outline_rounded),
  sync('Sinkronisasi', 'Sinkronisasi Data', Icons.sync_rounded),
  notifications(
    'Notifikasi',
    'Pengaturan Notifikasi',
    Icons.notifications_none_rounded,
  ),
  appearance('Tampilan', 'Pengaturan Tampilan', Icons.palette_outlined),
  security('Keamanan', 'Keamanan & Sesi', Icons.shield_outlined),
  about('Aplikasi', 'Informasi Aplikasi', Icons.info_outline_rounded);

  const _ProfileSection(this.shortLabel, this.label, this.icon);

  final String shortLabel;
  final String label;
  final IconData icon;
}

/// Halaman **Profil & Pengaturan** InventoryPro bertema Premium Luxury Dark Gold.
///
/// Menampilkan profil akun pengguna, informasi pribadi dari Supabase Auth,
/// status sinkronisasi SQLite–Supabase beserta catatan konflik, pengaturan
/// notifikasi perangkat & stok menipis, preferensi tampilan, keamanan sesi &
/// logout, serta informasi aplikasi InventoryPro.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  AuthController get _authController => Get.find<AuthController>();
  SyncController get _syncController => Get.find<SyncController>();

  _ProfileSection _selectedSection = _ProfileSection.all;
  bool _isRequestingNotifPerm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncController.refreshPendingStatus();
      if (Get.isRegistered<NotificationService>()) {
        Get.find<NotificationService>().refreshPlatformStatus();
      }
    });
  }

  Future<void> _requestDeviceNotifications() async {
    if (_isRequestingNotifPerm || !Get.isRegistered<NotificationService>()) {
      return;
    }
    setState(() => _isRequestingNotifPerm = true);
    try {
      final service = Get.find<NotificationService>();
      final granted = await service.requestPermissionFromUserAction();
      if (!mounted) return;
      LuxuryToast.show(
        title: granted ? 'Notifikasi Diaktifkan' : 'Izin Notifikasi Belum Aktif',
        message: granted
            ? 'Notifikasi perangkat untuk peringatan stok menipis telah diaktifkan.'
            : (service.platformLimitationMessage.value ??
                  'Izin notifikasi belum aktif. Peringatan tetap tampil di dalam aplikasi.'),
        type: granted ? LuxuryToastType.success : LuxuryToastType.info,
      );
    } finally {
      if (mounted) {
        setState(() => _isRequestingNotifPerm = false);
      }
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: _ProfileColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: _ProfileColors.goldPrimary.withValues(alpha: 0.3),
          ),
        ),
        title: Row(
          children: [
            Icon(
              Icons.logout_rounded,
              color: _ProfileColors.roseText,
              size: 23,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Konfirmasi Logout',
                style: TextStyle(
                  color: _ProfileColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin keluar dari InventoryPro? '
          'Data lokal yang belum disinkronkan tetap tersimpan di perangkat untuk akun ini.',
          style: TextStyle(
            color: _ProfileColors.textSecondary,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _ProfileColors.textSecondary,
              side: BorderSide(
                color: _ProfileColors.goldPrimary.withValues(alpha: 0.28),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _ProfileColors.roseCritical,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Get.back(result: true),
            child: const Text(
              'Logout',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authController.logout();
    }
  }

  bool _shouldShow(_ProfileSection section) =>
      _selectedSection == _ProfileSection.all || _selectedSection == section;

  @override
  Widget build(BuildContext context) {
    return AppThemeBuilder(
      builder: (context, tokens) => Scaffold(
        backgroundColor: tokens.bgPrimary,
        appBar: AppBar(
          backgroundColor: tokens.sidebarBg,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: 68,
          flexibleSpace: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tokens.sidebarBg, tokens.bgSecondary],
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
                    _ProfileColors.goldPrimary.withValues(alpha: 0.42),
                    _ProfileColors.goldHighlight.withValues(alpha: 0.55),
                    _ProfileColors.goldPrimary.withValues(alpha: 0.42),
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
                  gradient: _ProfileColors.goldGradient,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _ProfileColors.goldHighlight.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _ProfileColors.goldPrimary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.manage_accounts_rounded,
                  size: 19,
                  color: _ProfileColors.textOnAccent,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profil & Pengaturan',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: _ProfileColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _ProfileColors.goldHighlight,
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
              final isBusy = _syncController.isSyncing.value;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _LuxuryAppBarIconButton(
                  tooltip: 'Segarkan Status',
                  icon: Icons.refresh_rounded,
                  isLoading: isBusy,
                  onPressed: isBusy
                      ? null
                      : () => _syncController.refreshPendingStatus(),
                ),
              );
            }),
          ],
        ),
        body: Stack(
          children: [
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
                        _ProfileColors.goldPrimary.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -140,
              left: -100,
              child: IgnorePointer(
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _ProfileColors.goldDeep.withValues(alpha: 0.07),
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
                final h = constraints.maxHeight;
                final isDesktop = w >= 960;
                final isWideDesktop = w >= 1240;
                final hPad = w >= 1280 ? 28.0 : (w >= 720 ? 24.0 : 16.0);

                if (isDesktop) {
                  return SizedBox(
                    width: w,
                    height: h,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 280,
                          decoration: BoxDecoration(
                            color: _ProfileColors.sidebarBg,
                            border: Border(
                              right: BorderSide(
                                color: _ProfileColors.goldPrimary.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                            ),
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(18),
                            child: SaasEntrance(
                              delay: const Duration(milliseconds: 35),
                              child: _DesktopSidebarNav(
                                selected: _selectedSection,
                                onChanged: (section) => setState(
                                  () => _selectedSection = section,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            color: _ProfileColors.goldHighlight,
                            backgroundColor: _ProfileColors.cardBg,
                            onRefresh: _syncController.refreshPendingStatus,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.all(hPad),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: (h - (hPad * 2)).clamp(
                                    0.0,
                                    double.infinity,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    SaasEntrance(
                                      delay: const Duration(milliseconds: 20),
                                      child: _PageHeroHeader(
                                        onNavigateDashboard: () =>
                                            Get.offAllNamed(Routes.dashboard),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    _buildMainContent(
                                      useTwoColumnGrid: isWideDesktop &&
                                          _selectedSection ==
                                              _ProfileSection.all,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  color: _ProfileColors.goldHighlight,
                  backgroundColor: _ProfileColors.cardBg,
                  onRefresh: _syncController.refreshPendingStatus,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: hPad,
                      vertical: 18,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (h - 36).clamp(0.0, double.infinity),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SaasEntrance(
                            delay: const Duration(milliseconds: 20),
                            child: _PageHeroHeader(
                              onNavigateDashboard: () =>
                                  Get.offAllNamed(Routes.dashboard),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SaasEntrance(
                            delay: const Duration(milliseconds: 45),
                            child: _MobileCategoryTabs(
                              selected: _selectedSection,
                              onChanged: (section) => setState(
                                () => _selectedSection = section,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildMainContent(useTwoColumnGrid: false),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent({required bool useTwoColumnGrid}) {
    final accountCard = SaasEntrance(
      delay: const Duration(milliseconds: 60),
      child: Obx(
        () => _AccountCard(
          user: _authController.currentUser.value,
          displayName: _authController.displayName,
          email: _authController.userEmail,
          userId: _authController.currentUser.value?.id ?? '-',
          isOnline: _syncController.isOnline.value,
        ),
      ),
    );

    final syncCard = SaasEntrance(
      delay: const Duration(milliseconds: 90),
      child: Obx(
        () => _SyncStatusCard(
          isOnline: _syncController.isOnline.value,
          isSyncing: _syncController.isSyncing.value,
          phase: _syncController.phase.value,
          lastSyncAt: _syncController.lastSyncAt.value,
          pendingTotal: _syncController.pendingCount.value,
          pendingCategories: _syncController.pendingCategoriesCount.value,
          pendingItems: _syncController.pendingItemsCount.value,
          pendingTransactions: _syncController.pendingTransactionsCount.value,
          pendingPhotos: _syncController.pendingPhotosCount.value,
          lastSuccessCount: _syncController.lastSuccessCount.value,
          lastFailedCount: _syncController.lastFailedCount.value,
          lastPulledCount: _syncController.lastPulledCount.value,
          lastErrorMessage: _syncController.lastErrorMessage.value,
          onSyncNow: () => _syncController.syncNow(silent: false),
        ),
      ),
    );

    final conflictsCard = Obx(() {
      final conflicts = _syncController.conflicts;
      if (conflicts.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: _ConflictsCard(
          conflicts: conflicts.toList(),
          onResolve: _syncController.markConflictResolved,
          onClearResolved: _syncController.clearResolvedConflicts,
        ),
      );
    });

    final notificationsCard = SaasEntrance(
      delay: const Duration(milliseconds: 120),
      child: _NotificationSettingsCard(
        isRequestingPermission: _isRequestingNotifPerm,
        onRequestDevicePermission: _requestDeviceNotifications,
        onOpenNotifications: () => Get.toNamed(Routes.notifications),
        onOpenReports: () => Get.toNamed(Routes.reports),
      ),
    );

    const appearanceCard = SaasEntrance(
      delay: Duration(milliseconds: 145),
      child: _AppearanceSettingsCard(),
    );

    final securityCard = SaasEntrance(
      delay: const Duration(milliseconds: 170),
      child: Obx(
        () => _SecuritySessionCard(
          user: _authController.currentUser.value,
          pendingCount: _syncController.pendingCount.value,
          isLoggingOut: _authController.isLoading.value,
          onLogout: _confirmLogout,
        ),
      ),
    );

    const aboutCard = SaasEntrance(
      delay: Duration(milliseconds: 190),
      child: _AppInfoCard(),
    );

    if (useTwoColumnGrid) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                accountCard,
                const SizedBox(height: 16),
                notificationsCard,
                const SizedBox(height: 16),
                appearanceCard,
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                syncCard,
                conflictsCard,
                const SizedBox(height: 16),
                securityCard,
                const SizedBox(height: 16),
                aboutCard,
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_shouldShow(_ProfileSection.account)) ...[
          accountCard,
          const SizedBox(height: 16),
        ],
        if (_shouldShow(_ProfileSection.sync)) ...[
          syncCard,
          conflictsCard,
          const SizedBox(height: 16),
        ],
        if (_shouldShow(_ProfileSection.notifications)) ...[
          notificationsCard,
          const SizedBox(height: 16),
        ],
        if (_shouldShow(_ProfileSection.appearance)) ...[
          appearanceCard,
          const SizedBox(height: 16),
        ],
        if (_shouldShow(_ProfileSection.security)) ...[
          securityCard,
          const SizedBox(height: 16),
        ],
        if (_shouldShow(_ProfileSection.about)) aboutCard,
      ],
    );
  }
}

class _PageHeroHeader extends StatelessWidget {
  const _PageHeroHeader({required this.onNavigateDashboard});

  final VoidCallback onNavigateDashboard;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ProfileColors.cardBg.withValues(alpha: 0.96),
            _ProfileColors.bgSecondary.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _ProfileColors.goldPrimary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _ProfileColors.goldPrimary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _ProfileColors.goldPrimary.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(
              Icons.admin_panel_settings_outlined,
              color: _ProfileColors.goldHighlight,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: onNavigateDashboard,
                      child: Text(
                        'Dashboard',
                        style: TextStyle(
                          color: _ProfileColors.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        text: '/  ',
                        style: TextStyle(
                          color: _ProfileColors.textSecondary,
                          fontSize: 11.5,
                        ),
                        children: [
                          TextSpan(
                            text: 'Profil & Pengaturan Akun',
                            style: TextStyle(
                              color: _ProfileColors.goldHighlight,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Pusat Akun, Sinkronisasi & Preferensi',
                  style: TextStyle(
                    color: _ProfileColors.textPrimary,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Kelola identitas akun, pantau sinkronisasi SQLite–Supabase, notifikasi stok menipis, dan keamanan sesi Anda.',
                  style: TextStyle(
                    color: _ProfileColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopSidebarNav extends StatelessWidget {
  const _DesktopSidebarNav({
    required this.selected,
    required this.onChanged,
  });

  final _ProfileSection selected;
  final ValueChanged<_ProfileSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(
              'KATEGORI PENGATURAN',
              style: TextStyle(
                color: _ProfileColors.goldHighlight,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(height: 6),
          for (final section in _ProfileSection.values) ...[
            _SidebarNavItem(
              section: section,
              isSelected: selected == section,
              onTap: () => onChanged(section),
            ),
            if (section != _ProfileSection.values.last)
              const SizedBox(height: 4),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _ProfileColors.cardInner,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _ProfileColors.goldPrimary.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.palette_outlined,
                  size: 16,
                  color: _ProfileColors.goldHighlight,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tema Aktif',
                        style: TextStyle(
                          color: _ProfileColors.textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                      Text(
                        'Luxury Dark Gold',
                        style: TextStyle(
                          color: _ProfileColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.section,
    required this.isSelected,
    required this.onTap,
  });

  final _ProfileSection section;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              gradient: active
                  ? LinearGradient(
                      colors: [
                        _ProfileColors.goldPrimary.withValues(alpha: 0.22),
                        _ProfileColors.goldPrimary.withValues(alpha: 0.08),
                      ],
                    )
                  : null,
              color: active
                  ? null
                  : (_hovered
                        ? _ProfileColors.cardInner.withValues(alpha: 0.85)
                        : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active
                    ? _ProfileColors.goldPrimary.withValues(alpha: 0.48)
                    : (_hovered
                          ? _ProfileColors.goldPrimary.withValues(alpha: 0.2)
                          : Colors.transparent),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.section.icon,
                  size: 18,
                  color: active
                      ? _ProfileColors.goldHighlight
                      : _ProfileColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.section.label,
                    style: TextStyle(
                      color: active
                          ? _ProfileColors.textPrimary
                          : _ProfileColors.textSecondary,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (active)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _ProfileColors.goldHighlight,
                      shape: BoxShape.circle,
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

class _MobileCategoryTabs extends StatelessWidget {
  const _MobileCategoryTabs({
    required this.selected,
    required this.onChanged,
  });

  final _ProfileSection selected;
  final ValueChanged<_ProfileSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _ProfileSection.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final section = _ProfileSection.values[index];
          final active = selected == section;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onChanged(section),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: active ? _ProfileColors.goldGradient : null,
                  color: active ? null : _ProfileColors.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active
                        ? _ProfileColors.goldHighlight
                        : _ProfileColors.goldPrimary.withValues(alpha: 0.24),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      section.icon,
                      size: 15,
                      color: active
                          ? _ProfileColors.bgPrimary
                          : _ProfileColors.goldHighlight,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      section.shortLabel,
                      style: TextStyle(
                        color: active
                            ? _ProfileColors.bgPrimary
                            : _ProfileColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.user,
    required this.displayName,
    required this.email,
    required this.userId,
    required this.isOnline,
  });

  final User? user;
  final String displayName;
  final String email;
  final String userId;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'U';

    final avatarUrl = user?.userMetadata?['avatar_url']?.toString().trim();
    final hasAvatar =
        avatarUrl != null &&
        avatarUrl.isNotEmpty &&
        (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://'));

    final rawRole =
        user?.appMetadata['role']?.toString().trim() ??
        user?.userMetadata?['role']?.toString().trim();
    final roleLabel = (rawRole != null && rawRole.isNotEmpty)
        ? rawRole
        : 'Pengguna Terdaftar';

    final rawPhone = user?.phone?.trim();
    final phoneLabel = (rawPhone != null && rawPhone.isNotEmpty)
        ? rawPhone
        : 'Belum diatur';

    final rawUsername = user?.userMetadata?['username']?.toString().trim();
    final usernameLabel = (rawUsername != null && rawUsername.isNotEmpty)
        ? '@$rawUsername'
        : 'Belum diatur';

    final joinedDate = user != null ? DateTime.tryParse(user!.createdAt) : null;
    final joinedLabel = joinedDate != null
        ? DateFormat('dd MMM yyyy', 'id_ID').format(joinedDate.toLocal())
        : 'Belum tersedia';

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _ProfileColors.goldHighlight,
                          _ProfileColors.goldPrimary,
                          _ProfileColors.goldDeep,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _ProfileColors.goldPrimary.withValues(
                            alpha: 0.3,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: hasAvatar
                          ? Image.network(
                              avatarUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  _InitialAvatarFallback(initial: initial),
                            )
                          : _InitialAvatarFallback(initial: initial),
                    ),
                  ),
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: isOnline
                            ? _ProfileColors.emeraldSafe
                            : _ProfileColors.roseCritical,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _ProfileColors.cardBg,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        color: _ProfileColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _ProfileColors.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _PillBadge(
                          icon: isOnline
                              ? Icons.wifi_rounded
                              : Icons.wifi_off_rounded,
                          label: isOnline ? 'Online' : 'Offline',
                          color: isOnline
                              ? _ProfileColors.emeraldText
                              : _ProfileColors.roseText,
                        ),
                        _PillBadge(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'Akun Aktif',
                          color: _ProfileColors.emeraldText,
                        ),
                        _PillBadge(
                          icon: Icons.verified_user_outlined,
                          label: 'ID: ${_shortenId(userId)}',
                          color: _ProfileColors.goldHighlight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _ProfileColors.goldPrimary.withValues(alpha: 0.35),
                  _ProfileColors.goldPrimary.withValues(alpha: 0.04),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Informasi Pribadi',
            style: TextStyle(
              color: _ProfileColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, c) {
              final twoCols = c.maxWidth >= 520;
              final items = [
                _AccountFieldData(
                  icon: Icons.badge_outlined,
                  label: 'Role Pengguna',
                  value: roleLabel,
                ),
                _AccountFieldData(
                  icon: Icons.alternate_email_rounded,
                  label: 'Username',
                  value: usernameLabel,
                ),
                _AccountFieldData(
                  icon: Icons.phone_outlined,
                  label: 'Nomor Telepon',
                  value: phoneLabel,
                ),
                _AccountFieldData(
                  icon: Icons.calendar_today_outlined,
                  label: 'Tanggal Bergabung',
                  value: joinedLabel,
                ),
              ];

              if (!twoCols) {
                return Column(
                  children: [
                    for (int i = 0; i < items.length; i++) ...[
                      _AccountDetailTile(data: items[i]),
                      if (i < items.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              }

              return Wrap(
                spacing: 12,
                runSpacing: 10,
                children: items
                    .map(
                      (item) => SizedBox(
                        width: (c.maxWidth - 12) / 2,
                        child: _AccountDetailTile(data: item),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  static String _shortenId(String id) {
    if (id.length <= 10) return id;
    return '${id.substring(0, 8)}...';
  }
}

class _InitialAvatarFallback extends StatelessWidget {
  const _InitialAvatarFallback({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _ProfileColors.cardInner,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: _ProfileColors.goldHighlight,
        ),
      ),
    );
  }
}

class _AccountFieldData {
  const _AccountFieldData({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _AccountDetailTile extends StatelessWidget {
  const _AccountDetailTile({required this.data});

  final _AccountFieldData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: _ProfileColors.cardInner,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: _ProfileColors.goldPrimary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: _ProfileColors.goldPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              data.icon,
              size: 16,
              color: _ProfileColors.goldHighlight,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.label,
                  style: TextStyle(
                    color: _ProfileColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ProfileColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncStatusCard extends StatelessWidget {
  const _SyncStatusCard({
    required this.isOnline,
    required this.isSyncing,
    required this.phase,
    required this.lastSyncAt,
    required this.pendingTotal,
    required this.pendingCategories,
    required this.pendingItems,
    required this.pendingTransactions,
    required this.pendingPhotos,
    required this.lastSuccessCount,
    required this.lastFailedCount,
    required this.lastPulledCount,
    required this.lastErrorMessage,
    required this.onSyncNow,
  });

  final bool isOnline;
  final bool isSyncing;
  final SyncStatePhase phase;
  final DateTime? lastSyncAt;
  final int pendingTotal;
  final int pendingCategories;
  final int pendingItems;
  final int pendingTransactions;
  final int pendingPhotos;
  final int lastSuccessCount;
  final int lastFailedCount;
  final int lastPulledCount;
  final String? lastErrorMessage;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    final lastSyncText = lastSyncAt == null
        ? 'Belum pernah sinkronisasi'
        : DateFormat(
            'dd MMM yyyy, HH:mm:ss',
            'id_ID',
          ).format(lastSyncAt!.toLocal());

    final statusColor = switch (phase) {
      SyncStatePhase.success => _ProfileColors.emeraldText,
      SyncStatePhase.syncing => _ProfileColors.goldHighlight,
      SyncStatePhase.partialError => _ProfileColors.amberText,
      SyncStatePhase.error ||
      SyncStatePhase.offline => _ProfileColors.roseText,
      SyncStatePhase.idle => _ProfileColors.textSecondary,
    };

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _ProfileColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _ProfileColors.goldPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.cloud_sync_outlined,
                  color: _ProfileColors.goldHighlight,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sinkronisasi SQLite & Supabase',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _ProfileColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Perubahan disimpan di SQLite terlebih dahulu dan disinkronkan saat online',
                      style: TextStyle(
                        fontSize: 12,
                        color: _ProfileColors.textSecondary,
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
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.38),
                  ),
                ),
                child: Text(
                  phase.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _ProfileColors.cardInner,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _ProfileColors.goldPrimary.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoMetricRow(
                  icon: Icons.schedule_rounded,
                  label: 'Sinkronisasi Terakhir',
                  value: lastSyncText,
                ),
                Divider(
                  height: 20,
                  color: _ProfileColors.goldPrimary.withValues(alpha: 0.14),
                ),
                _InfoMetricRow(
                  icon: Icons.hourglass_top_rounded,
                  label: 'Menunggu Sinkronisasi (synced = 0)',
                  value: '$pendingTotal data',
                  valueColor: pendingTotal > 0
                      ? _ProfileColors.amberText
                      : _ProfileColors.emeraldText,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniCountChip(label: 'Kategori: $pendingCategories'),
                    _MiniCountChip(label: 'Barang: $pendingItems'),
                    _MiniCountChip(label: 'Transaksi: $pendingTransactions'),
                    _MiniCountChip(label: 'Foto Lokal: $pendingPhotos'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Berhasil Kirim',
                  value: '$lastSuccessCount',
                  color: _ProfileColors.emeraldText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Gagal Kirim',
                  value: '$lastFailedCount',
                  color: _ProfileColors.roseText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Diperbarui Cloud',
                  value: '$lastPulledCount',
                  color: _ProfileColors.goldHighlight,
                ),
              ),
            ],
          ),
          if (lastErrorMessage != null && lastErrorMessage!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _ProfileColors.roseCritical.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _ProfileColors.roseCritical.withValues(alpha: 0.36),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: _ProfileColors.roseText,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lastErrorMessage!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: _ProfileColors.roseText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          _GoldGradientButton(
            onPressed: isSyncing ? null : onSyncNow,
            isLoading: isSyncing,
            icon: Icons.sync_rounded,
            label: isSyncing
                ? 'Sedang Menyinkronkan...'
                : 'Sinkronisasi Sekarang',
          ),
          if (!isOnline) ...[
            const SizedBox(height: 10),
            Text(
              'Perangkat sedang offline. Perubahan baru tetap aman di SQLite dan akan dikirim otomatis saat koneksi kembali.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: _ProfileColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoMetricRow extends StatelessWidget {
  const _InfoMetricRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: _ProfileColors.goldHighlight),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: _ProfileColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: valueColor ?? _ProfileColors.textPrimary,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniCountChip extends StatelessWidget {
  const _MiniCountChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _ProfileColors.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _ProfileColors.goldPrimary.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: _ProfileColors.textSecondary,
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: _ProfileColors.cardInner,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _ProfileColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConflictsCard extends StatelessWidget {
  const _ConflictsCard({
    required this.conflicts,
    required this.onResolve,
    required this.onClearResolved,
  });

  final List<SyncConflictModel> conflicts;
  final Future<void> Function(String conflictId) onResolve;
  final Future<void> Function() onClearResolved;

  @override
  Widget build(BuildContext context) {
    final hasResolved = conflicts.any((c) => c.resolved);

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _ProfileColors.amberLow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _ProfileColors.amberLow.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: _ProfileColors.amberText,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Catatan Konflik Data',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: _ProfileColors.textPrimary,
                  ),
                ),
              ),
              if (hasResolved)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: _ProfileColors.goldHighlight,
                  ),
                  onPressed: onClearResolved,
                  child: const Text('Bersihkan Selesai'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: conflicts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final c = conflicts[index];
              return Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _ProfileColors.cardInner,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color:
                        (c.resolved
                                ? _ProfileColors.emeraldSafe
                                : _ProfileColors.amberLow)
                            .withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      c.resolved
                          ? Icons.check_circle_outline_rounded
                          : Icons.warning_amber_rounded,
                      size: 19,
                      color: c.resolved
                          ? _ProfileColors.emeraldText
                          : _ProfileColors.amberText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.entityLabel,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _ProfileColors.textPrimary,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            c.message,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _ProfileColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!c.resolved)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: _ProfileColors.goldHighlight,
                        ),
                        onPressed: () => onResolve(c.id),
                        child: const Text(
                          'Tandai Selesai',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _NotificationSettingsCard extends StatelessWidget {
  const _NotificationSettingsCard({
    required this.isRequestingPermission,
    required this.onRequestDevicePermission,
    required this.onOpenNotifications,
    required this.onOpenReports,
  });

  final bool isRequestingPermission;
  final VoidCallback onRequestDevicePermission;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenReports;

  @override
  Widget build(BuildContext context) {
    final hasNotifCtrl = Get.isRegistered<NotificationController>();
    final hasNotifService = Get.isRegistered<NotificationService>();

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                color: _ProfileColors.goldHighlight,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pengaturan Notifikasi & Laporan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ProfileColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (hasNotifService) ...[
            Obx(() {
              final service = Get.find<NotificationService>();
              final permitted = service.hasPermission.value;
              final canAsk = service.canRequestPermission.value;
              final note = service.platformLimitationMessage.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LuxurySettingTile(
                  icon: permitted
                      ? Icons.notifications_on_outlined
                      : Icons.notifications_paused_outlined,
                  iconColor: permitted
                      ? _ProfileColors.emeraldText
                      : _ProfileColors.goldHighlight,
                  title: 'Notifikasi Stok Menipis & Stok Habis (Perangkat)',
                  subtitle: permitted
                      ? 'Aktif — Peringatan stok menipis dikirim ke notifikasi perangkat'
                      : (note ?? 'Aktifkan izin notifikasi perangkat Anda'),
                  trailing: canAsk && !permitted
                      ? Switch.adaptive(
                          value: permitted,
                          activeThumbColor: _ProfileColors.goldHighlight,
                          activeTrackColor: _ProfileColors.goldPrimary
                              .withValues(alpha: 0.45),
                          onChanged: isRequestingPermission
                              ? null
                              : (_) => onRequestDevicePermission(),
                        )
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (permitted
                                    ? _ProfileColors.emeraldSafe
                                    : _ProfileColors.amberLow)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: (permitted
                                      ? _ProfileColors.emeraldSafe
                                      : _ProfileColors.amberLow)
                                  .withValues(alpha: 0.38),
                            ),
                          ),
                          child: Text(
                            permitted ? 'Aktif' : 'In-App',
                            style: TextStyle(
                              color: permitted
                                  ? _ProfileColors.emeraldText
                                  : _ProfileColors.amberText,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
              );
            }),
          ],
          _LuxurySettingTile(
            icon: Icons.warning_amber_rounded,
            iconColor: _ProfileColors.amberText,
            title: 'Daftar Peringatan Stok Menipis & Habis',
            subtitle: hasNotifCtrl
                ? (Get.find<NotificationController>().unreadCount > 0
                      ? '${Get.find<NotificationController>().unreadCount} peringatan belum dibaca • Kelola batas stok minimum'
                      : 'Lihat seluruh peringatan stok menipis dan stok habis')
                : 'Kelola peringatan dan batas stok minimum',
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: _ProfileColors.goldHighlight,
            ),
            onTap: onOpenNotifications,
          ),
          const SizedBox(height: 10),
          _LuxurySettingTile(
            icon: Icons.assessment_outlined,
            iconColor: _ProfileColors.goldHighlight,
            title: 'Laporan & Ekspor PDF',
            subtitle: 'Lihat grafik mutasi barang masuk/keluar dan ekspor PDF',
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: _ProfileColors.goldHighlight,
            ),
            onTap: onOpenReports,
          ),
        ],
      ),
    );
  }
}

class _AppearanceSettingsCard extends StatelessWidget {
  const _AppearanceSettingsCard();

  ThemeController _resolveThemeController() {
    if (Get.isRegistered<ThemeController>()) {
      return Get.find<ThemeController>();
    }
    return Get.put<ThemeController>(ThemeController(), permanent: true);
  }

  @override
  Widget build(BuildContext context) {
    final activeTokens = AppThemeTokens.of(context);
    final themeCtrl = _resolveThemeController();
    final isDefault = activeTokens.id == AppThemeId.luxuryDarkGold;

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: activeTokens.accentPrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: activeTokens.accentPrimary.withValues(alpha: 0.34),
                      ),
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      color: activeTokens.accentHighlight,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pengaturan Tampilan',
                        style: TextStyle(
                          color: activeTokens.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      Text(
                        'Tema aktif: ${activeTokens.id.name}',
                        style: TextStyle(
                          color: activeTokens.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              OutlinedButton.icon(
                key: const ValueKey('reset_theme_default_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDefault
                      ? activeTokens.textSecondary
                      : activeTokens.accentHighlight,
                  side: BorderSide(
                    color: isDefault
                        ? activeTokens.borderSubtle
                        : activeTokens.borderStrong,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  await themeCtrl.resetToDefault();
                  LuxuryToast.show(
                    title: 'Tema Direset',
                    message:
                        'Tampilan dikembalikan ke tema default Luxury Dark Gold.',
                    type: LuxuryToastType.success,
                  );
                },
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: const Text(
                  'Reset ke Tema Default',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Pilih salah satu dari 5 tema global InventoryPro. Perubahan langsung diterapkan di seluruh halaman dan tersimpan permanen.',
            style: TextStyle(
              color: activeTokens.textSecondary,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final maxW = constraints.maxWidth;
              final columns = maxW >= 820 ? 3 : (maxW >= 500 ? 2 : 1);
              const spacing = 12.0;
              final cardWidth =
                  (maxW - (spacing * (columns - 1))) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final option in AppThemes.all)
                    SizedBox(
                      width: cardWidth,
                      child: _ThemeOptionPreviewCard(
                        option: option,
                        isSelected: option.id == activeTokens.id,
                        activeTokens: activeTokens,
                        onSelect: () async {
                          if (option.id == activeTokens.id) return;
                          await themeCtrl.selectTheme(option.id);
                          LuxuryToast.show(
                            title: 'Tema Diubah',
                            message:
                                'Tema ${option.id.name} diterapkan secara global.',
                            type: LuxuryToastType.success,
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionPreviewCard extends StatefulWidget {
  const _ThemeOptionPreviewCard({
    required this.option,
    required this.isSelected,
    required this.activeTokens,
    required this.onSelect,
  });

  final AppThemeTokens option;
  final bool isSelected;
  final AppThemeTokens activeTokens;
  final VoidCallback onSelect;

  @override
  State<_ThemeOptionPreviewCard> createState() =>
      _ThemeOptionPreviewCardState();
}

class _ThemeOptionPreviewCardState extends State<_ThemeOptionPreviewCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final opt = widget.option;
    final active = widget.activeTokens;
    final selected = widget.isSelected;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('theme_option_${opt.id.storageKey}'),
          borderRadius: BorderRadius.circular(14),
          onTap: widget.onSelect,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected
                  ? active.accentPrimary.withValues(alpha: active.isLight ? 0.10 : 0.12)
                  : (_hovered ? active.hoverSurface : active.cardInner),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? active.accentPrimary
                    : (_hovered ? active.borderStrong : active.borderSubtle),
                width: selected ? 1.8 : 1.0,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: active.accentPrimary.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mini UI Visual Preview
                Container(
                  height: 78,
                  decoration: BoxDecoration(
                    color: opt.bgPrimary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: opt.borderSubtle,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Row(
                    children: [
                      // Mini Sidebar
                      Container(
                        width: 26,
                        color: opt.sidebarBg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                gradient: opt.accentGradient,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (int i = 0; i < 3; i++)
                              Container(
                                height: 4,
                                margin: const EdgeInsets.only(bottom: 4),
                                decoration: BoxDecoration(
                                  color: i == 0
                                      ? opt.accentPrimary
                                      : opt.textSecondary.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Mini Content Area
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Topbar mockup
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: opt.textPrimary.withValues(
                                        alpha: 0.85,
                                      ),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    width: 22,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      gradient: opt.accentGradient,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              // KPI Cards mockup
                              Row(
                                children: [
                                  for (int i = 0; i < 2; i++)
                                    Expanded(
                                      child: Container(
                                        height: 22,
                                        margin: EdgeInsets.only(
                                          right: i == 0 ? 5 : 0,
                                        ),
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: opt.cardBg,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          border: Border.all(
                                            color: opt.borderSubtle,
                                            width: 0.7,
                                          ),
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            width: i == 0 ? 18 : 14,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: i == 0
                                                  ? opt.accentHighlight
                                                  : opt.emeraldSafe,
                                              borderRadius:
                                                  BorderRadius.circular(2),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const Spacer(),
                              // Bottom bar mockup
                              Container(
                                height: 9,
                                decoration: BoxDecoration(
                                  color: opt.cardBg,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        opt.id.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: active.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    if (selected)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          gradient: active.accentGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 12,
                              color: active.textOnAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Aktif',
                              style: TextStyle(
                                color: active.textOnAccent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  opt.id.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active.textSecondary,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final swatch in [
                      opt.bgPrimary,
                      opt.cardBg,
                      opt.accentPrimary,
                      opt.accentHighlight,
                    ])
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active.textSecondary.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    const Spacer(),
                    Text(
                      opt.id.tagline,
                      style: TextStyle(
                        color: selected
                            ? active.accentHighlight
                            : active.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecuritySessionCard extends StatelessWidget {
  const _SecuritySessionCard({
    required this.user,
    required this.pendingCount,
    required this.isLoggingOut,
    required this.onLogout,
  });

  final User? user;
  final int pendingCount;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final isVerified = user?.emailConfirmedAt != null;
    final lastSignIn = user?.lastSignInAt != null
        ? DateTime.tryParse(user!.lastSignInAt!)
        : null;
    final lastSignInLabel = lastSignIn != null
        ? DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(
            lastSignIn.toLocal(),
          )
        : null;

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.security_rounded,
                color: _ProfileColors.goldHighlight,
                size: 19,
              ),
              SizedBox(width: 8),
              Text(
                'Keamanan Akun & Sesi',
                style: TextStyle(
                  color: _ProfileColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _ProfileColors.cardInner,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: _ProfileColors.goldPrimary.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              children: [
                _InfoMetricRow(
                  icon: Icons.verified_user_outlined,
                  label: 'Autentikasi & Proteksi Data',
                  value: 'Supabase Auth + RLS',
                  valueColor: _ProfileColors.emeraldText,
                ),
                Divider(
                  height: 18,
                  color: _ProfileColors.goldPrimary.withValues(alpha: 0.12),
                ),
                _InfoMetricRow(
                  icon: Icons.mark_email_read_outlined,
                  label: 'Status Akun & Email',
                  value: isVerified ? 'Email Terverifikasi' : 'Sesi Aktif',
                  valueColor: _ProfileColors.goldHighlight,
                ),
                if (lastSignInLabel != null) ...[
                  Divider(
                    height: 18,
                    color: _ProfileColors.goldPrimary.withValues(alpha: 0.12),
                  ),
                  _InfoMetricRow(
                    icon: Icons.login_rounded,
                    label: 'Login Terakhir',
                    value: lastSignInLabel,
                  ),
                ],
                if (pendingCount > 0) ...[
                  Divider(
                    height: 18,
                    color: _ProfileColors.goldPrimary.withValues(alpha: 0.12),
                  ),
                  _InfoMetricRow(
                    icon: Icons.save_outlined,
                    label: 'Antrean Lokal Perangkat',
                    value: '$pendingCount item tersimpan aman',
                    valueColor: _ProfileColors.amberText,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _LuxurySettingTile(
            icon: Icons.logout_rounded,
            iconColor: _ProfileColors.roseText,
            borderTint: _ProfileColors.roseCritical.withValues(alpha: 0.35),
            title: isLoggingOut ? 'Sedang Logout...' : 'Logout Akun',
            titleColor: _ProfileColors.roseText,
            subtitle: 'Keluar dari sesi Supabase Auth saat ini',
            trailing: isLoggingOut
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _ProfileColors.roseText,
                    ),
                  )
                : Icon(
                    Icons.chevron_right_rounded,
                    color: _ProfileColors.roseText,
                  ),
            onTap: isLoggingOut ? null : onLogout,
          ),
        ],
      ),
    );
  }
}

class _AppInfoCard extends StatelessWidget {
  const _AppInfoCard();

  @override
  Widget build(BuildContext context) {
    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: _ProfileColors.goldHighlight,
                size: 19,
              ),
              SizedBox(width: 8),
              Text(
                'Informasi Aplikasi',
                style: TextStyle(
                  color: _ProfileColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _ProfileColors.cardInner,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: _ProfileColors.goldPrimary.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              children: [
                _InfoMetricRow(
                  icon: Icons.inventory_2_outlined,
                  label: 'Nama Aplikasi',
                  value: 'InventoryPro',
                  valueColor: _ProfileColors.goldHighlight,
                ),
                Divider(
                  height: 18,
                  color: _ProfileColors.goldPrimary.withValues(alpha: 0.12),
                ),
                const _InfoMetricRow(
                  icon: Icons.tag_rounded,
                  label: 'Versi Aplikasi',
                  value: '1.0.0+1',
                ),
                Divider(
                  height: 18,
                  color: _ProfileColors.goldPrimary.withValues(alpha: 0.12),
                ),
                const _InfoMetricRow(
                  icon: Icons.storage_rounded,
                  label: 'Arsitektur Data',
                  value: 'Offline-First SQLite + Supabase',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LuxurySettingTile extends StatefulWidget {
  const _LuxurySettingTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.titleColor,
    this.borderTint,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;
  final Color? borderTint;

  @override
  State<_LuxurySettingTile> createState() => _LuxurySettingTileState();
}

class _LuxurySettingTileState extends State<_LuxurySettingTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (interactive) setState(() => _hovered = true);
      },
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: _hovered
                  ? _ProfileColors.cardBg
                  : _ProfileColors.cardInner.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hovered
                    ? _ProfileColors.goldHighlight.withValues(alpha: 0.55)
                    : (widget.borderTint ??
                          _ProfileColors.goldPrimary.withValues(alpha: 0.18)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: widget.iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(widget.icon, size: 19, color: widget.iconColor),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          color: widget.titleColor ?? _ProfileColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          color: _ProfileColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.trailing != null) ...[
                  const SizedBox(width: 10),
                  widget.trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LuxuryGlassCard extends StatelessWidget {
  const _LuxuryGlassCard({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ProfileColors.cardBg.withValues(alpha: 0.96),
            _ProfileColors.bgSecondary.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ProfileColors.goldPrimary.withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: _ProfileColors.goldPrimary.withValues(alpha: 0.05),
            blurRadius: 18,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _GoldGradientButton extends StatefulWidget {
  const _GoldGradientButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final bool isLoading;

  @override
  State<_GoldGradientButton> createState() => _GoldGradientButtonState();
}

class _GoldGradientButtonState extends State<_GoldGradientButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (enabled) setState(() => _hovered = true);
      },
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: (_hovered && enabled) ? 1.008 : 1.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          decoration: BoxDecoration(
            gradient: enabled
                ? _ProfileColors.goldGradient
                : LinearGradient(
                    colors: [
                      _ProfileColors.goldPrimary.withValues(alpha: 0.35),
                      _ProfileColors.goldDeep.withValues(alpha: 0.35),
                    ],
                  ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: _ProfileColors.goldPrimary.withValues(
                        alpha: _hovered ? 0.38 : 0.22,
                      ),
                      blurRadius: _hovered ? 18 : 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: widget.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isLoading)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _ProfileColors.textOnAccent,
                        ),
                      )
                    else
                      Icon(
                        widget.icon,
                        size: 19,
                        color: _ProfileColors.textOnAccent,
                      ),
                    const SizedBox(width: 9),
                    Text(
                      widget.label,
                      style: TextStyle(
                        color: _ProfileColors.textOnAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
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
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _hovered
                    ? _ProfileColors.goldPrimary.withValues(alpha: 0.14)
                    : _ProfileColors.cardBg.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: _hovered
                      ? _ProfileColors.goldHighlight.withValues(alpha: 0.55)
                      : _ProfileColors.goldPrimary.withValues(alpha: 0.24),
                ),
              ),
              child: widget.isLoading
                  ? SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _ProfileColors.goldHighlight,
                      ),
                    )
                  : Icon(
                      widget.icon,
                      size: 19,
                      color: _ProfileColors.goldHighlight,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/routes/app_routes.dart';

/// Palet warna Dark Luxury Black & Gold untuk sidebar navigasi bersama.
class _SidebarColors {
  _SidebarColors._();

  static const Color bgPrimary = Color(0xFF080809);
  static const Color sidebarBg = Color(0xFF0C0C0E);
  static const Color cardBg = Color(0xFF16161A);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFF3CE68);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA1A1AA);

  static const Color emeraldStock = Color(0xFF22C55E);
  static const Color roseAlert = Color(0xFFEF4444);
  static const Color blueInfo = Color(0xFF3B82F6);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF3CE68), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

/// Sidebar navigasi yang konsisten & responsif untuk desktop (permanen) dan
/// mobile/tablet (`Drawer`) pada seluruh halaman utama InventoryPro.
class InventoryNavigationSidebar extends StatelessWidget {
  const InventoryNavigationSidebar({
    super.key,
    required this.activeRoute,
    required this.isDrawer,
    required this.displayName,
    required this.userEmail,
    required this.lowStockCount,
    required this.unreadCount,
    required this.pendingSyncCount,
    required this.isOnline,
    this.onLogout,
  });

  final String activeRoute;
  final bool isDrawer;
  final String displayName;
  final String userEmail;
  final int lowStockCount;
  final int unreadCount;
  final int pendingSyncCount;
  final bool isOnline;
  final VoidCallback? onLogout;

  void _closeDrawerIfOpen(BuildContext context) {
    if (!isDrawer) return;
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _navigateTo(BuildContext context, String route) {
    _closeDrawerIfOpen(context);
    if (route == activeRoute) return;
    if (route == Routes.dashboard) {
      Get.offAllNamed(Routes.dashboard);
      return;
    }
    Get.toNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final notifBadge = unreadCount > 0 ? unreadCount : lowStockCount;
    final cleanName = displayName.trim().isNotEmpty
        ? displayName.trim()
        : 'Pengguna';
    final cleanEmail = userEmail.trim().isNotEmpty ? userEmail.trim() : '-';
    final initial = cleanName[0].toUpperCase();

    return Container(
      color: _SidebarColors.sidebarBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDrawer) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 12, 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8.5),
                    decoration: BoxDecoration(
                      gradient: _SidebarColors.goldGradient,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      size: 19,
                      color: _SidebarColors.bgPrimary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'InventoryPro',
                          style: TextStyle(
                            color: _SidebarColors.textPrimary,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Luxury Warehouse Suite',
                          style: TextStyle(
                            color: _SidebarColors.goldHighlight,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup Menu',
                    onPressed: () => _closeDrawerIfOpen(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: _SidebarColors.textSecondary,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: _SidebarColors.goldPrimary.withValues(alpha: 0.14),
            ),
          ],
          Expanded(
            child: ListView(
              primary: false,
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
              children: [
                const _SidebarGroupHeader('MENU UTAMA'),
                _SidebarNavItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  isActive: activeRoute == Routes.dashboard,
                  accentColor: _SidebarColors.goldHighlight,
                  onTap: () => _navigateTo(context, Routes.dashboard),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.list_alt_rounded,
                  label: 'Daftar Barang',
                  isActive: activeRoute == Routes.items,
                  accentColor: _SidebarColors.blueInfo,
                  onTap: () => _navigateTo(context, Routes.items),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.add_box_outlined,
                  label: 'Tambah Barang',
                  isActive: activeRoute == Routes.itemForm,
                  accentColor: _SidebarColors.goldHighlight,
                  onTap: () => _navigateTo(context, Routes.itemForm),
                ),
                const SizedBox(height: 16),
                const _SidebarGroupHeader('OPERASIONAL & ANALITIK'),
                _SidebarNavItem(
                  icon: Icons.swap_vert_rounded,
                  label: 'Transaksi Stok',
                  isActive: activeRoute == Routes.stockTransaction,
                  accentColor: _SidebarColors.emeraldStock,
                  onTap: () => _navigateTo(context, Routes.stockTransaction),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.history_rounded,
                  label: 'Riwayat Transaksi',
                  isActive: activeRoute == Routes.transactionHistory,
                  accentColor: _SidebarColors.blueInfo,
                  onTap: () => _navigateTo(context, Routes.transactionHistory),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.assessment_rounded,
                  label: 'Laporan Inventory',
                  isActive: activeRoute == Routes.reports,
                  accentColor: _SidebarColors.goldHighlight,
                  onTap: () => _navigateTo(context, Routes.reports),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.notifications_active_outlined,
                  label: 'Notifikasi Stok Menipis',
                  isActive: activeRoute == Routes.notifications,
                  accentColor: _SidebarColors.roseAlert,
                  badgeCount: notifBadge,
                  badgeColor: unreadCount > 0
                      ? _SidebarColors.roseAlert
                      : _SidebarColors.goldPrimary,
                  onTap: () => _navigateTo(context, Routes.notifications),
                ),
                const SizedBox(height: 16),
                const _SidebarGroupHeader('SISTEM & AKUN'),
                _SidebarNavItem(
                  icon: Icons.manage_accounts_rounded,
                  label: 'Profil & Sinkronisasi',
                  isActive: activeRoute == Routes.profile,
                  accentColor: isOnline
                      ? _SidebarColors.blueInfo
                      : _SidebarColors.roseAlert,
                  badgeCount: pendingSyncCount,
                  badgeColor: _SidebarColors.blueInfo,
                  onTap: () => _navigateTo(context, Routes.profile),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _SidebarColors.cardBg,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: _SidebarColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: _SidebarColors.goldGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: _SidebarColors.bgPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cleanName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _SidebarColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              cleanEmail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _SidebarColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (onLogout != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        _closeDrawerIfOpen(context);
                        onLogout!();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFCA5A5),
                        backgroundColor: _SidebarColors.roseAlert.withValues(
                          alpha: 0.08,
                        ),
                        side: BorderSide(
                          color: _SidebarColors.roseAlert.withValues(
                            alpha: 0.30,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 16),
                      label: const Text(
                        'Keluar Akun',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarGroupHeader extends StatelessWidget {
  const _SidebarGroupHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: Text(
        title,
        style: TextStyle(
          color: _SidebarColors.textSecondary.withValues(alpha: 0.72),
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
    this.isActive = false,
    this.badgeCount = 0,
    this.badgeColor = _SidebarColors.roseAlert,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;
  final bool isActive;
  final int badgeCount;
  final Color badgeColor;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final activeOrHover = widget.isActive || _hovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: widget.accentColor.withValues(alpha: 0.14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: widget.isActive
                  ? _SidebarColors.goldPrimary.withValues(alpha: 0.13)
                  : (_hovered ? _SidebarColors.cardBg : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: widget.isActive
                    ? _SidebarColors.goldPrimary.withValues(alpha: 0.35)
                    : (_hovered
                          ? _SidebarColors.goldPrimary.withValues(alpha: 0.16)
                          : Colors.transparent),
              ),
            ),
            child: Row(
              children: [
                if (widget.isActive)
                  Container(
                    width: 3,
                    height: 18,
                    margin: const EdgeInsets.only(right: 9),
                    decoration: BoxDecoration(
                      color: _SidebarColors.goldHighlight,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                Icon(
                  widget.icon,
                  size: 19,
                  color: widget.isActive
                      ? _SidebarColors.goldHighlight
                      : (activeOrHover
                            ? widget.accentColor
                            : _SidebarColors.textSecondary),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: widget.isActive
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: activeOrHover
                          ? _SidebarColors.textPrimary
                          : _SidebarColors.textSecondary,
                    ),
                  ),
                ),
                if (widget.badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: widget.badgeColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.badgeColor.withValues(alpha: 0.42),
                      ),
                    ),
                    child: Text(
                      widget.badgeCount > 99 ? '99+' : '${widget.badgeCount}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: widget.badgeColor == _SidebarColors.goldPrimary
                            ? _SidebarColors.goldHighlight
                            : _SidebarColors.textPrimary,
                      ),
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

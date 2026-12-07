import 'package:flutter/material.dart';

import '../../../core/theme/inventory_palette.dart';
import '../../../widgets/saas_motion.dart';

/// Palet warna autentikasi bertema website SaaS Inventory modern.
class InventoryAuthPalette {
  InventoryAuthPalette._();

  static const Color oceanDark = Color(0xFF0B1F2E);
  static const Color oceanMid = Color(0xFF102E42);
  static const Color oceanTeal = Color(0xFF134154);
  static const Color slateDark = oceanDark;
  static const Color slateMid = oceanMid;
  static const Color pageBackground = Color(0xFFF4F7FA);
  static const Color inputFill = Color(0xFFF8FAFC);
  static const Color inputBorder = Color(0xFFD5DEE8);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color accentEmerald = InventoryPalette.accentEmerald;
  static const Color accentAmber = InventoryPalette.accentAmber;
  static const Color accentIndigo = accentTeal;
  static const Color textMuted = Color(0xFF64748B);
}

/// Membangun dekorasi input form autentikasi bergaya SaaS modern.
InputDecoration buildAuthInputDecoration({
  required String label,
  String? hint,
  required IconData prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(
      color: InventoryAuthPalette.textMuted,
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
    ),
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
    prefixIcon: Icon(
      prefixIcon,
      size: 20,
      color: InventoryAuthPalette.textMuted,
    ),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: InventoryAuthPalette.inputFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: InventoryAuthPalette.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: InventoryAuthPalette.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: InventoryAuthPalette.accentTeal,
        width: 1.8,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.8),
    ),
  );
}

/// Kerangka layout autentikasi responsif bergaya website Inventory SaaS.
///
/// Pada layar laptop/desktop (`width >= 880`), memenuhi 100vw x 100vh dengan
/// split-screen: panel kiri menampilkan branding dan pratinjau aplikasi web
/// InventoryPro; panel kanan berisi form Login atau Registrasi.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.formTitle,
    required this.formSubtitle,
    required this.formChild,
    this.showBackButton = false,
  });

  final String formTitle;
  final String formSubtitle;
  final Widget formChild;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventoryAuthPalette.pageBackground,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 880;
          if (isWide) {
            return _buildFullScreenSplitLayout(context, constraints);
          }
          return SafeArea(child: _buildMobileLayout(context));
        },
      ),
    );
  }

  Widget _buildFullScreenSplitLayout(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    final isLargeDesktop = constraints.maxWidth >= 1180;
    final horizontalFormPadding = isLargeDesktop ? 56.0 : 36.0;

    return SizedBox(
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: isLargeDesktop ? 12 : 11,
            child: _BrandShowcasePanel(
              availableHeight: constraints.maxHeight,
              availableWidth:
                  constraints.maxWidth * (isLargeDesktop ? 12 / 21 : 11 / 20),
            ),
          ),
          Expanded(
            flex: 9,
            child: Container(
              color: Colors.white,
              child: LayoutBuilder(
                builder: (context, rightConstraints) {
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalFormPadding,
                      vertical: 28,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (rightConstraints.maxHeight - 56).clamp(
                          0,
                          double.infinity,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Top subtle SaaS header bar
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (showBackButton)
                                    TextButton.icon(
                                      onPressed: () =>
                                          Navigator.of(context).pop(),
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            InventoryAuthPalette.oceanDark,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.arrow_back_rounded,
                                        size: 18,
                                      ),
                                      label: const Text(
                                        'Kembali ke Login',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    )
                                  else
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: InventoryAuthPalette.accentTeal
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.circle,
                                            size: 7,
                                            color: InventoryAuthPalette
                                                .accentEmerald,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'SISTEM GUDANG CLOUD',
                                            style: TextStyle(
                                              color: InventoryAuthPalette
                                                  .accentTeal,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.7,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  const Text(
                                    'v1.0 • Web & Mobile',
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Center Form Content
                          SaasEntrance(
                            delay: const Duration(milliseconds: 60),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    formTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: InventoryAuthPalette.oceanDark,
                                          letterSpacing: -0.4,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    formSubtitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: InventoryAuthPalette.textMuted,
                                          fontSize: 14.5,
                                          height: 1.45,
                                        ),
                                  ),
                                  const SizedBox(height: 28),
                                  formChild,
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Bottom Trust Footer
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: const Column(
                              children: [
                                Divider(color: Color(0xFFE2E8F0)),
                                SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 15,
                                      color: InventoryAuthPalette.accentTeal,
                                    ),
                                    SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Enkripsi Sesi & Row Level Security Aktif',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: InventoryAuthPalette.textMuted,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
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
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.35, 0.351, 1.0],
          colors: [
            InventoryAuthPalette.oceanDark,
            InventoryAuthPalette.oceanTeal,
            InventoryAuthPalette.pageBackground,
            InventoryAuthPalette.pageBackground,
          ],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showBackButton)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      color: Colors.white,
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Kembali',
                    ),
                  ),
                _MobileBrandHeader(compact: showBackButton),
                SizedBox(height: showBackButton ? 10 : 16),
                SaasEntrance(
                  child: Container(
                    padding: EdgeInsets.all(showBackButton ? 20 : 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: InventoryAuthPalette.oceanDark.withValues(
                            alpha: 0.08,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          formTitle,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: InventoryAuthPalette.oceanDark,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: InventoryAuthPalette.textMuted),
                        ),
                        const SizedBox(height: 20),
                        formChild,
                      ],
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

class _MobileBrandHeader extends StatelessWidget {
  const _MobileBrandHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: compact ? 52 : 62,
          height: compact ? 52 : 62,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                InventoryAuthPalette.accentTeal,
                InventoryAuthPalette.accentEmerald,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: InventoryAuthPalette.accentTeal.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            Icons.inventory_2_rounded,
            size: compact ? 26 : 32,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        if (!compact) ...[
          Text(
            'InventoryPro',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Platform Manajemen Stok & Gudang',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class _BrandShowcasePanel extends StatelessWidget {
  const _BrandShowcasePanel({
    required this.availableHeight,
    required this.availableWidth,
  });

  final double availableHeight;
  final double availableWidth;

  @override
  Widget build(BuildContext context) {
    final isCompactHeight = availableHeight < 760;
    final horizontalPad = availableWidth >= 660 ? 52.0 : 32.0;
    final verticalPad = isCompactHeight ? 24.0 : 36.0;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            InventoryAuthPalette.oceanDark,
            InventoryAuthPalette.oceanMid,
            InventoryAuthPalette.oceanTeal,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _SubtleGridPainter())),
          Positioned(
            top: -90,
            right: -70,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: InventoryAuthPalette.accentTeal.withValues(alpha: 0.14),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -60,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: InventoryAuthPalette.accentEmerald.withValues(
                  alpha: 0.10,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPad,
              vertical: verticalPad,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (availableHeight - verticalPad * 2).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 1. Wordmark SaaS Branding
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              InventoryAuthPalette.accentTeal,
                              InventoryAuthPalette.accentEmerald,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: InventoryAuthPalette.accentTeal.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.inventory_2_rounded,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'InventoryPro',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const SaasGlassPill(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          'CLOUD INVENTORY',
                          style: TextStyle(
                            color: Color(0xFF99F6E4),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isCompactHeight ? 18 : 26),

                  // 2. Hero Copy + Realistic Light SaaS Web App Mockup
                  SaasEntrance(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kendali Penuh atas Stok, Gudang, & Arus Barang.',
                          style:
                              (isCompactHeight
                                      ? Theme.of(context).textTheme.headlineSmall
                                      : Theme.of(
                                          context,
                                        ).textTheme.headlineMedium)
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                    letterSpacing: -0.5,
                                  ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Dirancang untuk bisnis modern: lacak ribuan SKU, kelola transaksi masuk dan keluar secara atomik, dan pantau ketersediaan stok secara real-time.',
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            height: 1.5,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: isCompactHeight ? 16 : 24),
                        SaasFloating(
                          amplitude: 5,
                          child: _SaasWebAppPreview(compact: isCompactHeight),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: isCompactHeight ? 18 : 24),

                  // 3. Bottom Capability Strip
                  const Wrap(
                    spacing: 20,
                    runSpacing: 10,
                    children: [
                      _FeatureHighlight(
                        icon: Icons.qr_code_scanner_rounded,
                        title: 'Pelacakan SKU & Rak',
                        subtitle: 'Pencarian instan per lokasi gudang',
                      ),
                      _FeatureHighlight(
                        icon: Icons.swap_vert_rounded,
                        title: 'Transaksi IN/OUT Atomik',
                        subtitle: 'Validasi stok langsung di PostgreSQL',
                      ),
                      _FeatureHighlight(
                        icon: Icons.cloud_done_outlined,
                        title: 'Sinkronisasi Cloud',
                        subtitle: 'Backup aman berbasis Supabase RLS',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pratinjau jendela web SaaS InventoryPro (tampilan putih bersih kontras tinggi
/// seperti showcase website inventory modern).
class _SaasWebAppPreview extends StatelessWidget {
  const _SaasWebAppPreview({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Browser Top Chrome
          Container(
            color: const Color(0xFFF1F5F9),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                _dot(const Color(0xFFEF4444)),
                const SizedBox(width: 6),
                _dot(const Color(0xFFF59E0B)),
                const SizedBox(width: 6),
                _dot(const Color(0xFF10B981)),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Ringkasan Gudang Real-Time',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: InventoryAuthPalette.oceanDark,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '● Live Sync',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // App Body: Mini Sidebar + Main Table Content
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Mini Sidebar
                Container(
                  width: 52,
                  color: InventoryAuthPalette.oceanDark,
                  padding: EdgeInsets.symmetric(vertical: compact ? 10 : 14),
                  child: const Column(
                    children: [
                      _MiniNavIcon(icon: Icons.dashboard_rounded, active: true),
                      SizedBox(height: 10),
                      _MiniNavIcon(icon: Icons.inventory_2_outlined),
                      SizedBox(height: 10),
                      _MiniNavIcon(icon: Icons.swap_vert_rounded),
                      SizedBox(height: 10),
                      _MiniNavIcon(icon: Icons.assessment_outlined),
                    ],
                  ),
                ),
                // Main Preview Canvas
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 12 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 3 Mini KPI Tiles
                        const Row(
                          children: [
                            Expanded(
                              child: _PreviewMetricTile(
                                label: 'Total SKU',
                                value: '1,248',
                                badgeText: '+12%',
                                badgeColor: InventoryAuthPalette.accentTeal,
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: _PreviewMetricTile(
                                label: 'Masuk Hari Ini',
                                value: '+320',
                                badgeText: 'IN',
                                badgeColor: InventoryAuthPalette.accentEmerald,
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: _PreviewMetricTile(
                                label: 'Stok Menipis',
                                value: '4 Item',
                                badgeText: 'Alert',
                                badgeColor: InventoryAuthPalette.accentAmber,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 10 : 12),
                        // Mini Inventory Table Header
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: Text(
                                  'BARANG / SKU',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'STOK',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              Text(
                                'STATUS',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        const _PreviewTableRow(
                          name: 'Barcode Scanner',
                          sku: 'ELK-001 • Rak A-01',
                          stock: '120 unit',
                          status: 'Aman',
                          statusBg: Color(0xFFDCFCE7),
                          statusFg: Color(0xFF15803D),
                        ),
                        const Divider(height: 10, color: Color(0xFFF1F5F9)),
                        const _PreviewTableRow(
                          name: 'Printer Thermal 80mm',
                          sku: 'ELK-002 • Rak A-02',
                          stock: '3 unit',
                          status: 'Menipis',
                          statusBg: Color(0xFFFEF3C7),
                          statusFg: Color(0xFFB45309),
                        ),
                        if (!compact) ...[
                          const Divider(height: 10, color: Color(0xFFF1F5F9)),
                          const _PreviewTableRow(
                            name: 'Kardus Packing 30x20',
                            sku: 'KMS-012 • Rak D-03',
                            stock: '450 pcs',
                            status: 'Aman',
                            statusBg: Color(0xFFDCFCE7),
                            statusFg: Color(0xFF15803D),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _MiniNavIcon extends StatelessWidget {
  const _MiniNavIcon({required this.icon, this.active = false});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: active
            ? InventoryAuthPalette.accentTeal.withValues(alpha: 0.28)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        icon,
        size: 16,
        color: active ? const Color(0xFF5EEAD4) : const Color(0xFF94A3B8),
      ),
    );
  }
}

class _PreviewMetricTile extends StatelessWidget {
  const _PreviewMetricTile({
    required this.label,
    required this.value,
    required this.badgeText,
    required this.badgeColor,
  });

  final String label;
  final String value;
  final String badgeText;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: InventoryAuthPalette.oceanDark,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewTableRow extends StatelessWidget {
  const _PreviewTableRow({
    required this.name,
    required this.sku,
    required this.stock,
    required this.status,
    required this.statusBg,
    required this.statusFg,
  });

  final String name;
  final String sku;
  final String stock;
  final String status;
  final Color statusBg;
  final Color statusFg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: InventoryAuthPalette.oceanDark,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  sku,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              stock,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: InventoryAuthPalette.oceanDark,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: statusFg,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureHighlight extends StatelessWidget {
  const _FeatureHighlight({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 195,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: const Color(0xFF5EEAD4)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11.5,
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

class _SubtleGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1;

    const step = 36.0;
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

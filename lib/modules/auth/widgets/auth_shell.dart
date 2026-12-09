import 'package:flutter/material.dart';

import '../../../core/theme/inventory_palette.dart';
import '../../../widgets/saas_motion.dart';

/// Palet warna autentikasi bertema website SaaS Inventory modern (Midnight Sapphire & Electric Cobalt).
class InventoryAuthPalette {
  InventoryAuthPalette._();

  static const Color sapphireDark = Color(0xFF041026);
  static const Color sapphireMid = Color(0xFF0B2249);
  static const Color cobaltBright = Color(0xFF1D4ED8);
  static const Color primaryBlue = Color(0xFF2563EB);
  static const Color skyGlow = Color(0xFF38BDF8);
  static const Color oceanDark = sapphireDark;
  static const Color oceanMid = sapphireMid;
  static const Color oceanTeal = cobaltBright;
  static const Color slateDark = sapphireDark;
  static const Color slateMid = sapphireMid;
  static const Color pageBackground = Color(0xFFF3F7FE);
  static const Color inputFill = Color(0xFFF3F7FD);
  static const Color inputBorder = Color(0xFFDCE6F5);
  static const Color accentTeal = primaryBlue;
  static const Color accentEmerald = InventoryPalette.accentEmerald;
  static const Color accentAmber = InventoryPalette.accentAmber;
  static const Color accentIndigo = primaryBlue;
  static const Color textMuted = Color(0xFF64748B);

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF0EA5E9), Color(0xFF1D4ED8)],
  );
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
      color: Color(0xFF475569),
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
    ),
    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
    prefixIcon: Icon(
      prefixIcon,
      size: 20,
      color: const Color(0xFF1E3A5F),
    ),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: InventoryAuthPalette.inputFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: InventoryAuthPalette.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: InventoryAuthPalette.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: InventoryAuthPalette.primaryBlue,
        width: 1.8,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.8),
    ),
  );
}

/// Kerangka layout autentikasi responsif bergaya website Inventory SaaS.
///
/// Pada layar laptop/desktop (`width >= 880`), memenuhi 100vw x 100vh dengan
/// latar gudang bertransisi gelombang diagonal biru-putih dan kartu form
/// mengambang; pada mobile tampil dengan header gudang melengkung.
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
    final horizontalOuterPad = isLargeDesktop ? 56.0 : 32.0;
    final rightHorizontalPad = isLargeDesktop ? 44.0 : 24.0;

    return SizedBox(
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Latar penuh: foto gudang biru gelap + transisi gelombang diagonal putih-biru
          const _WarehouseHeroBackground(),
          Positioned.fill(
            child: CustomPaint(painter: _DiagonalWaveBackdropPainter()),
          ),

          // 2. Konten utama: kolom showcase kiri + kartu mengambang kanan
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: isLargeDesktop ? 13 : 12,
                child: _BrandShowcasePanel(
                  availableHeight: constraints.maxHeight,
                  horizontalPad: horizontalOuterPad,
                ),
              ),
              Expanded(
                flex: isLargeDesktop ? 9 : 10,
                child: LayoutBuilder(
                  builder: (context, rightConstraints) {
                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: rightHorizontalPad,
                        vertical: 22,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (rightConstraints.maxHeight - 44).clamp(
                            0,
                            double.infinity,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Top status capsule di kanan atas di atas kartu
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 430),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: const Color(0xFFDCE8FA),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: InventoryAuthPalette.sapphireDark
                                            .withValues(alpha: 0.08),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Icon(
                                        Icons.cloud_done_rounded,
                                        size: 15,
                                        color: InventoryAuthPalette.primaryBlue,
                                      ),
                                      Text(
                                        'Sistem Gudang Cloud',
                                        style: TextStyle(
                                          color: Color(0xFF0F274A),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '|',
                                        style: TextStyle(
                                          color: Color(0xFFCBD5E1),
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        'v1.0 • Web & Mobile',
                                        style: TextStyle(
                                          color: Color(0xFF475569),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Kartu form putih mengambang
                            SaasEntrance(
                              delay: const Duration(milliseconds: 60),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 430,
                                ),
                                child: Container(
                                  padding: EdgeInsets.fromLTRB(
                                    isLargeDesktop ? 32 : 26,
                                    showBackButton ? 22 : 28,
                                    isLargeDesktop ? 32 : 26,
                                    showBackButton ? 22 : 26,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: const Color(0xFFE6EEFA),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: InventoryAuthPalette.sapphireDark
                                            .withValues(alpha: 0.16),
                                        blurRadius: 40,
                                        offset: const Offset(0, 18),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (showBackButton)
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: TextButton.icon(
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                            style: TextButton.styleFrom(
                                              foregroundColor:
                                                  InventoryAuthPalette
                                                      .primaryBlue,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            icon: const Icon(
                                              Icons.arrow_back_rounded,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Kembali ke Login',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Center(
                                        child: _IsometricCubeBadge(
                                          size: showBackButton ? 46 : 56,
                                        ),
                                      ),
                                      SizedBox(height: showBackButton ? 12 : 14),
                                      if (!showBackButton) ...[
                                        Center(
                                          child: Text.rich(
                                            const TextSpan(
                                              children: [
                                                TextSpan(
                                                  text: 'Inventory',
                                                  style: TextStyle(
                                                    color: Color(0xFF0A1628),
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: 'Pro',
                                                  style: TextStyle(
                                                    color: Color(0xFF1D4ED8),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.4,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Center(
                                          child: Text(
                                            formTitle,
                                            style: const TextStyle(
                                              color: Color(0xFF1E3A8A),
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Center(
                                          child: Text(
                                            formSubtitle,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: InventoryAuthPalette
                                                  .textMuted,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ] else ...[
                                        Center(
                                          child: Text(
                                            formTitle,
                                            textAlign: TextAlign.center,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  color: InventoryAuthPalette
                                                      .sapphireDark,
                                                  letterSpacing: -0.3,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Center(
                                          child: Text(
                                            formSubtitle,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: InventoryAuthPalette
                                                  .textMuted,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                      SizedBox(height: showBackButton ? 16 : 22),
                                      formChild,
                                      SizedBox(height: showBackButton ? 12 : 16),
                                      const _SecurityStatusCapsule(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    final isCompactHeader = showBackButton;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Latar gudang penuh + gelombang diagonal biru-putih konsisten dengan desktop
        const _WarehouseHeroBackground(),
        Positioned.fill(
          child: CustomPaint(painter: _MobileDiagonalWaveBackdropPainter()),
        ),

        // 2. Konten mobile scrollable yang seimbang dari atas hingga bawah
        LayoutBuilder(
          builder: (context, constraints) {
            final isShortViewport = constraints.maxHeight < 680;
            final cardHorizontalPad = (isCompactHeader || isShortViewport)
                ? 20.0
                : 22.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                isShortViewport ? 10 : 18,
                18,
                isShortViewport ? 12 : 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight -
                          (isShortViewport ? 22 : 36))
                      .clamp(0, double.infinity),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Bagian Atas: Branding + Hero copy (sesuai showcase desktop)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (showBackButton) ...[
                                        Container(
                                          margin: const EdgeInsets.only(
                                            right: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.14,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.22,
                                              ),
                                            ),
                                          ),
                                          child: IconButton(
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                            color: Colors.white,
                                            constraints: const BoxConstraints(
                                              minWidth: 38,
                                              minHeight: 38,
                                            ),
                                            padding: EdgeInsets.zero,
                                            icon: const Icon(
                                              Icons.arrow_back_rounded,
                                              size: 19,
                                            ),
                                            tooltip: 'Kembali',
                                          ),
                                        ),
                                      ],
                                      _MobileBrandHeader(
                                        compact: isCompactHeader,
                                        shortViewport: isShortViewport,
                                      ),
                                    ],
                                  ),
                                  if (!isShortViewport)
                                    const SaasGlassPill(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      tintOpacity: 0.16,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.cloud_download_rounded,
                                            size: 13,
                                            color: InventoryAuthPalette.skyGlow,
                                          ),
                                          SizedBox(width: 5),
                                          Text(
                                            'Cloud Inventory',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!isCompactHeader && !isShortViewport) ...[
                              const SizedBox(height: 16),
                              Text.rich(
                                const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Kendali Penuh atas\n',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    TextSpan(
                                      text: 'Stok',
                                      style: TextStyle(
                                        color: InventoryAuthPalette.skyGlow,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ', Gudang, & Arus Barang.',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ],
                                ),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 21,
                                      height: 1.18,
                                      letterSpacing: -0.4,
                                      shadows: const [
                                        Shadow(
                                          color: Color(0xAA030D24),
                                          blurRadius: 14,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Lacak ribuan SKU dan kelola transaksi masuk & keluar secara real-time.',
                                style: TextStyle(
                                  color: Color(0xFFE2E8F0),
                                  fontSize: 12.5,
                                  height: 1.4,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x99030D24),
                                      blurRadius: 10,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: 52,
                                height: 3.5,
                                decoration: BoxDecoration(
                                  gradient: InventoryAuthPalette.ctaGradient,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ],
                        ),

                        SizedBox(height: isShortViewport ? 10 : 18),

                        // Bagian Tengah: Kartu Form Mengambang + Status Pill di kanan atas
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!isShortViewport) ...[
                              Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFDCE8FA),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: InventoryAuthPalette
                                            .sapphireDark
                                            .withValues(alpha: 0.10),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.cloud_done_rounded,
                                        size: 13,
                                        color: InventoryAuthPalette.primaryBlue,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Sistem Gudang Cloud',
                                        style: TextStyle(
                                          color: Color(0xFF0F274A),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        '• v1.0',
                                        style: TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            SaasEntrance(
                              child: Container(
                                padding: EdgeInsets.fromLTRB(
                                  cardHorizontalPad,
                                  isShortViewport ? 16 : 22,
                                  cardHorizontalPad,
                                  isShortViewport ? 14 : 20,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: const Color(0xFFE6EEFA),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: InventoryAuthPalette.sapphireDark
                                          .withValues(alpha: 0.22),
                                      blurRadius: 32,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (!isShortViewport) ...[
                                      const Center(
                                        child: _IsometricCubeBadge(size: 44),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    Text(
                                      formTitle,
                                      textAlign: isShortViewport
                                          ? TextAlign.start
                                          : TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: InventoryAuthPalette
                                                .sapphireDark,
                                            letterSpacing: -0.2,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      formSubtitle,
                                      textAlign: isShortViewport
                                          ? TextAlign.start
                                          : TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color:
                                                InventoryAuthPalette.textMuted,
                                            fontSize: 12.5,
                                          ),
                                    ),
                                    SizedBox(
                                      height: isShortViewport ? 12 : 18,
                                    ),
                                    formChild,
                                    if (!isShortViewport) ...[
                                      const SizedBox(height: 12),
                                      const _SecurityStatusCapsule(),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Bagian Bawah: 3 Fitur Utama di atas gelombang navy bawah (sesuai desktop)
                        if (!isShortViewport) ...[
                          const SizedBox(height: 18),
                          const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _MobileFeatureChip(
                                  icon: Icons.inventory_2_rounded,
                                  title: 'Pelacakan SKU & Rak',
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: _MobileFeatureChip(
                                  icon: Icons.trending_up_rounded,
                                  title: 'Transaksi Atomik',
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: _MobileFeatureChip(
                                  icon: Icons.cloud_sync_rounded,
                                  title: 'Sinkronisasi Cloud',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ] else ...[
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.verified_user_rounded,
                                  size: 14,
                                  color: InventoryAuthPalette.accentEmerald,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Enkripsi Sesi & Row Level Security Aktif',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Color(0xFFE2E8F0),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _WarehouseHeroBackground extends StatelessWidget {
  const _WarehouseHeroBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF030D24),
                Color(0xFF071B45),
                Color(0xFF0C2D6B),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: Image.asset(
            'assets/images/warehouse_bg.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0.15, 0.0),
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        ),
        // Gradient gelap kuat di kiri agar tipografi tajam & rak biru di tengah terlihat jelas
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                stops: const [0.0, 0.32, 0.62, 1.0],
                colors: [
                  const Color(0xFF030E26).withValues(alpha: 0.90),
                  const Color(0xFF05183C).withValues(alpha: 0.66),
                  const Color(0xFF082458).withValues(alpha: 0.36),
                  const Color(0xFF0C3275).withValues(alpha: 0.48),
                ],
              ),
            ),
          ),
        ),
        // Vignet bawah agar area ikon fitur tetap jelas kontras
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.45, 0.78, 1.0],
                colors: [
                  const Color(0xFF030E26).withValues(alpha: 0.60),
                  Colors.transparent,
                  const Color(0xFF04112B).withValues(alpha: 0.68),
                  const Color(0xFF04112B).withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 44,
          bottom: 42,
          child: CustomPaint(
            size: const Size(86, 42),
            painter: _DotMatrixPainter(),
          ),
        ),
      ],
    );
  }
}

class _MobileBrandHeader extends StatelessWidget {
  const _MobileBrandHeader({
    required this.compact,
    this.shortViewport = false,
  });

  final bool compact;
  final bool shortViewport;

  @override
  Widget build(BuildContext context) {
    final badgeSize = (compact || shortViewport) ? 34.0 : 38.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IsometricCubeBadge(size: badgeSize),
        const SizedBox(width: 10),
        if (!compact)
          Text.rich(
            const TextSpan(
              children: [
                TextSpan(
                  text: 'Inventory',
                  style: TextStyle(color: Colors.white),
                ),
                TextSpan(
                  text: 'Pro',
                  style: TextStyle(color: InventoryAuthPalette.skyGlow),
                ),
              ],
            ),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: shortViewport ? 19 : 21,
              letterSpacing: -0.3,
              shadows: const [
                Shadow(
                  color: Color(0x88041026),
                  blurRadius: 12,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Inventory',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Pro',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: InventoryAuthPalette.skyGlow,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _MobileFeatureChip extends StatelessWidget {
  const _MobileFeatureChip({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
          ),
          child: Icon(icon, size: 17, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
      ],
    );
  }
}

class _BrandShowcasePanel extends StatelessWidget {
  const _BrandShowcasePanel({
    required this.availableHeight,
    required this.horizontalPad,
  });

  final double availableHeight;
  final double horizontalPad;

  @override
  Widget build(BuildContext context) {
    final isCompactHeight = availableHeight < 750;
    final verticalPad = isCompactHeight ? 24.0 : 38.0;

    return SingleChildScrollView(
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
            // 1. Wordmark Logo + Cloud Inventory pill
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                const _IsometricCubeBadge(size: 42),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Inventory',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Pro',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: InventoryAuthPalette.skyGlow,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                const SaasGlassPill(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  tintOpacity: 0.14,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_download_rounded,
                        size: 14,
                        color: InventoryAuthPalette.skyGlow,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Cloud Inventory',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: isCompactHeight ? 24 : 40),

            // 2. Hero Headline + Deskripsi + Garis Aksen Biru
            SaasEntrance(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 530),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      const TextSpan(
                        children: [
                          TextSpan(
                            text: 'Kendali Penuh atas\n',
                            style: TextStyle(color: Colors.white),
                          ),
                          TextSpan(
                            text: 'Stok',
                            style: TextStyle(
                              color: InventoryAuthPalette.skyGlow,
                            ),
                          ),
                          TextSpan(
                            text: ', Gudang, & Arus Barang.',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                      style:
                          (isCompactHeight
                                  ? Theme.of(context).textTheme.headlineMedium
                                  : Theme.of(context).textTheme.displaySmall)
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.16,
                                letterSpacing: -0.6,
                                shadows: const [
                                  Shadow(
                                    color: Color(0xAA030D24),
                                    blurRadius: 18,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Dirancang untuk bisnis modern: lacak ribuan SKU, kelola transaksi masuk dan keluar secara real-time, dan pantau ketersediaan stok secara akurat kapan saja.',
                      style: TextStyle(
                        color: Color(0xFFE2E8F0),
                        height: 1.55,
                        fontSize: 14.5,
                        shadows: [
                          Shadow(
                            color: Color(0xAA030D24),
                            blurRadius: 12,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 64,
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: InventoryAuthPalette.ctaGradient,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: InventoryAuthPalette.skyGlow.withValues(
                              alpha: 0.45,
                            ),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: isCompactHeight ? 24 : 40),

            // 3. Tiga Kolom Fitur Utama di Bagian Bawah
            const Wrap(
              spacing: 22,
              runSpacing: 16,
              children: [
                _FeatureHighlight(
                  icon: Icons.inventory_2_rounded,
                  title: 'Pelacakan SKU & Rak',
                  subtitle: 'Pencatatan instan per lokasi gudang',
                ),
                _FeatureHighlight(
                  icon: Icons.trending_up_rounded,
                  title: 'Transaksi IN/OUT Atomik',
                  subtitle: 'Validasi stok langsung di PostgreSQL',
                ),
                _FeatureHighlight(
                  icon: Icons.cloud_sync_rounded,
                  title: 'Sinkronisasi Cloud',
                  subtitle: 'Backup aman berbasis Supabase RLS',
                ),
              ],
            ),
          ],
        ),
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
      width: 175,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityStatusCapsule extends StatelessWidget {
  const _SecurityStatusCapsule();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE8FA)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.verified_user_rounded,
            size: 16,
            color: InventoryAuthPalette.accentEmerald,
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Enkripsi Sesi & Row Level Security Aktif',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Color(0xFF1E3A5F),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon kubus isometrik biru mengilap yang menjadi identitas visual InventoryPro.
class _IsometricCubeBadge extends StatelessWidget {
  const _IsometricCubeBadge({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.36),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: CustomPaint(painter: _IsometricCubePainter()),
    );
  }
}

class _IsometricCubePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.32;

    final top = Offset(cx, cy - r);
    final topRight = Offset(cx + r * 0.87, cy - r * 0.48);
    final bottomRight = Offset(cx + r * 0.87, cy + r * 0.48);
    final bottom = Offset(cx, cy + r);
    final bottomLeft = Offset(cx - r * 0.87, cy + r * 0.48);
    final topLeft = Offset(cx - r * 0.87, cy - r * 0.48);
    final center = Offset(cx, cy);

    final topFace = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(topLeft.dx, topLeft.dy)
      ..close();

    final leftFace = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(bottomLeft.dx, bottomLeft.dy)
      ..close();

    final rightFace = Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(bottomRight.dx, bottomRight.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..close();

    canvas.drawPath(
      topFace,
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );
    canvas.drawPath(
      leftFace,
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
    canvas.drawPath(
      rightFace,
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Melukis gelombang diagonal biru-putih khas landing SaaS modern pada panel kanan.
class _DiagonalWaveBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pita gelombang biru elektrik di belakang batas putih-gelap
    final cobaltWave = Path()
      ..moveTo(w * 0.56, 0)
      ..cubicTo(w * 0.67, h * 0.25, w * 0.54, h * 0.62, w * 0.45, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      cobaltWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF38BDF8), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
        ).createShader(Rect.fromLTWH(w * 0.45, 0, w * 0.55, h)),
    );

    // 2. Bidang utama putih lembut di sebelah kanan
    final whiteWave = Path()
      ..moveTo(w * 0.60, 0)
      ..cubicTo(w * 0.71, h * 0.27, w * 0.59, h * 0.64, w * 0.51, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      whiteWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6FAFF), Colors.white, Color(0xFFEDF4FF)],
        ).createShader(Rect.fromLTWH(w * 0.50, 0, w * 0.50, h)),
    );

    // 3. Aksentuasi gelombang biru di sudut kanan atas & kanan bawah
    final topRightAccent = Path()
      ..moveTo(w * 0.78, 0)
      ..quadraticBezierTo(w * 0.90, h * 0.16, w, h * 0.24)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      topRightAccent,
      Paint()
        ..color = const Color(0xFF93C5FD).withValues(alpha: 0.26),
    );

    final bottomRightAccent = Path()
      ..moveTo(w * 0.64, h)
      ..cubicTo(w * 0.76, h * 0.86, w * 0.88, h * 0.80, w, h * 0.74)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomRightAccent,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            const Color(0xFF1D4ED8).withValues(alpha: 0.85),
            const Color(0xFF38BDF8).withValues(alpha: 0.65),
          ],
        ).createShader(Rect.fromLTWH(w * 0.64, h * 0.74, w * 0.36, h * 0.26)),
    );

    // 4. Sapuan ombak biru elegan di sudut kiri bawah
    final bottomLeftSwoosh = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.16, h * 0.92, w * 0.30, h * 0.80, w * 0.47, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomLeftSwoosh,
      Paint()
        ..color = const Color(0xFF1D4ED8).withValues(alpha: 0.34),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gelombang diagonal biru-putih versi vertikal untuk mobile agar selaras dengan desktop.
class _MobileDiagonalWaveBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pita gelombang biru elektrik di belakang bidang putih tengah
    final cobaltRibbon = Path()
      ..moveTo(0, h * 0.33)
      ..cubicTo(w * 0.34, h * 0.27, w * 0.68, h * 0.38, w, h * 0.31)
      ..lineTo(w, h * 0.85)
      ..cubicTo(w * 0.65, h * 0.79, w * 0.32, h * 0.89, 0, h * 0.83)
      ..close();
    canvas.drawPath(
      cobaltRibbon,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
        ).createShader(Rect.fromLTWH(0, h * 0.27, w, h * 0.62)),
    );

    // 2. Bidang putih lembut melengkung di area tengah di belakang kartu form
    final whiteWaveBand = Path()
      ..moveTo(0, h * 0.36)
      ..cubicTo(w * 0.36, h * 0.30, w * 0.70, h * 0.40, w, h * 0.34)
      ..lineTo(w, h * 0.81)
      ..cubicTo(w * 0.64, h * 0.76, w * 0.30, h * 0.86, 0, h * 0.80)
      ..close();
    canvas.drawPath(
      whiteWaveBand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6FAFF), Colors.white, Color(0xFFEDF4FF)],
        ).createShader(Rect.fromLTWH(0, h * 0.30, w, h * 0.56)),
    );

    // 3. Aksentuasi gelombang biru muda di sisi kanan atas bidang putih
    final rightRibbonAccent = Path()
      ..moveTo(w * 0.54, h * 0.35)
      ..quadraticBezierTo(w * 0.84, h * 0.39, w, h * 0.46)
      ..lineTo(w, h * 0.34)
      ..close();
    canvas.drawPath(
      rightRibbonAccent,
      Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.28),
    );

    // 4. Ombak navy gelap di bagian bawah untuk 3 sorotan fitur
    final bottomNavyWave = Path()
      ..moveTo(0, h * 0.82)
      ..cubicTo(w * 0.34, h * 0.88, w * 0.68, h * 0.78, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomNavyWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A2458), Color(0xFF041026)],
        ).createShader(Rect.fromLTWH(0, h * 0.78, w, h * 0.22)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DotMatrixPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.28);
    const cols = 6;
    const rows = 3;
    final dx = size.width / (cols - 1);
    final dy = size.height / (rows - 1);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawCircle(Offset(c * dx, r * dy), 2.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

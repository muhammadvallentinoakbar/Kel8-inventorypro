import 'package:flutter/material.dart';

import '../../../core/theme/inventory_palette.dart';
import '../../../widgets/saas_motion.dart';

/// Palet warna autentikasi bertema luxury SaaS (Dark Black, Charcoal, & Gold).
class InventoryAuthPalette {
  InventoryAuthPalette._();

  // Base Dark Black & Charcoal surfaces
  static const Color obsidianBlack = Color(0xFF060608);
  static const Color charcoalDeep = Color(0xFF0E0F14);
  static const Color charcoalSurface = Color(0xFF15171E);
  static const Color charcoalElevated = Color(0xFF1C1E26);
  static const Color inputFill = Color(0xFF1A1C24);
  static const Color inputBorder = Color(0xFF2E2C27);
  static const Color cardBorder = Color(0xFF3A3222);

  // Luxury Metallic Gold accents
  static const Color goldChampagne = Color(0xFFFBE7A2);
  static const Color goldBright = Color(0xFFF3CA52);
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldDeep = Color(0xFF9C7216);

  // Typography
  static const Color textPrimary = Color(0xFFF7F4EC);
  static const Color textSecondary = Color(0xFFD6D0C4);
  static const Color textMuted = Color(0xFF9E988C);

  // Backward-compatible aliases
  static const Color sapphireDark = obsidianBlack;
  static const Color sapphireMid = charcoalDeep;
  static const Color cobaltBright = goldPrimary;
  static const Color primaryBlue = goldPrimary;
  static const Color skyGlow = goldBright;
  static const Color oceanDark = obsidianBlack;
  static const Color oceanMid = charcoalDeep;
  static const Color oceanTeal = goldDeep;
  static const Color slateDark = obsidianBlack;
  static const Color slateMid = charcoalSurface;
  static const Color pageBackground = obsidianBlack;
  static const Color accentTeal = goldPrimary;
  static const Color accentEmerald = InventoryPalette.accentEmerald;
  static const Color accentAmber = goldBright;
  static const Color accentIndigo = goldPrimary;

  static const TextStyle inputTextStyle = TextStyle(
    color: textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF6D97A), Color(0xFFD4AF37), Color(0xFFB5861B)],
  );
}

/// Membangun dekorasi input form autentikasi bergaya luxury dark charcoal & gold.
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
    floatingLabelStyle: const TextStyle(
      color: InventoryAuthPalette.goldBright,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    hintStyle: const TextStyle(color: Color(0xFF6B665D), fontSize: 13.5),
    errorStyle: const TextStyle(
      color: Color(0xFFFCA5A5),
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: Icon(
      prefixIcon,
      size: 20,
      color: InventoryAuthPalette.goldPrimary,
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
        color: InventoryAuthPalette.goldBright,
        width: 1.7,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFEF4444)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFF87171), width: 1.7),
    ),
  );
}

/// Kerangka layout autentikasi responsif bertema Luxury Dark Black, Charcoal, & Gold.
///
/// Pada layar laptop/desktop (`width >= 880`), memenuhi 100vw x 100vh dengan
/// latar gudang monokrom gelap bertransisi gelombang diagonal charcoal-emas dan
/// kartu glassmorphism; pada mobile tampil serasi penuh dari atas ke bawah.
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
    final baseTheme = Theme.of(context);
    final luxuryAuthTheme = baseTheme.copyWith(
      brightness: Brightness.dark,
      colorScheme: baseTheme.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: InventoryAuthPalette.goldPrimary,
        onPrimary: InventoryAuthPalette.obsidianBlack,
        surface: InventoryAuthPalette.charcoalSurface,
        onSurface: InventoryAuthPalette.textPrimary,
        error: const Color(0xFFFCA5A5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: InventoryAuthPalette.goldBright,
        selectionColor: InventoryAuthPalette.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: InventoryAuthPalette.goldBright,
      ),
    );

    return Theme(
      data: luxuryAuthTheme,
      child: Scaffold(
        backgroundColor: InventoryAuthPalette.obsidianBlack,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 880;
            if (isWide) {
              return _buildFullScreenSplitLayout(context, constraints);
            }
            return SafeArea(child: _buildMobileLayout(context));
          },
        ),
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
          // 1. Latar penuh: gudang obsidian gelap + transisi gelombang diagonal charcoal & gold
          const _WarehouseHeroBackground(),
          Positioned.fill(
            child: CustomPaint(painter: _DiagonalWaveBackdropPainter()),
          ),

          // 2. Konten utama: showcase kiri + kartu glassmorphism kanan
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
                            // Top status capsule di kanan atas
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
                                    color: InventoryAuthPalette.charcoalElevated
                                        .withValues(alpha: 0.90),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: InventoryAuthPalette.goldPrimary
                                          .withValues(alpha: 0.34),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.45,
                                        ),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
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
                                        color: InventoryAuthPalette.goldBright,
                                      ),
                                      Text(
                                        'Sistem Gudang Cloud',
                                        style: TextStyle(
                                          color:
                                              InventoryAuthPalette.textPrimary,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '|',
                                        style: TextStyle(
                                          color: Color(0xFF3E3B34),
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        'v1.0 • Web & Mobile',
                                        style: TextStyle(
                                          color: InventoryAuthPalette.textMuted,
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

                            // Kartu form dark glassmorphism eksklusif beraksen emas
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
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        InventoryAuthPalette.charcoalSurface
                                            .withValues(alpha: 0.96),
                                        InventoryAuthPalette.charcoalDeep
                                            .withValues(alpha: 0.98),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: InventoryAuthPalette.goldPrimary
                                          .withValues(alpha: 0.34),
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.65,
                                        ),
                                        blurRadius: 42,
                                        offset: const Offset(0, 20),
                                      ),
                                      BoxShadow(
                                        color: InventoryAuthPalette.goldPrimary
                                            .withValues(alpha: 0.08),
                                        blurRadius: 28,
                                        spreadRadius: -2,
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
                                                      .goldBright,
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
                                                    color: InventoryAuthPalette
                                                        .textPrimary,
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: 'Pro',
                                                  style: TextStyle(
                                                    color: InventoryAuthPalette
                                                        .goldBright,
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
                                              color: InventoryAuthPalette
                                                  .goldChampagne,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 3),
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
                                                      .textPrimary,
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
        // 1. Latar gudang penuh + gelombang diagonal obsidian-charcoal-emas
        const _WarehouseHeroBackground(),
        Positioned.fill(
          child: CustomPaint(painter: _MobileDiagonalWaveBackdropPainter()),
        ),

        // 2. Konten mobile scrollable yang proporsional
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
                        // Bagian Atas: Branding + Hero copy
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
                                            color: InventoryAuthPalette
                                                .charcoalElevated
                                                .withValues(alpha: 0.78),
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                            border: Border.all(
                                              color: InventoryAuthPalette
                                                  .goldPrimary
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: IconButton(
                                            onPressed: () =>
                                                Navigator.of(context).pop(),
                                            color: InventoryAuthPalette
                                                .goldBright,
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
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: InventoryAuthPalette
                                            .charcoalElevated
                                            .withValues(alpha: 0.75),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: InventoryAuthPalette
                                              .goldPrimary
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.cloud_download_rounded,
                                            size: 13,
                                            color:
                                                InventoryAuthPalette.goldBright,
                                          ),
                                          SizedBox(width: 5),
                                          Text(
                                            'Cloud Inventory',
                                            style: TextStyle(
                                              color: InventoryAuthPalette
                                                  .textPrimary,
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
                                      style: TextStyle(
                                        color: InventoryAuthPalette.textPrimary,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Stok',
                                      style: TextStyle(
                                        color: InventoryAuthPalette.goldBright,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ', Gudang, & Arus Barang.',
                                      style: TextStyle(
                                        color: InventoryAuthPalette.textPrimary,
                                      ),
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
                                          color: Color(0xCC060608),
                                          blurRadius: 16,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Lacak ribuan SKU dan kelola transaksi masuk & keluar secara real-time.',
                                style: TextStyle(
                                  color: InventoryAuthPalette.textSecondary,
                                  fontSize: 12.5,
                                  height: 1.4,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xBB060608),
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
                                  boxShadow: [
                                    BoxShadow(
                                      color: InventoryAuthPalette.goldPrimary
                                          .withValues(alpha: 0.45),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),

                        SizedBox(height: isShortViewport ? 10 : 18),

                        // Bagian Tengah: Kartu Form Glassmorphism + Status Pill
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
                                    color: InventoryAuthPalette.charcoalElevated
                                        .withValues(alpha: 0.90),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: InventoryAuthPalette.goldPrimary
                                          .withValues(alpha: 0.34),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.40,
                                        ),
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
                                        color: InventoryAuthPalette.goldBright,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Sistem Gudang Cloud',
                                        style: TextStyle(
                                          color:
                                              InventoryAuthPalette.textPrimary,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        '• v1.0',
                                        style: TextStyle(
                                          color: InventoryAuthPalette.textMuted,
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
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      InventoryAuthPalette.charcoalSurface
                                          .withValues(alpha: 0.96),
                                      InventoryAuthPalette.charcoalDeep
                                          .withValues(alpha: 0.98),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: InventoryAuthPalette.goldPrimary
                                        .withValues(alpha: 0.34),
                                    width: 1.15,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.62,
                                      ),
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
                                                .goldChampagne,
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

                        // Bagian Bawah: 3 Fitur Utama di atas gelombang obsidian bawah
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
                                  color: InventoryAuthPalette.goldBright,
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Enkripsi Sesi & Row Level Security Aktif',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: InventoryAuthPalette.textSecondary,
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
                Color(0xFF050507),
                Color(0xFF0E0F14),
                Color(0xFF171613),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0.42,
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
                alignment: const Alignment(0.15, 0.0),
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        // Gradient gelap dominan hitam pekat & charcoal dengan sedikit warm gold depth
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                stops: const [0.0, 0.36, 0.68, 1.0],
                colors: [
                  const Color(0xFF060608).withValues(alpha: 0.94),
                  const Color(0xFF0B0C10).withValues(alpha: 0.78),
                  const Color(0xFF121319).withValues(alpha: 0.62),
                  const Color(0xFF0B0C10).withValues(alpha: 0.85),
                ],
              ),
            ),
          ),
        ),
        // Subtle ambient golden light radial behind hero typography
        Positioned(
          top: -80,
          left: 120,
          child: Container(
            width: 380,
            height: 380,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  InventoryAuthPalette.goldPrimary.withValues(alpha: 0.14),
                  InventoryAuthPalette.goldPrimary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        // Vignette bawah obsidian pekat agar elemen fitur tajam
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.45, 0.78, 1.0],
                colors: [
                  const Color(0xFF060608).withValues(alpha: 0.68),
                  Colors.transparent,
                  const Color(0xFF08080B).withValues(alpha: 0.74),
                  const Color(0xFF060608).withValues(alpha: 0.96),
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
                  style: TextStyle(color: InventoryAuthPalette.textPrimary),
                ),
                TextSpan(
                  text: 'Pro',
                  style: TextStyle(color: InventoryAuthPalette.goldBright),
                ),
              ],
            ),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: shortViewport ? 19 : 21,
              letterSpacing: -0.3,
              shadows: const [
                Shadow(
                  color: Color(0xAA060608),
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
                  color: InventoryAuthPalette.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Pro',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: InventoryAuthPalette.goldBright,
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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: InventoryAuthPalette.charcoalElevated,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: InventoryAuthPalette.goldPrimary.withValues(alpha: 0.42),
            ),
            boxShadow: [
              BoxShadow(
                color: InventoryAuthPalette.goldPrimary.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(icon, size: 17, color: InventoryAuthPalette.goldBright),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: InventoryAuthPalette.textPrimary,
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
                        color: InventoryAuthPalette.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Pro',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: InventoryAuthPalette.goldBright,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: InventoryAuthPalette.charcoalElevated.withValues(
                      alpha: 0.78,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: InventoryAuthPalette.goldPrimary.withValues(
                        alpha: 0.36,
                      ),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_download_rounded,
                        size: 14,
                        color: InventoryAuthPalette.goldBright,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Cloud Inventory',
                        style: TextStyle(
                          color: InventoryAuthPalette.textPrimary,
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

            // 2. Hero Headline + Deskripsi + Garis Aksen Emas Bercahaya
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
                            style: TextStyle(
                              color: InventoryAuthPalette.textPrimary,
                            ),
                          ),
                          TextSpan(
                            text: 'Stok',
                            style: TextStyle(
                              color: InventoryAuthPalette.goldBright,
                            ),
                          ),
                          TextSpan(
                            text: ', Gudang, & Arus Barang.',
                            style: TextStyle(
                              color: InventoryAuthPalette.textPrimary,
                            ),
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
                                    color: Color(0xCC060608),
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
                        color: InventoryAuthPalette.textSecondary,
                        height: 1.55,
                        fontSize: 14.5,
                        shadows: [
                          Shadow(
                            color: Color(0xCC060608),
                            blurRadius: 12,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: 68,
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: InventoryAuthPalette.ctaGradient,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: InventoryAuthPalette.goldPrimary.withValues(
                              alpha: 0.48,
                            ),
                            blurRadius: 12,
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
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  InventoryAuthPalette.charcoalElevated,
                  InventoryAuthPalette.charcoalDeep,
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: InventoryAuthPalette.goldPrimary.withValues(alpha: 0.44),
              ),
              boxShadow: [
                BoxShadow(
                  color: InventoryAuthPalette.goldPrimary.withValues(
                    alpha: 0.16,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 20,
              color: InventoryAuthPalette.goldBright,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: InventoryAuthPalette.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: InventoryAuthPalette.textMuted,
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
        color: InventoryAuthPalette.obsidianBlack.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: InventoryAuthPalette.goldPrimary.withValues(alpha: 0.24),
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.verified_user_rounded,
            size: 16,
            color: InventoryAuthPalette.goldBright,
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Enkripsi Sesi & Row Level Security Aktif',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: InventoryAuthPalette.textSecondary,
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

/// Ikon kubus isometrik emas mengilap sebagai identitas luxury InventoryPro.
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
          colors: [
            Color(0xFFFBE7A2),
            Color(0xFFD4AF37),
            Color(0xFF9C7216),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: const Color(0xFFFFF3C4).withValues(alpha: 0.55),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: InventoryAuthPalette.goldPrimary.withValues(alpha: 0.34),
            blurRadius: 18,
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
      Paint()..color = const Color(0xFF0A0A0D).withValues(alpha: 0.90),
    );
    canvas.drawPath(
      leftFace,
      Paint()..color = const Color(0xFF0A0A0D).withValues(alpha: 0.65),
    );
    canvas.drawPath(
      rightFace,
      Paint()..color = const Color(0xFF0A0A0D).withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Melukis gelombang diagonal charcoal-hitam dengan pita aksen emas pada panel kanan.
class _DiagonalWaveBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pita tipis gradien emas berkilau di sepanjang lengkung diagonal
    final goldRibbon = Path()
      ..moveTo(w * 0.56, 0)
      ..cubicTo(w * 0.67, h * 0.25, w * 0.54, h * 0.62, w * 0.45, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      goldRibbon,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            InventoryAuthPalette.goldChampagne.withValues(alpha: 0.62),
            InventoryAuthPalette.goldPrimary.withValues(alpha: 0.46),
            InventoryAuthPalette.goldDeep.withValues(alpha: 0.52),
          ],
        ).createShader(Rect.fromLTWH(w * 0.45, 0, w * 0.55, h)),
    );

    // 2. Bidang utama charcoal mewah di sebelah kanan di belakang kartu
    final charcoalPanel = Path()
      ..moveTo(w * 0.568, 0)
      ..cubicTo(w * 0.678, h * 0.254, w * 0.548, h * 0.624, w * 0.458, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      charcoalPanel,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF13141B),
            Color(0xFF0E0F14),
            Color(0xFF09090D),
          ],
        ).createShader(Rect.fromLTWH(w * 0.45, 0, w * 0.55, h)),
    );

    // 3. Aksentuasi gelombang emas halus di sudut kanan atas & kanan bawah
    final topRightAccent = Path()
      ..moveTo(w * 0.78, 0)
      ..quadraticBezierTo(w * 0.90, h * 0.16, w, h * 0.24)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      topRightAccent,
      Paint()..color = InventoryAuthPalette.goldPrimary.withValues(alpha: 0.08),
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
            InventoryAuthPalette.goldDeep.withValues(alpha: 0.24),
            InventoryAuthPalette.goldBright.withValues(alpha: 0.14),
          ],
        ).createShader(Rect.fromLTWH(w * 0.64, h * 0.74, w * 0.36, h * 0.26)),
    );

    // 4. Sapuan ombak charcoal-emas di sudut kiri bawah
    final bottomLeftSwoosh = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.16, h * 0.92, w * 0.30, h * 0.80, w * 0.47, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomLeftSwoosh,
      Paint()..color = InventoryAuthPalette.goldPrimary.withValues(alpha: 0.10),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Gelombang diagonal charcoal & pita emas versi vertikal untuk layar mobile.
class _MobileDiagonalWaveBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Pita tipis emas berkilau membingkai bidang tengah
    final goldRibbon = Path()
      ..moveTo(0, h * 0.335)
      ..cubicTo(w * 0.34, h * 0.275, w * 0.68, h * 0.385, w, h * 0.315)
      ..lineTo(w, h * 0.845)
      ..cubicTo(w * 0.65, h * 0.785, w * 0.32, h * 0.885, 0, h * 0.825)
      ..close();
    canvas.drawPath(
      goldRibbon,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            InventoryAuthPalette.goldChampagne.withValues(alpha: 0.48),
            InventoryAuthPalette.goldPrimary.withValues(alpha: 0.34),
            InventoryAuthPalette.goldDeep.withValues(alpha: 0.40),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.27, w, h * 0.62)),
    );

    // 2. Bidang charcoal melengkung di tengah di belakang kartu form
    final charcoalWaveBand = Path()
      ..moveTo(0, h * 0.342)
      ..cubicTo(w * 0.34, h * 0.282, w * 0.68, h * 0.392, w, h * 0.322)
      ..lineTo(w, h * 0.838)
      ..cubicTo(w * 0.65, h * 0.778, w * 0.32, h * 0.878, 0, h * 0.818)
      ..close();
    canvas.drawPath(
      charcoalWaveBand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14161D), Color(0xFF0E1015)],
        ).createShader(Rect.fromLTWH(0, h * 0.28, w, h * 0.60)),
    );

    // 3. Ombak hitam obsidian di bagian bawah untuk 3 sorotan fitur
    final bottomObsidianWave = Path()
      ..moveTo(0, h * 0.838)
      ..cubicTo(w * 0.34, h * 0.895, w * 0.68, h * 0.795, w, h * 0.855)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomObsidianWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF09090D), Color(0xFF050507)],
        ).createShader(Rect.fromLTWH(0, h * 0.79, w, h * 0.21)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DotMatrixPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = InventoryAuthPalette.goldPrimary.withValues(alpha: 0.30);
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

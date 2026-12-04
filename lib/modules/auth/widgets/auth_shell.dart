import 'package:flutter/material.dart';

import '../../../core/theme/inventory_palette.dart';

/// Alias palet warna autentikasi yang merujuk ke [InventoryPalette].
class InventoryAuthPalette {
  InventoryAuthPalette._();

  static const Color slateDark = InventoryPalette.slateDark;
  static const Color slateMid = InventoryPalette.slateMid;
  static const Color pageBackground = InventoryPalette.pageBackground;
  static const Color inputFill = InventoryPalette.inputFill;
  static const Color inputBorder = InventoryPalette.inputBorder;
  static const Color accentAmber = InventoryPalette.accentAmber;
  static const Color accentIndigo = InventoryPalette.accentIndigo;
  static const Color textMuted = InventoryPalette.textMuted;
}

/// Membangun dekorasi input form autentikasi yang konsisten dan elegan.
InputDecoration buildAuthInputDecoration({
  required String label,
  String? hint,
  required IconData prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(prefixIcon, color: InventoryAuthPalette.textMuted),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: InventoryAuthPalette.inputFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        color: InventoryAuthPalette.accentIndigo,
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

/// Kerangka layout autentikasi responsif bertema InventoryPro.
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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 880;
            if (isWide) {
              return _buildWideLayout(context);
            }
            return _buildMobileLayout(context);
          },
        ),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: InventoryAuthPalette.slateDark.withValues(alpha: 0.10),
                  blurRadius: 36,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 5, child: _BrandShowcasePanel()),
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 42,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (showBackButton) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 18,
                                ),
                                label: const Text('Kembali'),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            formTitle,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: InventoryAuthPalette.slateDark,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            formSubtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: InventoryAuthPalette.textMuted,
                                ),
                          ),
                          const SizedBox(height: 28),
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
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.36, 0.361, 1.0],
          colors: [
            InventoryAuthPalette.slateDark,
            InventoryAuthPalette.slateMid,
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
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: InventoryAuthPalette.slateDark.withValues(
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
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: InventoryAuthPalette.slateDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: InventoryAuthPalette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 20),
                      formChild,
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

class _MobileBrandHeader extends StatelessWidget {
  const _MobileBrandHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: compact ? 52 : 64,
          height: compact ? 52 : 64,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                InventoryAuthPalette.accentAmber,
                Color(0xFFD97706),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: InventoryAuthPalette.accentAmber.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            Icons.inventory_2_rounded,
            size: compact ? 28 : 34,
            color: InventoryAuthPalette.slateDark,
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
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Manajemen Stok & Gudang Terpadu',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class _BrandShowcasePanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            InventoryAuthPalette.slateDark,
            InventoryAuthPalette.slateMid,
            Color(0xFF1E1B4B),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: InventoryAuthPalette.accentAmber.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -30,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: InventoryAuthPalette.accentIndigo.withValues(
                  alpha: 0.14,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: InventoryAuthPalette.accentAmber,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.inventory_2_rounded,
                        size: 32,
                        color: InventoryAuthPalette.slateDark,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'InventoryPro',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Kendalikan stok barang, pantau batas minimum, dan kelola rak gudang secara real-time dalam satu sistem.',
                      style: TextStyle(
                        color: Color(0xFFCBD5E1),
                        height: 1.5,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Column(
                  children: [
                    _FeatureHighlight(
                      icon: Icons.qr_code_scanner_rounded,
                      title: 'Pelacakan SKU & Rak',
                      subtitle: 'Cari barang cepat berdasarkan nama atau SKU.',
                    ),
                    SizedBox(height: 14),
                    _FeatureHighlight(
                      icon: Icons.warning_amber_rounded,
                      title: 'Deteksi Stok Menipis',
                      subtitle: 'Peringatan otomatis saat stok mendekati batas.',
                    ),
                    SizedBox(height: 14),
                    _FeatureHighlight(
                      icon: Icons.cloud_done_outlined,
                      title: 'Sinkronisasi Cloud Aman',
                      subtitle: 'Data inventaris terproteksi oleh Supabase RLS.',
                    ),
                  ],
                ),
              ],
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: InventoryAuthPalette.accentAmber),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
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

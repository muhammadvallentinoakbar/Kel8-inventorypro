import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../controllers/item_controller.dart';

/// Palet warna Luxury Dark Gold untuk halaman Daftar Barang InventoryPro.
class _ListColors {
  _ListColors._();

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

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD978), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

/// Halaman Daftar Barang bertema Luxury Dark Gold dengan pencarian, filter
/// kategori, filter status stok, dan grid kartu produk responsif.
class ItemListPage extends StatefulWidget {
  const ItemListPage({super.key});

  @override
  State<ItemListPage> createState() => _ItemListPageState();
}

class _ItemListPageState extends State<ItemListPage> {
  final TextEditingController _searchController = TextEditingController();

  ItemController get _controller => Get.find<ItemController>();

  @override
  void initState() {
    super.initState();
    _searchController.text = _controller.searchQuery.value;
    if (_controller.items.isEmpty && !_controller.isLoading.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.loadInitialData();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _ListColors.bgPrimary,
      canvasColor: _ListColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _ListColors.goldPrimary,
        onPrimary: _ListColors.bgPrimary,
        secondary: _ListColors.goldHighlight,
        surface: _ListColors.cardBg,
        onSurface: _ListColors.textPrimary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _ListColors.goldHighlight,
        selectionColor: _ListColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: _ListColors.goldHighlight,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Scaffold(
        backgroundColor: _ListColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: _ListColors.bgPrimary,
          foregroundColor: _ListColors.textPrimary,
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
                    _ListColors.goldPrimary.withValues(alpha: 0.42),
                    _ListColors.goldHighlight.withValues(alpha: 0.55),
                    _ListColors.goldPrimary.withValues(alpha: 0.42),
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
                      _ListColors.goldHighlight,
                      _ListColors.goldPrimary,
                      _ListColors.goldDeep,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _ListColors.goldHighlight.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _ListColors.goldPrimary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  size: 19,
                  color: _ListColors.bgPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daftar Barang',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: _ListColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _ListColors.goldHighlight,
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
              final isBusy = _controller.isLoading.value;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _LuxuryAppBarIconButton(
                  tooltip: 'Muat Ulang',
                  icon: Icons.refresh_rounded,
                  isLoading: isBusy,
                  onPressed: isBusy ? null : _controller.loadInitialData,
                ),
              );
            }),
          ],
        ),
        floatingActionButton: _GoldGradientFab(
          onPressed: () => Get.toNamed(Routes.itemForm),
          icon: Icons.add_rounded,
          label: 'Tambah Barang',
        ),
        body: Stack(
          children: [
            // Subtle luxury radial gold glow on deep black canvas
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
                        _ListColors.goldPrimary.withValues(alpha: 0.08),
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
                final columns = w >= 1280 ? 3 : (w >= 820 ? 2 : 1);
                final hPad = w >= 1280 ? 32.0 : (w >= 720 ? 24.0 : 16.0);

                return RefreshIndicator(
                  color: _ListColors.goldHighlight,
                  backgroundColor: _ListColors.cardBg,
                  onRefresh: _controller.loadInitialData,
                  child: Obx(() {
                    final isLoadingInitial =
                        _controller.isLoading.value &&
                        _controller.items.isEmpty;
                    final filtered = _controller.filteredItems;
                    final hasFilter =
                        _controller.searchQuery.value.trim().isNotEmpty ||
                        _controller.selectedCategoryId.value != null ||
                        _controller.stockStatusFilter.value !=
                            ItemStockStatusFilter.all;
                    final rowCount = (filtered.length / columns).ceil();

                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 18, hPad, 12),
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
                                    const SaasEntrance(
                                      child: _CatalogHeaderBanner(),
                                    ),
                                    const SizedBox(height: 14),
                                    SaasEntrance(
                                      delay: const Duration(milliseconds: 60),
                                      child: _FilterControlPanel(
                                        searchController: _searchController,
                                        controller: _controller,
                                        isWide: isWide,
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
                                color: _ListColors.goldHighlight,
                              ),
                            ),
                          )
                        else if (filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                hPad,
                                12,
                                hPad,
                                92,
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  child: SaasEntrance(
                                    delay: const Duration(milliseconds: 90),
                                    child: _EmptyCatalogCard(
                                      hasFilter: hasFilter,
                                      onResetFilter: () {
                                        _searchController.clear();
                                        _controller.searchQuery.value = '';
                                        _controller.selectedCategoryId.value =
                                            null;
                                        _controller.stockStatusFilter.value =
                                            ItemStockStatusFilter.all;
                                      },
                                      onAddItem: () =>
                                          Get.toNamed(Routes.itemForm),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 96),
                            sliver: SliverList.separated(
                              itemCount: rowCount,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, rowIndex) {
                                Widget rowWidget;
                                if (columns == 1) {
                                  final item = filtered[rowIndex];
                                  rowWidget = _ItemCard(
                                    item: item,
                                    onTap: () => Get.toNamed(
                                      Routes.itemDetail,
                                      arguments: item,
                                    ),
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
                                                ? _ItemCard(
                                                    item: filtered[start + col],
                                                    onTap: () => Get.toNamed(
                                                      Routes.itemDetail,
                                                      arguments:
                                                          filtered[start + col],
                                                    ),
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
                ? _ListColors.goldPrimary.withValues(alpha: 0.16)
                : _ListColors.bgSecondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _ListColors.goldPrimary.withValues(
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
                    color: _ListColors.goldHighlight,
                  ),
                )
              : Icon(widget.icon, size: 18, color: _ListColors.goldHighlight),
        ),
      ),
    );
  }
}

class _GoldGradientFab extends StatefulWidget {
  const _GoldGradientFab({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  State<_GoldGradientFab> createState() => _GoldGradientFabState();
}

class _GoldGradientFabState extends State<_GoldGradientFab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.03 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          decoration: BoxDecoration(
            gradient: _ListColors.goldGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _ListColors.goldHighlight.withValues(alpha: 0.65),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: _ListColors.goldPrimary.withValues(
                  alpha: _hovered ? 0.42 : 0.26,
                ),
                blurRadius: _hovered ? 22 : 14,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              splashColor: _ListColors.bgPrimary.withValues(alpha: 0.14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, color: _ListColors.bgPrimary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: _ListColors.bgPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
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

class _CatalogHeaderBanner extends StatelessWidget {
  const _CatalogHeaderBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.55, 1.0],
          colors: [
            Color(0xFF0C0C0E),
            _ListColors.bgSecondary,
            Color(0xFF231C0F),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.34),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: _ListColors.goldPrimary.withValues(alpha: 0.08),
            blurRadius: 18,
            spreadRadius: -2,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.25,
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
                    _ListColors.bgPrimary.withValues(alpha: 0.90),
                    _ListColors.bgSecondary.withValues(alpha: 0.68),
                    const Color(0xFF211A0E).withValues(alpha: 0.74),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: -45,
            top: -45,
            child: IgnorePointer(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _ListColors.goldPrimary.withValues(alpha: 0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _ListColors.goldHighlight,
                        _ListColors.goldPrimary,
                        _ListColors.goldDeep,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: _ListColors.goldPrimary.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.warehouse_rounded,
                    color: _ListColors.bgPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Katalog Inventaris Gudang',
                        style: TextStyle(
                          color: _ListColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Telusuri stok, filter kategori, pantau batas minimum, dan kelola lokasi rak secara real-time.',
                        style: TextStyle(
                          color: _ListColors.textSecondary,
                          fontSize: 12.5,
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

class _EmptyCatalogCard extends StatelessWidget {
  const _EmptyCatalogCard({
    required this.hasFilter,
    required this.onResetFilter,
    required this.onAddItem,
  });

  final bool hasFilter;
  final VoidCallback onResetFilter;
  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ListColors.cardBg.withValues(alpha: 0.96),
            _ListColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.28),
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
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _ListColors.cardInner,
              shape: BoxShape.circle,
              border: Border.all(
                color: _ListColors.goldPrimary.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: _ListColors.goldPrimary.withValues(alpha: 0.14),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Icon(
              hasFilter ? Icons.search_off_rounded : Icons.inventory_2_outlined,
              size: 44,
              color: _ListColors.goldHighlight,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter ? 'Barang tidak ditemukan' : 'Belum ada barang',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: _ListColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilter
                ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                : 'Tambahkan barang pertama Anda untuk mulai memantau stok.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ListColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 20),
          if (hasFilter)
            OutlinedButton.icon(
              onPressed: onResetFilter,
              style: OutlinedButton.styleFrom(
                backgroundColor: _ListColors.bgSecondary,
                foregroundColor: _ListColors.goldHighlight,
                side: BorderSide(
                  color: _ListColors.goldPrimary.withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text(
                'Reset Filter',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else
            SaasActionButton(
              onPressed: onAddItem,
              backgroundColor: _ListColors.goldPrimary,
              foregroundColor: _ListColors.bgPrimary,
              gradient: _ListColors.goldGradient,
              borderRadius: 12,
              verticalPadding: 13,
              icon: Icons.add_rounded,
              label: 'Tambah Barang',
            ),
        ],
      ),
    );
  }
}

class _FilterControlPanel extends StatelessWidget {
  const _FilterControlPanel({
    required this.searchController,
    required this.controller,
    required this.isWide,
  });

  final TextEditingController searchController;
  final ItemController controller;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final statsRow = Obx(() {
      final total = controller.totalProducts;
      final low = controller.lowStockCount;
      final safe = (total - low).clamp(0, total);
      final shown = controller.filteredItems.length;

      return Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MiniCountPill(
                icon: Icons.inventory_2_rounded,
                label: 'Total: $total',
                color: _ListColors.goldHighlight,
                bgColor: const Color(0xFF251E0D),
              ),
              _MiniCountPill(
                icon: Icons.check_circle_rounded,
                label: 'Aman: $safe',
                color: _ListColors.emeraldText,
                bgColor: const Color(0xFF0E261A),
              ),
              _MiniCountPill(
                icon: Icons.warning_amber_rounded,
                label: 'Menipis: $low',
                color: _ListColors.amberText,
                bgColor: const Color(0xFF2B1E08),
              ),
            ],
          ),
          Text(
            'Menampilkan $shown barang',
            style: const TextStyle(
              color: _ListColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    });

    final searchField = Obx(
      () => SaasFocusField(
        focusColor: _ListColors.goldPrimary,
        borderRadius: 14,
        child: TextField(
          controller: searchController,
          onChanged: (value) => controller.searchQuery.value = value,
          style: const TextStyle(
            color: _ListColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: _ListColors.goldHighlight,
          decoration: InputDecoration(
            hintText: 'Cari nama barang atau SKU...',
            hintStyle: const TextStyle(color: Color(0xFF6B665D), fontSize: 13.5),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _ListColors.goldPrimary,
            ),
            suffixIcon: controller.searchQuery.value.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      controller.searchQuery.value = '';
                    },
                    color: _ListColors.goldHighlight,
                    icon: const Icon(Icons.clear_rounded),
                  )
                : null,
            filled: true,
            fillColor: _ListColors.cardInner.withValues(alpha: 0.90),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _ListColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _ListColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _ListColors.goldHighlight,
                width: 1.7,
              ),
            ),
            isDense: true,
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ListColors.cardBg.withValues(alpha: 0.95),
            _ListColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.26),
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
                Expanded(flex: 5, child: searchField),
                const SizedBox(width: 16),
                Expanded(
                  flex: 6,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: statsRow,
                  ),
                ),
              ],
            )
          else ...[
            statsRow,
            const SizedBox(height: 12),
            searchField,
          ],
          const SizedBox(height: 12),
          Obx(() {
            final categories = controller.categories;
            final selectedId = controller.selectedCategoryId.value;
            return SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _LuxuryFilterPill(
                      label: 'Semua',
                      isSelected: selectedId == null,
                      onTap: () => controller.selectedCategoryId.value = null,
                    ),
                  ),
                  ...categories.map((category) {
                    final isSelected = selectedId == category.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _LuxuryFilterPill(
                        label: category.name,
                        isSelected: isSelected,
                        onTap: () {
                          controller.selectedCategoryId.value = isSelected
                              ? null
                              : category.id;
                        },
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Obx(() {
            final currentStatus = controller.stockStatusFilter.value;
            return SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ItemStockStatusFilter.values.map((status) {
                  final isSelected = currentStatus == status;
                  final Color activeColor;
                  final Color activeTextColor;
                  final Color activeBgColor;
                  switch (status) {
                    case ItemStockStatusFilter.all:
                      activeColor = _ListColors.goldPrimary;
                      activeTextColor = _ListColors.goldHighlight;
                      activeBgColor = const Color(0xFF28200D);
                    case ItemStockStatusFilter.safe:
                      activeColor = _ListColors.emeraldSafe;
                      activeTextColor = _ListColors.emeraldText;
                      activeBgColor = const Color(0xFF0E261A);
                    case ItemStockStatusFilter.low:
                      activeColor = _ListColors.amberLow;
                      activeTextColor = _ListColors.amberText;
                      activeBgColor = const Color(0xFF2B1E08);
                  }

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _LuxuryFilterPill(
                      label: status.label,
                      isSelected: isSelected,
                      useGoldGradientWhenSelected: false,
                      activeBorderColor: activeColor,
                      activeTextColor: activeTextColor,
                      activeBackgroundColor: activeBgColor,
                      onTap: () => controller.stockStatusFilter.value = status,
                    ),
                  );
                }).toList(),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _LuxuryFilterPill extends StatefulWidget {
  const _LuxuryFilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.useGoldGradientWhenSelected = true,
    this.activeBorderColor = _ListColors.goldHighlight,
    this.activeTextColor = _ListColors.bgPrimary,
    this.activeBackgroundColor = _ListColors.cardBg,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool useGoldGradientWhenSelected;
  final Color activeBorderColor;
  final Color activeTextColor;
  final Color activeBackgroundColor;

  @override
  State<_LuxuryFilterPill> createState() => _LuxuryFilterPillState();
}

class _LuxuryFilterPillState extends State<_LuxuryFilterPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final useGoldGradient =
        widget.isSelected && widget.useGoldGradientWhenSelected;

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
            gradient: useGoldGradient ? _ListColors.goldGradient : null,
            color: useGoldGradient
                ? null
                : (widget.isSelected
                      ? widget.activeBackgroundColor
                      : (_hovered
                            ? const Color(0xFF222019)
                            : _ListColors.cardInner)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected
                  ? widget.activeBorderColor
                  : (_hovered
                        ? _ListColors.goldPrimary.withValues(alpha: 0.45)
                        : _ListColors.goldPrimary.withValues(alpha: 0.20)),
            ),
            boxShadow: (widget.isSelected && useGoldGradient)
                ? [
                    BoxShadow(
                      color: _ListColors.goldPrimary.withValues(alpha: 0.24),
                      blurRadius: 10,
                    ),
                  ]
                : const [],
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.isSelected
                  ? widget.activeTextColor
                  : (_hovered
                        ? _ListColors.textPrimary
                        : _ListColors.textSecondary),
              fontWeight: widget.isSelected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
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

class _ItemCard extends StatefulWidget {
  const _ItemCard({required this.item, required this.onTap});

  final ItemModel item;
  final VoidCallback onTap;

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isLow = item.isLowStock;
    final fmt = NumberFormat.decimalPattern();
    final hasRack =
        item.rackLocation != null && item.rackLocation!.trim().isNotEmpty;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [const Color(0xFF232018), _ListColors.bgSecondary]
                : [_ListColors.cardBg, _ListColors.bgSecondary],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hovered
                ? _ListColors.goldHighlight.withValues(alpha: 0.62)
                : _ListColors.goldPrimary.withValues(alpha: 0.24),
            width: _hovered ? 1.2 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.58 : 0.44),
              blurRadius: _hovered ? 24 : 14,
              offset: Offset(0, _hovered ? 10 : 5),
            ),
            BoxShadow(
              color: _ListColors.goldPrimary.withValues(
                alpha: _hovered ? 0.14 : 0.04,
              ),
              blurRadius: _hovered ? 18 : 10,
              spreadRadius: -2,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            splashColor: _ListColors.goldPrimary.withValues(alpha: 0.14),
            highlightColor: _ListColors.goldPrimary.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemImageBox(
                    imageUrl: item.imageUrl,
                    localImagePath: item.localImagePath,
                    width: 74,
                    height: 74,
                    borderRadius: 14,
                    placeholderIconSize: 28,
                    backgroundColor: _ListColors.cardInner,
                    borderColor: _ListColors.goldPrimary.withValues(
                      alpha: _hovered ? 0.52 : 0.30,
                    ),
                    placeholderIconColor: _ListColors.goldPrimary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15.5,
                                  color: _ListColors.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StockStatusBadge(isLowStock: isLow),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                              style: const TextStyle(
                                color: _ListColors.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (hasRack)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _ListColors.cardInner,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _ListColors.goldPrimary.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.shelves,
                                      size: 11.5,
                                      color: _ListColors.goldPrimary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.rackLocation!,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _ListColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _ListColors.cardInner,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: _ListColors.goldPrimary.withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Stok: ${fmt.format(item.stock)} ${item.unit}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: _ListColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Min: ${fmt.format(item.minStock)} ${item.unit}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: _ListColors.textSecondary,
                                      ),
                                    ),
                                    if (!item.synced)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF2B1E08),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: _ListColors.amberLow
                                                .withValues(alpha: 0.50),
                                          ),
                                        ),
                                        child: const Text(
                                          'Belum Sync',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: _ListColors.amberText,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 19,
                                color: _hovered
                                    ? _ListColors.goldHighlight
                                    : _ListColors.textSecondary,
                              ),
                            ],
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

class _StockStatusBadge extends StatelessWidget {
  const _StockStatusBadge({required this.isLowStock});

  final bool isLowStock;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isLowStock
        ? const Color(0xFF2B1F08)
        : const Color(0xFF0E291C);
    final borderColor = isLowStock
        ? _ListColors.amberLow.withValues(alpha: 0.55)
        : _ListColors.emeraldSafe.withValues(alpha: 0.50);
    final textColor = isLowStock
        ? _ListColors.amberText
        : _ListColors.emeraldText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: textColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isLowStock ? 'Stok Menipis' : 'Stok Aman',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

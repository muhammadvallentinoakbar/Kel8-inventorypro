import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../controllers/item_controller.dart';

class _ListColors {
  _ListColors._();

  static const Color oceanDark = Color(0xFF0B1F2E);
  static const Color pageBg = Color(0xFFF4F7FA);
  static const Color surfaceTint = Color(0xFFF8FAFC);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color border = Color(0xFFE2E8F0);
}

/// Halaman Daftar Barang bergaya Modern SaaS dengan pencarian, filter kategori,
/// filter status stok, dan kartu barang responsif.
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ListColors.pageBg,
      appBar: AppBar(
        backgroundColor: _ListColors.oceanDark,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 64,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Get.back(),
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_rounded, size: 18),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: _ListColors.accentTeal.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                size: 19,
                color: Color(0xFF5EEAD4),
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Daftar Barang',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: [
          Obx(() {
            final isBusy = _controller.isLoading.value;
            return IconButton(
              tooltip: 'Muat Ulang',
              onPressed: isBusy ? null : _controller.loadInitialData,
              icon: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded),
            );
          }),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _ListColors.oceanDark,
        foregroundColor: Colors.white,
        elevation: 4,
        onPressed: () => Get.toNamed(Routes.itemForm),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Barang',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final isWide = w >= 900;
          final columns = w >= 1280 ? 3 : (w >= 820 ? 2 : 1);
          final hPad = w >= 1280 ? 32.0 : (w >= 720 ? 24.0 : 16.0);

          return SizedBox(
            width: w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 10),
                  child: SaasEntrance(
                    child: _FilterControlPanel(
                      searchController: _searchController,
                      controller: _controller,
                      isWide: isWide,
                    ),
                  ),
                ),
                Expanded(
                  child: Obx(() {
                    if (_controller.isLoading.value &&
                        _controller.items.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: _ListColors.accentTeal,
                        ),
                      );
                    }

                    final filtered = _controller.filteredItems;
                    if (filtered.isEmpty) {
                      final hasFilter =
                          _controller.searchQuery.value.trim().isNotEmpty ||
                          _controller.selectedCategoryId.value != null ||
                          _controller.stockStatusFilter.value !=
                              ItemStockStatusFilter.all;

                      return RefreshIndicator(
                        color: _ListColors.accentTeal,
                        onRefresh: _controller.loadInitialData,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: hPad,
                            vertical: 28,
                          ),
                          children: [
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 480,
                                ),
                                child: SaasEntrance(
                                  child: Container(
                                    padding: const EdgeInsets.all(28),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _ListColors.border,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _ListColors.oceanDark
                                              .withValues(alpha: 0.04),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: _ListColors.accentTeal
                                                .withValues(alpha: 0.10),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            hasFilter
                                                ? Icons.search_off_rounded
                                                : Icons.inventory_2_outlined,
                                            size: 46,
                                            color: _ListColors.accentTeal,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          hasFilter
                                              ? 'Barang tidak ditemukan'
                                              : 'Belum ada barang',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                color: _ListColors.oceanDark,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          hasFilter
                                              ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                                              : 'Tambahkan barang pertama Anda untuk mulai memantau stok.',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: InventoryPalette.textMuted,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        if (hasFilter)
                                          OutlinedButton.icon(
                                            onPressed: () {
                                              _searchController.clear();
                                              _controller.searchQuery.value =
                                                  '';
                                              _controller
                                                      .selectedCategoryId
                                                      .value =
                                                  null;
                                              _controller
                                                      .stockStatusFilter
                                                      .value =
                                                  ItemStockStatusFilter.all;
                                            },
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor:
                                                  _ListColors.oceanDark,
                                              side: const BorderSide(
                                                color: InventoryPalette
                                                    .inputBorder,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.filter_alt_off_outlined,
                                            ),
                                            label: const Text('Reset Filter'),
                                          )
                                        else
                                          FilledButton.icon(
                                            onPressed: () =>
                                                Get.toNamed(Routes.itemForm),
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  _ListColors.oceanDark,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            icon: const Icon(Icons.add_rounded),
                                            label: const Text('Tambah Barang'),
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

                    final rowCount = (filtered.length / columns).ceil();

                    return RefreshIndicator(
                      color: _ListColors.accentTeal,
                      onRefresh: _controller.loadInitialData,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 92),
                        itemCount: rowCount,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, rowIndex) {
                          if (columns == 1) {
                            final item = filtered[rowIndex];
                            return _ItemCard(
                              item: item,
                              onTap: () => Get.toNamed(
                                Routes.itemDetail,
                                arguments: item,
                              ),
                            );
                          }

                          final start = rowIndex * columns;
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var col = 0; col < columns; col++) ...[
                                  if (col > 0) const SizedBox(width: 14),
                                  Expanded(
                                    child: (start + col) < filtered.length
                                        ? _ItemCard(
                                            item: filtered[start + col],
                                            onTap: () => Get.toNamed(
                                              Routes.itemDetail,
                                              arguments: filtered[start + col],
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        },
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
                label: 'Total: $total',
                color: InventoryPalette.accentIndigo,
              ),
              _MiniCountPill(
                label: 'Aman: $safe',
                color: InventoryPalette.accentEmerald,
              ),
              _MiniCountPill(
                label: 'Menipis: $low',
                color: InventoryPalette.accentAmber,
              ),
            ],
          ),
          Text(
            'Menampilkan $shown barang',
            style: const TextStyle(
              color: InventoryPalette.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    });

    final searchField = Obx(
      () => SaasFocusField(
        child: TextField(
          controller: searchController,
          onChanged: (value) => controller.searchQuery.value = value,
          decoration: InputDecoration(
            hintText: 'Cari nama barang atau SKU...',
            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: InventoryPalette.textMuted,
            ),
            suffixIcon: controller.searchQuery.value.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      controller.searchQuery.value = '';
                    },
                    icon: const Icon(Icons.clear_rounded),
                  )
                : null,
            filled: true,
            fillColor: _ListColors.surfaceTint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: InventoryPalette.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: InventoryPalette.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: _ListColors.accentTeal,
                width: 1.8,
              ),
            ),
            isDense: true,
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ListColors.border),
        boxShadow: [
          BoxShadow(
            color: _ListColors.oceanDark.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(isWide ? 16 : 14),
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
          const SizedBox(height: 10),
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
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: selectedId == null,
                      selectedColor: _ListColors.oceanDark,
                      labelStyle: TextStyle(
                        color: selectedId == null
                            ? Colors.white
                            : _ListColors.oceanDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                      backgroundColor: _ListColors.surfaceTint,
                      side: const BorderSide(color: _ListColors.border),
                      showCheckmark: false,
                      onSelected: (_) =>
                          controller.selectedCategoryId.value = null,
                    ),
                  ),
                  ...categories.map((category) {
                    final isSelected = selectedId == category.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: isSelected,
                        selectedColor: _ListColors.oceanDark,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : _ListColors.oceanDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                        backgroundColor: _ListColors.surfaceTint,
                        side: const BorderSide(color: _ListColors.border),
                        showCheckmark: false,
                        onSelected: (selected) {
                          controller.selectedCategoryId.value = selected
                              ? category.id
                              : null;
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
                  final activeColor = switch (status) {
                    ItemStockStatusFilter.all => _ListColors.accentTeal,
                    ItemStockStatusFilter.safe =>
                      InventoryPalette.accentEmerald,
                    ItemStockStatusFilter.low => InventoryPalette.accentAmber,
                  };
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status.label),
                      selected: isSelected,
                      selectedColor: activeColor.withValues(alpha: 0.16),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? (status == ItemStockStatusFilter.low
                                  ? const Color(0xFFB45309)
                                  : activeColor)
                            : InventoryPalette.textMuted,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        fontSize: 12,
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: isSelected ? activeColor : _ListColors.border,
                      ),
                      showCheckmark: false,
                      onSelected: (_) =>
                          controller.stockStatusFilter.value = status,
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

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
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
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hovered
                ? _ListColors.accentTeal.withValues(alpha: 0.5)
                : _ListColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: _ListColors.oceanDark.withValues(
                alpha: _hovered ? 0.08 : 0.035,
              ),
              blurRadius: _hovered ? 20 : 12,
              offset: Offset(0, _hovered ? 8 : 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ItemImageBox(
                    imageUrl: item.imageUrl,
                    localImagePath: item.localImagePath,
                    width: 68,
                    height: 68,
                    borderRadius: 14,
                    placeholderIconSize: 28,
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
                                  color: _ListColors.oceanDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _StockStatusBadge(isLowStock: isLow),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                              style: const TextStyle(
                                color: InventoryPalette.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (hasRack)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _ListColors.surfaceTint,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: _ListColors.border),
                                ),
                                child: Text(
                                  item.rackLocation!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: InventoryPalette.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _ListColors.surfaceTint,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _ListColors.border),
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
                                        color: _ListColors.oceanDark,
                                      ),
                                    ),
                                    Text(
                                      'Min: ${fmt.format(item.minStock)} ${item.unit}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: InventoryPalette.textMuted,
                                      ),
                                    ),
                                    if (!item.synced)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade50,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.amber.shade300,
                                          ),
                                        ),
                                        child: Text(
                                          'Belum Sync',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.amber.shade900,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: InventoryPalette.textMuted,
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
        ? const Color(0xFFFEF3C7)
        : const Color(0xFFDCFCE7);
    final borderColor = isLowStock
        ? const Color(0xFFFDE68A)
        : const Color(0xFFBBF7D0);
    final textColor = isLowStock
        ? const Color(0xFFB45309)
        : const Color(0xFF15803D);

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

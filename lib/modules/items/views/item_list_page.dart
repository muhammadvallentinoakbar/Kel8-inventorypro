import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/item_image_box.dart';
import '../controllers/item_controller.dart';

/// Halaman Daftar Barang dengan pencarian, filter kategori, dan status stok.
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Barang'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _controller.loadInitialData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.itemForm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Barang'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Obx(
              () => TextField(
                controller: _searchController,
                onChanged: (value) => _controller.searchQuery.value = value,
                decoration: InputDecoration(
                  hintText: 'Cari nama barang atau SKU...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _controller.searchQuery.value.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _controller.searchQuery.value = '';
                          },
                          icon: const Icon(Icons.clear_rounded),
                        )
                      : null,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
          ),
          Obx(() {
            final categories = _controller.categories;
            final selectedId = _controller.selectedCategoryId.value;
            return SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: selectedId == null,
                      onSelected: (_) =>
                          _controller.selectedCategoryId.value = null,
                    ),
                  ),
                  ...categories.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: selectedId == category.id,
                        onSelected: (selected) {
                          _controller.selectedCategoryId.value = selected
                              ? category.id
                              : null;
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 4),
          Obx(() {
            final currentStatus = _controller.stockStatusFilter.value;
            return SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: ItemStockStatusFilter.values.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status.label),
                      selected: currentStatus == status,
                      onSelected: (_) =>
                          _controller.stockStatusFilter.value = status,
                    ),
                  );
                }).toList(),
              ),
            );
          }),
          const SizedBox(height: 4),
          Expanded(
            child: Obx(() {
              if (_controller.isLoading.value && _controller.items.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final filtered = _controller.filteredItems;
              if (filtered.isEmpty) {
                final hasFilter =
                    _controller.searchQuery.value.trim().isNotEmpty ||
                    _controller.selectedCategoryId.value != null ||
                    _controller.stockStatusFilter.value !=
                        ItemStockStatusFilter.all;

                return RefreshIndicator(
                  onRefresh: _controller.loadInitialData,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      Icon(
                        hasFilter
                            ? Icons.search_off_rounded
                            : Icons.inventory_2_outlined,
                        size: 72,
                        color: colorScheme.outline,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        hasFilter
                            ? 'Barang tidak ditemukan'
                            : 'Belum ada barang',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hasFilter
                            ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                            : 'Tambahkan barang pertama Anda untuk mulai memantau stok.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: hasFilter
                            ? OutlinedButton.icon(
                                onPressed: () {
                                  _searchController.clear();
                                  _controller.searchQuery.value = '';
                                  _controller.selectedCategoryId.value = null;
                                  _controller.stockStatusFilter.value =
                                      ItemStockStatusFilter.all;
                                },
                                icon: const Icon(Icons.filter_alt_off_outlined),
                                label: const Text('Reset Filter'),
                              )
                            : FilledButton.icon(
                                onPressed: () => Get.toNamed(Routes.itemForm),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Tambah Barang'),
                              ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _controller.loadInitialData,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return _ItemCard(
                      item: item,
                      onTap: () =>
                          Get.toNamed(Routes.itemDetail, arguments: item),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap});

  final ItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLow = item.isLowStock;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ItemImageBox(
                imageUrl: item.imageUrl,
                localImagePath: item.localImagePath,
                width: 60,
                height: 60,
                borderRadius: 10,
                placeholderIconSize: 26,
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
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StockStatusBadge(isLowStock: isLow),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Stok: ${item.stock} ${item.unit}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Min: ${item.minStock} ${item.unit}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                        if (!item.synced)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.amber.shade300),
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
                  ],
                ),
              ),
            ],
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
        ? Colors.orange.shade100
        : Colors.green.shade100;
    final textColor = isLowStock
        ? Colors.orange.shade900
        : Colors.green.shade900;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isLowStock ? 'Stok Menipis' : 'Stok Aman',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

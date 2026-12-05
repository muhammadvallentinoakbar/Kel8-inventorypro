import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../controllers/stock_transaction_controller.dart';

/// Halaman **Riwayat Transaksi Stok** (IN/OUT) dengan pencarian dan filter tanggal.
class TransactionHistoryPage extends StatefulWidget {
  const TransactionHistoryPage({super.key});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  final TextEditingController _searchController = TextEditingController();

  StockTransactionController get _controller =>
      Get.find<StockTransactionController>();

  @override
  void initState() {
    super.initState();
    _searchController.text = _controller.searchQuery.value;
    if (_controller.transactions.isEmpty && !_controller.isLoading.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.fetchTransactions();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickFilterDate() async {
    final now = DateTime.now();
    final initial = _controller.selectedDateFilter.value ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      _controller.selectedDateFilter.value = picked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventoryPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            onPressed: _controller.fetchTransactions,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        onPressed: () => Get.toNamed(Routes.stockTransaction),
        icon: const Icon(Icons.swap_vert_rounded),
        label: const Text('Catat Transaksi'),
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
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  isDense: true,
                ),
              ),
            ),
          ),
          Obx(() {
            final selectedType = _controller.selectedTypeFilter.value;
            final selectedDate = _controller.selectedDateFilter.value;

            return SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: selectedType == null,
                      onSelected: (_) =>
                          _controller.selectedTypeFilter.value = null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Stok Masuk (IN)'),
                      selected: selectedType == StockTransactionType.inType,
                      onSelected: (selected) {
                        _controller.selectedTypeFilter.value = selected
                            ? StockTransactionType.inType
                            : null;
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Stok Keluar (OUT)'),
                      selected: selectedType == StockTransactionType.outType,
                      onSelected: (selected) {
                        _controller.selectedTypeFilter.value = selected
                            ? StockTransactionType.outType
                            : null;
                      },
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(
                      selectedDate == null
                          ? 'Filter Tanggal'
                          : DateFormat('dd MMM yyyy').format(selectedDate),
                    ),
                    onPressed: _pickFilterDate,
                  ),
                  if (selectedDate != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ActionChip(
                        avatar: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Hapus Tanggal'),
                        onPressed: () =>
                            _controller.selectedDateFilter.value = null,
                      ),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          Expanded(
            child: Obx(() {
              if (_controller.isLoading.value &&
                  _controller.transactions.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final list = _controller.filteredTransactions;
              if (list.isEmpty) {
                final hasFilter =
                    _controller.searchQuery.value.trim().isNotEmpty ||
                    _controller.selectedTypeFilter.value != null ||
                    _controller.selectedDateFilter.value != null;

                return RefreshIndicator(
                  onRefresh: _controller.fetchTransactions,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 60),
                      Icon(
                        hasFilter
                            ? Icons.filter_list_off_rounded
                            : Icons.receipt_long_outlined,
                        size: 72,
                        color: InventoryPalette.textMuted,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        hasFilter
                            ? 'Transaksi tidak ditemukan'
                            : 'Belum ada riwayat transaksi',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: InventoryPalette.slateDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hasFilter
                            ? 'Coba ubah kata kunci pencarian, tipe, atau tanggal transaksi.'
                            : 'Catat stok masuk atau stok keluar pertama Anda untuk melihat riwayat di sini.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: InventoryPalette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: hasFilter
                            ? OutlinedButton.icon(
                                onPressed: () {
                                  _searchController.clear();
                                  _controller.resetFilters();
                                },
                                icon: const Icon(Icons.filter_alt_off_outlined),
                                label: const Text('Reset Filter'),
                              )
                            : FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: InventoryPalette.slateDark,
                                ),
                                onPressed: () =>
                                    Get.toNamed(Routes.stockTransaction),
                                icon: const Icon(Icons.swap_vert_rounded),
                                label: const Text('Catat Transaksi'),
                              ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _controller.fetchTransactions,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      _TransactionCard(tx: list[index]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.tx});

  final StockTransactionModel tx;

  @override
  Widget build(BuildContext context) {
    final isIn = tx.isStockIn;
    final accentColor = isIn
        ? InventoryPalette.accentEmerald
        : InventoryPalette.accentRose;
    final formattedDate = DateFormat(
      'dd MMM yyyy, HH:mm',
    ).format(tx.tanggal.toLocal());
    final formattedQty = NumberFormat.decimalPattern().format(tx.jumlah);
    final unit = tx.itemUnit ?? 'unit';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isIn ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        tx.itemName ?? 'Barang',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: InventoryPalette.slateDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${isIn ? '+' : '-'}$formattedQty $unit (${tx.tipe.code})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'SKU: ${tx.itemSku ?? '-'} • $formattedDate',
                  style: const TextStyle(
                    color: InventoryPalette.textMuted,
                    fontSize: 12.5,
                  ),
                ),
                if (tx.catatan != null && tx.catatan!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    tx.catatan!,
                    style: const TextStyle(
                      color: InventoryPalette.slateMid,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 14,
                      color: InventoryPalette.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Dicatat oleh: ${tx.userName ?? '-'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: InventoryPalette.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (!tx.synced) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(10),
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

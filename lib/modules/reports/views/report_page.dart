import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/report_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../widgets/item_image_box.dart';
import '../controllers/report_controller.dart';
import 'widgets/stock_report_chart.dart';

/// Halaman **Laporan InventoryPro** yang menampilkan ringkasan stok,
/// filter periode, grafik batang transaksi, barang paling sering keluar,
/// riwayat transaksi, dan ekspor PDF.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final TextEditingController _searchController = TextEditingController();

  ReportController get _controller => Get.find<ReportController>();

  @override
  void initState() {
    super.initState();
    _searchController.text = _controller.searchQuery.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.items.isEmpty &&
          _controller.transactions.isEmpty &&
          !_controller.isLoading.value) {
        _controller.loadReport(forceRefreshItems: true);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final active = _controller.activeDateRange;
    final initialRange = DateTimeRange(
      start: active.start.isAfter(now) ? now : active.start,
      end: active.end.isAfter(now) ? now : active.end,
    );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      initialDateRange: initialRange,
      helpText: 'Pilih Rentang Tanggal Laporan',
      saveText: 'Terapkan',
      cancelText: 'Batal',
    );

    if (picked != null) {
      await _controller.setCustomDateRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final numberFormat = NumberFormat('#,##0', 'id_ID');

    return Scaffold(
      backgroundColor: InventoryPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Laporan InventoryPro',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          Obx(() {
            final exporting = _controller.isExportingPdf.value;
            return IconButton(
              tooltip: 'Ekspor Laporan PDF',
              onPressed: exporting ? null : _controller.exportPdf,
              icon: exporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.picture_as_pdf_rounded),
            );
          }),
          Obx(() {
            final busy = _controller.isLoading.value;
            return IconButton(
              tooltip: 'Muat Ulang Laporan',
              onPressed: busy ? null : _controller.refreshReport,
              icon: busy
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
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _controller.refreshReport,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTabletOrDesktop = constraints.maxWidth >= 720;
            final isWideDesktop = constraints.maxWidth >= 960;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isTabletOrDesktop ? 28 : 16,
                vertical: 20,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1160),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Obx(
                          () => _PeriodHeaderCard(
                            selectedPeriod: _controller.selectedPeriod.value,
                            periodLabel:
                                _controller.activeDateRange.formattedLabel,
                            isLoading: _controller.isLoading.value,
                            isExporting: _controller.isExportingPdf.value,
                            isWide: isTabletOrDesktop,
                            onSelectPeriod: (period) {
                              if (period == ReportPeriodType.custom) {
                                _pickCustomDateRange();
                              } else {
                                _controller.selectPeriod(period);
                              }
                            },
                            onPickCustomRange: _pickCustomDateRange,
                            onExportPdf: _controller.exportPdf,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Obx(() {
                          final err = _controller.errorMessage.value;
                          if (err == null || err.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _ErrorBanner(
                              message: err,
                              onRetry: _controller.refreshReport,
                            ),
                          );
                        }),
                        Obx(() {
                          if (_controller.isLoading.value) {
                            return const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: LinearProgressIndicator(minHeight: 3),
                            );
                          }
                          return const SizedBox.shrink();
                        }),
                        Obx(
                          () => _SummarySection(
                            summary: _controller.summary,
                            numberFormat: numberFormat,
                            isWide: isTabletOrDesktop,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (isWideDesktop)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 7,
                                child: Obx(
                                  () => StockReportChart(
                                    buckets: _controller.chartBuckets,
                                    periodLabel: _controller
                                        .activeDateRange
                                        .formattedLabel,
                                    isLoading: _controller.isLoading.value,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 5,
                                child: Obx(
                                  () => _TopOutgoingSection(
                                    items: _controller.topOutgoingItems,
                                    numberFormat: numberFormat,
                                    isLoading: _controller.isLoading.value,
                                  ),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          Obx(
                            () => StockReportChart(
                              buckets: _controller.chartBuckets,
                              periodLabel:
                                  _controller.activeDateRange.formattedLabel,
                              isLoading: _controller.isLoading.value,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Obx(
                            () => _TopOutgoingSection(
                              items: _controller.topOutgoingItems,
                              numberFormat: numberFormat,
                              isLoading: _controller.isLoading.value,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Obx(
                          () => _TransactionHistorySection(
                            transactions: _controller.filteredTransactions,
                            selectedType: _controller.selectedTypeFilter.value,
                            searchQuery: _controller.searchQuery.value,
                            searchController: _searchController,
                            isWide: isTabletOrDesktop,
                            isLoading: _controller.isLoading.value,
                            numberFormat: numberFormat,
                            onSearchChanged: (val) =>
                                _controller.searchQuery.value = val,
                            onClearSearch: () {
                              _searchController.clear();
                              _controller.searchQuery.value = '';
                            },
                            onTypeChanged: (type) =>
                                _controller.selectedTypeFilter.value = type,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PeriodHeaderCard extends StatelessWidget {
  const _PeriodHeaderCard({
    required this.selectedPeriod,
    required this.periodLabel,
    required this.isLoading,
    required this.isExporting,
    required this.isWide,
    required this.onSelectPeriod,
    required this.onPickCustomRange,
    required this.onExportPdf,
  });

  final ReportPeriodType selectedPeriod;
  final String periodLabel;
  final bool isLoading;
  final bool isExporting;
  final bool isWide;
  final ValueChanged<ReportPeriodType> onSelectPeriod;
  final VoidCallback onPickCustomRange;
  final VoidCallback onExportPdf;

  @override
  Widget build(BuildContext context) {
    final exportBtn = FilledButton.icon(
      onPressed: isExporting ? null : onExportPdf,
      style: FilledButton.styleFrom(
        backgroundColor: InventoryPalette.accentAmber,
        foregroundColor: InventoryPalette.slateDark,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: isExporting
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: InventoryPalette.slateDark,
              ),
            )
          : const Icon(Icons.picture_as_pdf_rounded, size: 19),
      label: Text(
        isExporting ? 'Membuat PDF...' : 'Ekspor PDF',
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isWide)
            Row(
              children: [
                Expanded(child: _HeaderTitle(periodLabel: periodLabel)),
                const SizedBox(width: 12),
                exportBtn,
              ],
            )
          else ...[
            _HeaderTitle(periodLabel: periodLabel),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: exportBtn),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ReportPeriodType.values.map((period) {
              final isSelected = selectedPeriod == period;
              return ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (period == ReportPeriodType.custom) ...[
                      Icon(
                        Icons.date_range_rounded,
                        size: 16,
                        color: isSelected
                            ? Colors.white
                            : InventoryPalette.slateMid,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(period.label),
                  ],
                ),
                selected: isSelected,
                onSelected: isLoading ? null : (_) => onSelectPeriod(period),
                selectedColor: InventoryPalette.slateDark,
                backgroundColor: InventoryPalette.inputFill,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : InventoryPalette.slateMid,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                side: BorderSide(
                  color: isSelected
                      ? InventoryPalette.slateDark
                      : InventoryPalette.cardBorder,
                ),
              );
            }).toList(),
          ),
          if (selectedPeriod == ReportPeriodType.custom) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: isLoading ? null : onPickCustomRange,
                icon: const Icon(Icons.edit_calendar_rounded, size: 17),
                label: const Text('Ubah Rentang Tanggal Khusus'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderTitle extends StatelessWidget {
  const _HeaderTitle({required this.periodLabel});

  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Filter Periode Laporan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: InventoryPalette.slateDark,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              size: 14,
              color: InventoryPalette.accentIndigo,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Periode aktif: $periodLabel',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: InventoryPalette.textMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.summary,
    required this.numberFormat,
    required this.isWide,
  });

  final ReportSummary summary;
  final NumberFormat numberFormat;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _KpiCardData(
        title: 'Total Barang Masuk',
        value: numberFormat.format(summary.totalStockIn),
        subtitle: 'Unit masuk pada periode ini',
        icon: Icons.south_west_rounded,
        color: InventoryPalette.accentEmerald,
      ),
      _KpiCardData(
        title: 'Total Barang Keluar',
        value: numberFormat.format(summary.totalStockOut),
        subtitle: 'Unit keluar pada periode ini',
        icon: Icons.north_east_rounded,
        color: InventoryPalette.accentRose,
      ),
      _KpiCardData(
        title: 'Jumlah Transaksi Masuk',
        value: numberFormat.format(summary.inTransactionCount),
        subtitle: 'Transaksi IN tercatat',
        icon: Icons.add_shopping_cart_rounded,
        color: const Color(0xFF0284C7),
      ),
      _KpiCardData(
        title: 'Jumlah Transaksi Keluar',
        value: numberFormat.format(summary.outTransactionCount),
        subtitle: 'Transaksi OUT tercatat',
        icon: Icons.outbox_rounded,
        color: InventoryPalette.accentAmber,
      ),
      _KpiCardData(
        title: 'Total Jenis Barang',
        value: numberFormat.format(summary.totalItemTypes),
        subtitle: 'Produk aktif di inventaris',
        icon: Icons.inventory_2_rounded,
        color: InventoryPalette.accentIndigo,
      ),
      _KpiCardData(
        title: 'Barang Stok Menipis',
        value: numberFormat.format(summary.lowStockItemCount),
        subtitle: 'Stok <= batas minimum',
        icon: Icons.warning_amber_rounded,
        color: summary.lowStockItemCount > 0
            ? InventoryPalette.accentRose
            : InventoryPalette.accentEmerald,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : (constraints.maxWidth >= 520 ? 2 : 1);
        const spacing = 12.0;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards.map((card) {
            return SizedBox(
              width: itemWidth,
              child: _KpiCard(data: card),
            );
          }).toList(),
        );
      },
    );
  }
}

class _KpiCardData {
  const _KpiCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});

  final _KpiCardData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, color: data.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: InventoryPalette.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: InventoryPalette.slateDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: InventoryPalette.textMuted,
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

class _TopOutgoingSection extends StatelessWidget {
  const _TopOutgoingSection({
    required this.items,
    required this.numberFormat,
    required this.isLoading,
  });

  final List<TopOutgoingItem> items;
  final NumberFormat numberFormat;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Barang Paling Sering Keluar',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: InventoryPalette.slateDark,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Diurutkan dari total stok keluar (OUT) terbanyak',
            style: TextStyle(
              fontSize: 12.5,
              color: InventoryPalette.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          if (isLoading && items.isEmpty)
            const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: InventoryPalette.inputFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: InventoryPalette.cardBorder),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.inventory_outlined,
                    size: 36,
                    color: InventoryPalette.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada barang keluar pada periode ini',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: InventoryPalette.slateMid,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length > 8 ? 8 : items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: InventoryPalette.inputFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: InventoryPalette.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: index == 0
                              ? InventoryPalette.accentAmber
                              : InventoryPalette.slateDark,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: index == 0
                                ? InventoryPalette.slateDark
                                : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ItemImageBox(
                        imageUrl: item.imageUrl,
                        width: 44,
                        height: 44,
                        borderRadius: 10,
                        placeholderIconSize: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.itemName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: InventoryPalette.slateDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'SKU: ${item.sku} • ${item.transactionCount}x keluar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: InventoryPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: InventoryPalette.accentRose.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '-${numberFormat.format(item.totalOut)} ${item.unit}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: InventoryPalette.accentRose,
                          ),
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

class _TransactionHistorySection extends StatelessWidget {
  const _TransactionHistorySection({
    required this.transactions,
    required this.selectedType,
    required this.searchQuery,
    required this.searchController,
    required this.isWide,
    required this.isLoading,
    required this.numberFormat,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onTypeChanged,
  });

  final List<StockTransactionModel> transactions;
  final StockTransactionType? selectedType;
  final String searchQuery;
  final TextEditingController searchController;
  final bool isWide;
  final bool isLoading;
  final NumberFormat numberFormat;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<StockTransactionType?> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ringkasan & Riwayat Transaksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: InventoryPalette.slateDark,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Daftar transaksi stok sesuai periode dan filter aktif',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: InventoryPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: InventoryPalette.inputFill,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: InventoryPalette.cardBorder),
                ),
                child: Text(
                  '${numberFormat.format(transactions.length)} data',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: InventoryPalette.slateMid,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isWide)
            Row(
              children: [
                Expanded(child: _buildSearchField()),
                const SizedBox(width: 12),
                _buildTypeChips(),
              ],
            )
          else ...[
            _buildSearchField(),
            const SizedBox(height: 10),
            _buildTypeChips(),
          ],
          const SizedBox(height: 16),
          if (isLoading && transactions.isEmpty)
            const SizedBox(
              height: 160,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (transactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: InventoryPalette.inputFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: InventoryPalette.cardBorder),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 40,
                    color: InventoryPalette.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tidak ada riwayat transaksi ditemukan',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: InventoryPalette.slateMid,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Coba ubah filter periode, jenis transaksi, atau kata kunci pencarian.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: InventoryPalette.textMuted,
                    ),
                  ),
                ],
              ),
            )
          else if (isWide)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 760),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    InventoryPalette.inputFill,
                  ),
                  columns: const [
                    DataColumn(label: Text('Tanggal')),
                    DataColumn(label: Text('Nama Barang')),
                    DataColumn(label: Text('SKU')),
                    DataColumn(label: Text('Jenis')),
                    DataColumn(label: Text('Jumlah'), numeric: true),
                    DataColumn(label: Text('Catatan')),
                  ],
                  rows: transactions.map((tx) {
                    final isIn = tx.isStockIn;
                    final badgeColor = isIn
                        ? InventoryPalette.accentEmerald
                        : InventoryPalette.accentRose;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(dateFormat.format(tx.tanggal.toLocal())),
                        ),
                        DataCell(
                          Text(
                            tx.itemName ?? 'Barang',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text(tx.itemSku ?? '-')),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tx.tipe.code,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${isIn ? '+' : '-'}${numberFormat.format(tx.jumlah)} ${tx.itemUnit ?? ''}'
                                .trim(),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                            ),
                          ),
                        ),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: Text(
                              (tx.catatan == null || tx.catatan!.trim().isEmpty)
                                  ? '-'
                                  : tx.catatan!.trim(),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final tx = transactions[index];
                final isIn = tx.isStockIn;
                final badgeColor = isIn
                    ? InventoryPalette.accentEmerald
                    : InventoryPalette.accentRose;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: InventoryPalette.inputFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: InventoryPalette.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${tx.tipe.code} • ${tx.tipe.label}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: badgeColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${isIn ? '+' : '-'}${numberFormat.format(tx.jumlah)} ${tx.itemUnit ?? ''}'
                                .trim(),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: badgeColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tx.itemName ?? 'Barang',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: InventoryPalette.slateDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'SKU: ${tx.itemSku ?? '-'} • ${dateFormat.format(tx.tanggal.toLocal())}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: InventoryPalette.textMuted,
                        ),
                      ),
                      if (tx.catatan != null && tx.catatan!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Catatan: ${tx.catatan!.trim()}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: InventoryPalette.slateMid,
                            ),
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

  Widget _buildSearchField() {
    return TextField(
      controller: searchController,
      onChanged: onSearchChanged,
      decoration: InputDecoration(
        hintText: 'Cari nama barang atau SKU...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                onPressed: onClearSearch,
                icon: const Icon(Icons.clear_rounded),
              )
            : null,
        filled: true,
        fillColor: InventoryPalette.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: InventoryPalette.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: InventoryPalette.cardBorder),
        ),
        isDense: true,
      ),
    );
  }

  Widget _buildTypeChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        ChoiceChip(
          label: const Text('Semua'),
          selected: selectedType == null,
          onSelected: (_) => onTypeChanged(null),
          selectedColor: InventoryPalette.slateDark,
          labelStyle: TextStyle(
            color: selectedType == null
                ? Colors.white
                : InventoryPalette.slateMid,
            fontWeight: FontWeight.w600,
          ),
        ),
        ChoiceChip(
          label: const Text('Masuk (IN)'),
          selected: selectedType == StockTransactionType.inType,
          onSelected: (_) => onTypeChanged(StockTransactionType.inType),
          selectedColor: InventoryPalette.accentEmerald,
          labelStyle: TextStyle(
            color: selectedType == StockTransactionType.inType
                ? Colors.white
                : InventoryPalette.slateMid,
            fontWeight: FontWeight.w600,
          ),
        ),
        ChoiceChip(
          label: const Text('Keluar (OUT)'),
          selected: selectedType == StockTransactionType.outType,
          onSelected: (_) => onTypeChanged(StockTransactionType.outType),
          selectedColor: InventoryPalette.accentRose,
          labelStyle: TextStyle(
            color: selectedType == StockTransactionType.outType
                ? Colors.white
                : InventoryPalette.slateMid,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: InventoryPalette.accentRose,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

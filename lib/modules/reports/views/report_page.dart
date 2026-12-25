import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../data/models/report_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../controllers/report_controller.dart';
import 'widgets/stock_report_chart.dart';

/// Palet warna Luxury Dark Gold untuk halaman Laporan InventoryPro.
class _ReportColors {
  _ReportColors._();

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
  static const Color roseCritical = Color(0xFFF43F5E);
  static const Color roseText = Color(0xFFFCA5A5);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD978), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

enum _StockConditionFilter {
  all('Semua'),
  safe('Stok Aman'),
  low('Stok Menipis'),
  out('Stok Habis');

  const _StockConditionFilter(this.label);
  final String label;
}

/// Halaman **Laporan Inventory** bertema **Luxury Dark Gold Analytics Dashboard**
/// yang menampilkan filter periode, 6 KPI inventaris, grafik masuk/keluar,
/// distribusi kategori, kondisi stok, barang paling sering keluar, tabel
/// transaksi, laporan kondisi stok barang, dan ekspor PDF.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _stockSearchController = TextEditingController();

  int _txPage = 1;
  int _txRowsPerPage = 10;

  String _stockSearchQuery = '';
  _StockConditionFilter _stockFilter = _StockConditionFilter.all;
  int _stockPage = 1;
  int _stockRowsPerPage = 10;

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
    _stockSearchController.dispose();
    super.dispose();
  }

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _ReportColors.bgPrimary,
      canvasColor: _ReportColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _ReportColors.goldPrimary,
        onPrimary: _ReportColors.bgPrimary,
        secondary: _ReportColors.goldHighlight,
        surface: _ReportColors.cardBg,
        onSurface: _ReportColors.textPrimary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _ReportColors.goldHighlight,
        selectionColor: _ReportColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: _ReportColors.goldHighlight,
      ),
    );
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final active = _controller.activeDateRange;
    final rawStart = DateTime(
      active.start.year,
      active.start.month,
      active.start.day,
    );
    final rawEnd = DateTime(
      active.end.year,
      active.end.month,
      active.end.day,
    );
    final clampedStart = rawStart.isAfter(today) ? today : rawStart;
    final clampedEnd = rawEnd.isAfter(today)
        ? today
        : (rawEnd.isBefore(clampedStart) ? clampedStart : rawEnd);

    final picked = await showGeneralDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pemilih rentang tanggal',
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) {
        return _LuxuryCustomDateRangeDialog(
          firstDate: DateTime(2020),
          lastDate: DateTime(now.year + 2, 12, 31),
          initialStart: clampedStart,
          initialEnd: clampedEnd,
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );

    if (picked != null) {
      setState(() => _txPage = 1);
      await _controller.setCustomDateRange(picked.start, picked.end);
    }
  }

  Future<void> _resetPeriodAndFilters() async {
    _searchController.clear();
    _controller.searchQuery.value = '';
    _controller.selectedTypeFilter.value = null;
    _controller.customStartDate.value = null;
    _controller.customEndDate.value = null;
    setState(() => _txPage = 1);
    await _controller.selectPeriod(ReportPeriodType.thisMonth);
  }

  List<ItemModel> _filteredStockItems(List<ItemModel> allItems) {
    final q = _stockSearchQuery.trim().toLowerCase();
    return allItems.where((item) {
      switch (_stockFilter) {
        case _StockConditionFilter.all:
          break;
        case _StockConditionFilter.safe:
          if (item.isLowStock) return false;
        case _StockConditionFilter.low:
          if (!(item.isLowStock && item.stock > 0)) return false;
        case _StockConditionFilter.out:
          if (item.stock > 0) return false;
      }

      if (q.isEmpty) return true;
      final cat = (item.categoryName ?? '').toLowerCase();
      return item.name.toLowerCase().contains(q) ||
          item.sku.toLowerCase().contains(q) ||
          cat.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final numberFormat = NumberFormat('#,##0', 'id_ID');

    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Scaffold(
        backgroundColor: _ReportColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: _ReportColors.bgPrimary,
          foregroundColor: _ReportColors.textPrimary,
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
                    _ReportColors.goldPrimary.withValues(alpha: 0.42),
                    _ReportColors.goldHighlight.withValues(alpha: 0.55),
                    _ReportColors.goldPrimary.withValues(alpha: 0.42),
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
                      _ReportColors.goldHighlight,
                      _ReportColors.goldPrimary,
                      _ReportColors.goldDeep,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _ReportColors.goldHighlight.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _ReportColors.goldPrimary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  size: 19,
                  color: _ReportColors.bgPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laporan Inventory',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: _ReportColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _ReportColors.goldHighlight,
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
              final exporting = _controller.isExportingPdf.value;
              return _LuxuryAppBarIconButton(
                tooltip: 'Ekspor Laporan PDF',
                icon: Icons.picture_as_pdf_rounded,
                isLoading: exporting,
                onPressed: exporting ? null : _controller.exportPdf,
              );
            }),
            Obx(() {
              final busy = _controller.isLoading.value;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _LuxuryAppBarIconButton(
                  tooltip: 'Muat Ulang Laporan',
                  icon: Icons.refresh_rounded,
                  isLoading: busy,
                  onPressed: busy ? null : _controller.refreshReport,
                ),
              );
            }),
          ],
        ),
        body: Stack(
          children: [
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
                        _ReportColors.goldPrimary.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            RefreshIndicator(
              color: _ReportColors.goldHighlight,
              backgroundColor: _ReportColors.cardBg,
              onRefresh: _controller.refreshReport,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final isTabletOrDesktop = w >= 720;
                  final isWideDesktop = w >= 1040;
                  final hPad = w >= 1280 ? 32.0 : (w >= 720 ? 24.0 : 16.0);

                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: hPad,
                      vertical: 20,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1600),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Obx(
                              () => SaasEntrance(
                                delay: const Duration(milliseconds: 20),
                                child: _ReportHeaderAndFilterCard(
                                  selectedPeriod:
                                      _controller.selectedPeriod.value,
                                  periodLabel: _controller
                                      .activeDateRange
                                      .formattedLabel,
                                  isLoading: _controller.isLoading.value,
                                  isExporting:
                                      _controller.isExportingPdf.value,
                                  isWide: isTabletOrDesktop,
                                  hasNonDefaultPeriod:
                                      _controller.selectedPeriod.value !=
                                          ReportPeriodType.thisMonth ||
                                      _controller.selectedTypeFilter.value !=
                                          null ||
                                      _controller.searchQuery.value.isNotEmpty,
                                  onNavigateDashboard: () =>
                                      Get.offAllNamed(Routes.dashboard),
                                  onSelectPeriod: (period) {
                                    if (period == ReportPeriodType.custom) {
                                      _pickCustomDateRange();
                                    } else {
                                      setState(() => _txPage = 1);
                                      _controller.selectPeriod(period);
                                    }
                                  },
                                  onPickCustomRange: _pickCustomDateRange,
                                  onReset: _resetPeriodAndFilters,
                                  onExportPdf: _controller.exportPdf,
                                ),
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
                                  padding: EdgeInsets.only(bottom: 14),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(99),
                                    ),
                                    child: LinearProgressIndicator(
                                      minHeight: 3,
                                      color: _ReportColors.goldHighlight,
                                      backgroundColor: _ReportColors.cardBg,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            }),
                            Obx(
                              () => SaasEntrance(
                                delay: const Duration(milliseconds: 55),
                                child: _SummarySection(
                                  summary: _controller.summary,
                                  items: _controller.items.toList(),
                                  numberFormat: numberFormat,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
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
                                  const SizedBox(width: 18),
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
                                  periodLabel: _controller
                                      .activeDateRange
                                      .formattedLabel,
                                  isLoading: _controller.isLoading.value,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Obx(
                                () => _TopOutgoingSection(
                                  items: _controller.topOutgoingItems,
                                  numberFormat: numberFormat,
                                  isLoading: _controller.isLoading.value,
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            if (isWideDesktop)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: Obx(
                                      () => CategoryDistributionChart(
                                        items: _controller.items.toList(),
                                        isLoading: _controller.isLoading.value,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: 6,
                                    child: Obx(
                                      () => StockConditionChartCard(
                                        items: _controller.items.toList(),
                                        isLoading: _controller.isLoading.value,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              Obx(
                                () => CategoryDistributionChart(
                                  items: _controller.items.toList(),
                                  isLoading: _controller.isLoading.value,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Obx(
                                () => StockConditionChartCard(
                                  items: _controller.items.toList(),
                                  isLoading: _controller.isLoading.value,
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            Obx(() {
                              final itemLookup = {
                                for (final item in _controller.items)
                                  item.id: item,
                              };
                              final allTx = _controller.filteredTransactions;
                              final safeRows =
                                  _txRowsPerPage > 0 ? _txRowsPerPage : 10;
                              final totalPages = math.max(
                                1,
                                (allTx.length / safeRows).ceil(),
                              );
                              final effectivePage = _txPage > 0
                                  ? _txPage.clamp(1, totalPages)
                                  : 1;
                              final startIdx = (effectivePage - 1) * safeRows;
                              final endIdx = math.min(
                                startIdx + safeRows,
                                allTx.length,
                              );
                              final pagedTx = allTx.isEmpty
                                  ? const <StockTransactionModel>[]
                                  : allTx.sublist(startIdx, endIdx);

                              return _TransactionHistorySection(
                                transactions: pagedTx,
                                totalTransactionCount: allTx.length,
                                itemLookup: itemLookup,
                                selectedType:
                                    _controller.selectedTypeFilter.value,
                                searchQuery: _controller.searchQuery.value,
                                searchController: _searchController,
                                isWide: isTabletOrDesktop,
                                isLoading: _controller.isLoading.value,
                                numberFormat: numberFormat,
                                currentPage: effectivePage,
                                totalPages: totalPages,
                                rowsPerPage: safeRows,
                                startIndex: allTx.isEmpty ? 0 : startIdx + 1,
                                endIndex: endIdx,
                                onPageChanged: (p) =>
                                    setState(() => _txPage = p),
                                onRowsPerPageChanged: (n) => setState(() {
                                  _txRowsPerPage = n;
                                  _txPage = 1;
                                }),
                                onSearchChanged: (val) {
                                  _controller.searchQuery.value = val;
                                  setState(() => _txPage = 1);
                                },
                                onClearSearch: () {
                                  _searchController.clear();
                                  _controller.searchQuery.value = '';
                                  setState(() => _txPage = 1);
                                },
                                onTypeChanged: (type) {
                                  _controller.selectedTypeFilter.value = type;
                                  setState(() => _txPage = 1);
                                },
                              );
                            }),
                            const SizedBox(height: 18),
                            Obx(() {
                              final allItems = _controller.items.toList();
                              final filteredStock = _filteredStockItems(
                                allItems,
                              );
                              final safeRows = _stockRowsPerPage > 0
                                  ? _stockRowsPerPage
                                  : 10;
                              final totalPages = math.max(
                                1,
                                (filteredStock.length / safeRows).ceil(),
                              );
                              final effectivePage = _stockPage > 0
                                  ? _stockPage.clamp(1, totalPages)
                                  : 1;
                              final startIdx = (effectivePage - 1) * safeRows;
                              final endIdx = math.min(
                                startIdx + safeRows,
                                filteredStock.length,
                              );
                              final pagedStock = filteredStock.isEmpty
                                  ? const <ItemModel>[]
                                  : filteredStock.sublist(startIdx, endIdx);

                              return _StockInventoryReportSection(
                                items: pagedStock,
                                totalFilteredCount: filteredStock.length,
                                searchController: _stockSearchController,
                                searchQuery: _stockSearchQuery,
                                selectedFilter: _stockFilter,
                                isWide: isTabletOrDesktop,
                                isLoading: _controller.isLoading.value,
                                numberFormat: numberFormat,
                                currentPage: effectivePage,
                                totalPages: totalPages,
                                rowsPerPage: safeRows,
                                startIndex: filteredStock.isEmpty
                                    ? 0
                                    : startIdx + 1,
                                endIndex: endIdx,
                                onSearchChanged: (val) => setState(() {
                                  _stockSearchQuery = val;
                                  _stockPage = 1;
                                }),
                                onClearSearch: () {
                                  _stockSearchController.clear();
                                  setState(() {
                                    _stockSearchQuery = '';
                                    _stockPage = 1;
                                  });
                                },
                                onFilterChanged: (f) => setState(() {
                                  _stockFilter = f;
                                  _stockPage = 1;
                                }),
                                onPageChanged: (p) =>
                                    setState(() => _stockPage = p),
                                onRowsPerPageChanged: (n) => setState(() {
                                  _stockRowsPerPage = n;
                                  _stockPage = 1;
                                }),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportHeaderAndFilterCard extends StatelessWidget {
  const _ReportHeaderAndFilterCard({
    required this.selectedPeriod,
    required this.periodLabel,
    required this.isLoading,
    required this.isExporting,
    required this.isWide,
    required this.hasNonDefaultPeriod,
    required this.onNavigateDashboard,
    required this.onSelectPeriod,
    required this.onPickCustomRange,
    required this.onReset,
    required this.onExportPdf,
  });

  final ReportPeriodType selectedPeriod;
  final String periodLabel;
  final bool isLoading;
  final bool isExporting;
  final bool isWide;
  final bool hasNonDefaultPeriod;
  final VoidCallback onNavigateDashboard;
  final ValueChanged<ReportPeriodType> onSelectPeriod;
  final VoidCallback onPickCustomRange;
  final VoidCallback onReset;
  final VoidCallback onExportPdf;

  @override
  Widget build(BuildContext context) {
    final headerText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: onNavigateDashboard,
              child: const Text(
                'Dashboard',
                style: TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Text.rich(
              TextSpan(
                text: '/  ',
                style: TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 11.5,
                ),
                children: [
                  TextSpan(
                    text: 'Laporan Inventory',
                    style: TextStyle(
                      color: _ReportColors.goldHighlight,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Analisis & Laporan Stok Barang',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: _ReportColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Pantau dan analisis kondisi inventaris secara menyeluruh berdasarkan periode transaksi.',
          style: TextStyle(
            fontSize: 12.5,
            color: _ReportColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: _ReportColors.cardInner,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _ReportColors.goldPrimary.withValues(alpha: 0.28),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 13.5,
                color: _ReportColors.goldHighlight,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  'Periode aktif: $periodLabel',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _ReportColors.goldHighlight,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final exportButton = _GoldGradientButton(
      onPressed: isExporting ? null : onExportPdf,
      isLoading: isExporting,
      icon: Icons.picture_as_pdf_rounded,
      label: isExporting ? 'Membuat PDF...' : 'Export PDF',
    );

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: headerText),
                const SizedBox(width: 16),
                exportButton,
              ],
            )
          else ...[
            headerText,
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: exportButton),
          ],
          const SizedBox(height: 16),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _ReportColors.goldPrimary.withValues(alpha: 0.35),
                  _ReportColors.goldPrimary.withValues(alpha: 0.05),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...ReportPeriodType.values.map((period) {
                final isSelected = selectedPeriod == period;
                return _LuxuryPeriodPill(
                  label: period.label,
                  icon: period == ReportPeriodType.custom
                      ? Icons.date_range_rounded
                      : null,
                  isSelected: isSelected,
                  onTap: isLoading ? null : () => onSelectPeriod(period),
                );
              }),
              if (selectedPeriod == ReportPeriodType.custom)
                OutlinedButton.icon(
                  onPressed: isLoading ? null : onPickCustomRange,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ReportColors.goldHighlight,
                    backgroundColor: _ReportColors.cardInner,
                    side: BorderSide(
                      color: _ReportColors.goldPrimary.withValues(alpha: 0.36),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.edit_calendar_rounded, size: 15),
                  label: const Text(
                    'Ubah Tanggal',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              if (hasNonDefaultPeriod)
                OutlinedButton.icon(
                  onPressed: isLoading ? null : onReset,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ReportColors.textSecondary,
                    backgroundColor: _ReportColors.cardInner,
                    side: BorderSide(
                      color: _ReportColors.goldPrimary.withValues(alpha: 0.24),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 15),
                  label: const Text(
                    'Reset',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.summary,
    required this.items,
    required this.numberFormat,
  });

  final ReportSummary summary;
  final List<ItemModel> items;
  final NumberFormat numberFormat;

  @override
  Widget build(BuildContext context) {
    final totalStock = items.fold<int>(0, (sum, i) => sum + i.stock);
    final outOfStockCount = items.where((i) => i.stock <= 0).length;

    final cards = [
      _KpiCardData(
        title: 'Total Jenis Barang',
        value: numberFormat.format(summary.totalItemTypes),
        subtitle: 'Produk aktif di inventaris',
        icon: Icons.inventory_2_rounded,
        color: _ReportColors.goldHighlight,
      ),
      _KpiCardData(
        title: 'Total Stok',
        value: numberFormat.format(totalStock),
        subtitle: 'Akumulasi unit seluruh barang',
        icon: Icons.warehouse_outlined,
        color: _ReportColors.goldPrimary,
      ),
      _KpiCardData(
        title: 'Total Barang Masuk',
        value: numberFormat.format(summary.totalStockIn),
        subtitle: '${numberFormat.format(summary.inTransactionCount)} transaksi IN',
        icon: Icons.south_west_rounded,
        color: _ReportColors.emeraldText,
      ),
      _KpiCardData(
        title: 'Total Barang Keluar',
        value: numberFormat.format(summary.totalStockOut),
        subtitle:
            '${numberFormat.format(summary.outTransactionCount)} transaksi OUT',
        icon: Icons.north_east_rounded,
        color: _ReportColors.roseText,
      ),
      _KpiCardData(
        title: 'Stok Menipis',
        value: numberFormat.format(summary.lowStockItemCount),
        subtitle: 'Stok <= batas minimum',
        icon: Icons.warning_amber_rounded,
        color: summary.lowStockItemCount > 0
            ? _ReportColors.amberText
            : _ReportColors.emeraldText,
      ),
      _KpiCardData(
        title: 'Stok Habis',
        value: numberFormat.format(outOfStockCount),
        subtitle: 'Stok 0 unit tersedia',
        icon: Icons.error_outline_rounded,
        color: outOfStockCount > 0
            ? _ReportColors.roseText
            : _ReportColors.emeraldText,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1040
            ? 3
            : (constraints.maxWidth >= 560 ? 2 : 1);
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

class _KpiCard extends StatefulWidget {
  const _KpiCard({required this.data});

  final _KpiCardData data;

  @override
  State<_KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<_KpiCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _ReportColors.cardBg.withValues(alpha: 0.96),
              _ReportColors.bgSecondary.withValues(alpha: 0.96),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hovered
                ? _ReportColors.goldHighlight.withValues(alpha: 0.5)
                : _ReportColors.goldPrimary.withValues(alpha: 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.42),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
            if (_hovered)
              BoxShadow(
                color: data.color.withValues(alpha: 0.12),
                blurRadius: 14,
              ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: data.color.withValues(alpha: 0.34)),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _ReportColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data.value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: data.color,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: _ReportColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _ReportColors.goldPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  size: 18,
                  color: _ReportColors.goldHighlight,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Barang Paling Sering Keluar',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: _ReportColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Diurutkan dari total stok keluar (OUT) terbanyak',
                      style: TextStyle(
                        fontSize: 12,
                        color: _ReportColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isLoading && items.isEmpty)
            const SizedBox(
              height: 195,
              child: Center(
                child: CircularProgressIndicator(
                  color: _ReportColors.goldHighlight,
                ),
              ),
            )
          else if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _ReportColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.inventory_outlined,
                    size: 36,
                    color: _ReportColors.textSecondary,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada barang keluar pada periode ini',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _ReportColors.textPrimary,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length > 6 ? 6 : items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                final isFirst = index == 0;
                return Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: _ReportColors.cardInner,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _ReportColors.goldPrimary.withValues(
                        alpha: isFirst ? 0.36 : 0.16,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: isFirst ? _ReportColors.goldGradient : null,
                          color: isFirst ? null : _ReportColors.cardBg,
                          borderRadius: BorderRadius.circular(8),
                          border: isFirst
                              ? null
                              : Border.all(
                                  color: _ReportColors.goldPrimary.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isFirst
                                ? _ReportColors.bgPrimary
                                : _ReportColors.goldHighlight,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ItemImageBox(
                        imageUrl: item.imageUrl,
                        width: 42,
                        height: 42,
                        borderRadius: 10,
                        placeholderIconSize: 20,
                        backgroundColor: _ReportColors.cardBg,
                        borderColor: _ReportColors.goldPrimary.withValues(
                          alpha: 0.25,
                        ),
                        placeholderIconColor: _ReportColors.goldPrimary,
                      ),
                      const SizedBox(width: 11),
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
                                color: _ReportColors.textPrimary,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'SKU: ${item.sku} • ${item.transactionCount}x keluar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _ReportColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _ReportColors.roseCritical.withValues(
                            alpha: 0.14,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _ReportColors.roseCritical.withValues(
                              alpha: 0.36,
                            ),
                          ),
                        ),
                        child: Text(
                          '-${numberFormat.format(item.totalOut)} ${item.unit}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _ReportColors.roseText,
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
    required this.totalTransactionCount,
    required this.itemLookup,
    required this.selectedType,
    required this.searchQuery,
    required this.searchController,
    required this.isWide,
    required this.isLoading,
    required this.numberFormat,
    required this.currentPage,
    required this.totalPages,
    required this.rowsPerPage,
    required this.startIndex,
    required this.endIndex,
    required this.onPageChanged,
    required this.onRowsPerPageChanged,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onTypeChanged,
  });

  final List<StockTransactionModel> transactions;
  final int totalTransactionCount;
  final Map<String, ItemModel> itemLookup;
  final StockTransactionType? selectedType;
  final String searchQuery;
  final TextEditingController searchController;
  final bool isWide;
  final bool isLoading;
  final NumberFormat numberFormat;
  final int currentPage;
  final int totalPages;
  final int rowsPerPage;
  final int startIndex;
  final int endIndex;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onRowsPerPageChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<StockTransactionType?> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _ReportColors.goldPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 18,
                  color: _ReportColors.goldHighlight,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laporan Riwayat Transaksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _ReportColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Daftar transaksi stok masuk & keluar sesuai periode dan filter aktif',
                      style: TextStyle(
                        fontSize: 12,
                        color: _ReportColors.textSecondary,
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
                  color: _ReportColors.cardInner,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _ReportColors.goldPrimary.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  '${numberFormat.format(totalTransactionCount)} data',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _ReportColors.goldHighlight,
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
              child: Center(
                child: CircularProgressIndicator(
                  color: _ReportColors.goldHighlight,
                ),
              ),
            )
          else if (transactions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _ReportColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 40,
                    color: _ReportColors.textSecondary,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tidak ada riwayat transaksi ditemukan',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _ReportColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Coba ubah filter periode, jenis transaksi, atau kata kunci pencarian.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: _ReportColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else if (isWide)
            Container(
              decoration: BoxDecoration(
                color: _ReportColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.18),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    color: _ReportColors.bgSecondary,
                    child: const Row(
                      children: [
                        SizedBox(width: 130, child: _TblHeader('Tanggal')),
                        SizedBox(width: 10),
                        Expanded(flex: 3, child: _TblHeader('Nama Barang')),
                        SizedBox(width: 10),
                        Expanded(flex: 2, child: _TblHeader('Kategori')),
                        SizedBox(width: 10),
                        SizedBox(width: 96, child: _TblHeader('Jenis')),
                        SizedBox(width: 10),
                        SizedBox(width: 100, child: _TblHeader('Jumlah')),
                        SizedBox(width: 10),
                        Expanded(flex: 2, child: _TblHeader('Pengguna')),
                        SizedBox(width: 10),
                        Expanded(flex: 3, child: _TblHeader('Catatan')),
                      ],
                    ),
                  ),
                  for (int i = 0; i < transactions.length; i++) ...[
                    _TransactionTableRow(
                      tx: transactions[i],
                      categoryName:
                          itemLookup[transactions[i].itemId]?.categoryName ??
                          '-',
                      dateText: dateFormat.format(
                        transactions[i].tanggal.toLocal(),
                      ),
                      numberFormat: numberFormat,
                    ),
                    if (i < transactions.length - 1)
                      Divider(
                        height: 1,
                        color: _ReportColors.goldPrimary.withValues(
                          alpha: 0.1,
                        ),
                      ),
                  ],
                ],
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
                final badgeAccent = isIn
                    ? _ReportColors.emeraldSafe
                    : _ReportColors.roseCritical;
                final badgeText = isIn
                    ? _ReportColors.emeraldText
                    : _ReportColors.roseText;
                final cat = itemLookup[tx.itemId]?.categoryName;

                return Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _ReportColors.cardInner,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _ReportColors.goldPrimary.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: badgeAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: badgeAccent.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                '${tx.tipe.code} • ${tx.tipe.label}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: badgeText,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${isIn ? '+' : '-'}${numberFormat.format(tx.jumlah)} ${tx.itemUnit ?? ''}'
                                  .trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: badgeText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tx.itemName ?? 'Barang',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _ReportColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'SKU: ${tx.itemSku ?? '-'} • ${cat ?? 'Tanpa Kategori'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _ReportColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dateFormat.format(tx.tanggal.toLocal())}${tx.userName != null && tx.userName!.trim().isNotEmpty ? ' • ${tx.userName}' : ''}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: _ReportColors.textSecondary,
                        ),
                      ),
                      if (tx.catatan != null && tx.catatan!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Catatan: ${tx.catatan!.trim()}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _ReportColors.textPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          if (totalTransactionCount > 0) ...[
            const SizedBox(height: 14),
            _ReportPaginationBar(
              currentPage: currentPage,
              totalPages: totalPages,
              rowsPerPage: rowsPerPage,
              startIndex: startIndex,
              endIndex: endIndex,
              totalItems: totalTransactionCount,
              onPageChanged: onPageChanged,
              onRowsPerPageChanged: onRowsPerPageChanged,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return SaasFocusField(
      focusColor: _ReportColors.goldPrimary,
      borderRadius: 12,
      child: TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        style: const TextStyle(color: _ReportColors.textPrimary, fontSize: 13.5),
        cursorColor: _ReportColors.goldHighlight,
        decoration: InputDecoration(
          hintText: 'Cari nama barang atau SKU...',
          hintStyle: const TextStyle(
            color: _ReportColors.textSecondary,
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _ReportColors.goldPrimary,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: onClearSearch,
                  color: _ReportColors.goldHighlight,
                  icon: const Icon(Icons.clear_rounded),
                )
              : null,
          filled: true,
          fillColor: _ReportColors.cardInner,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: _ReportColors.goldPrimary.withValues(alpha: 0.24),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: _ReportColors.goldPrimary.withValues(alpha: 0.24),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: _ReportColors.goldHighlight,
              width: 1.5,
            ),
          ),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildTypeChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _LuxuryPeriodPill(
          label: 'Semua',
          isSelected: selectedType == null,
          onTap: () => onTypeChanged(null),
        ),
        _LuxuryPeriodPill(
          label: 'Masuk (IN)',
          isSelected: selectedType == StockTransactionType.inType,
          activeBorder: _ReportColors.emeraldSafe,
          activeBg: const Color(0xFF0E261A),
          activeText: _ReportColors.emeraldText,
          useGoldGradient: false,
          onTap: () => onTypeChanged(StockTransactionType.inType),
        ),
        _LuxuryPeriodPill(
          label: 'Keluar (OUT)',
          isSelected: selectedType == StockTransactionType.outType,
          activeBorder: _ReportColors.roseCritical,
          activeBg: const Color(0xFF2A1216),
          activeText: _ReportColors.roseText,
          useGoldGradient: false,
          onTap: () => onTypeChanged(StockTransactionType.outType),
        ),
      ],
    );
  }
}

class _TransactionTableRow extends StatefulWidget {
  const _TransactionTableRow({
    required this.tx,
    required this.categoryName,
    required this.dateText,
    required this.numberFormat,
  });

  final StockTransactionModel tx;
  final String categoryName;
  final String dateText;
  final NumberFormat numberFormat;

  @override
  State<_TransactionTableRow> createState() => _TransactionTableRowState();
}

class _TransactionTableRowState extends State<_TransactionTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final isIn = tx.isStockIn;
    final badgeAccent = isIn
        ? _ReportColors.emeraldSafe
        : _ReportColors.roseCritical;
    final badgeText = isIn
        ? _ReportColors.emeraldText
        : _ReportColors.roseText;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        color: _hovered
            ? _ReportColors.goldPrimary.withValues(alpha: 0.08)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            SizedBox(
              width: 130,
              child: Text(
                widget.dateText,
                style: const TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.itemName ?? 'Barang',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ReportColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'SKU: ${tx.itemSku ?? '-'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ReportColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Text(
                widget.categoryName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ReportColors.textPrimary,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 96,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: badgeAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    isIn ? 'Masuk (${tx.tipe.code})' : 'Keluar (${tx.tipe.code})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: badgeText,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 100,
              child: Text(
                '${isIn ? '+' : '-'}${widget.numberFormat.format(tx.jumlah)} ${tx.itemUnit ?? ''}'
                    .trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: badgeText,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Text(
                (tx.userName == null || tx.userName!.trim().isEmpty)
                    ? '-'
                    : tx.userName!.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Text(
                (tx.catatan == null || tx.catatan!.trim().isEmpty)
                    ? '-'
                    : tx.catatan!.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockInventoryReportSection extends StatelessWidget {
  const _StockInventoryReportSection({
    required this.items,
    required this.totalFilteredCount,
    required this.searchController,
    required this.searchQuery,
    required this.selectedFilter,
    required this.isWide,
    required this.isLoading,
    required this.numberFormat,
    required this.currentPage,
    required this.totalPages,
    required this.rowsPerPage,
    required this.startIndex,
    required this.endIndex,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onFilterChanged,
    required this.onPageChanged,
    required this.onRowsPerPageChanged,
  });

  final List<ItemModel> items;
  final int totalFilteredCount;
  final TextEditingController searchController;
  final String searchQuery;
  final _StockConditionFilter selectedFilter;
  final bool isWide;
  final bool isLoading;
  final NumberFormat numberFormat;
  final int currentPage;
  final int totalPages;
  final int rowsPerPage;
  final int startIndex;
  final int endIndex;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<_StockConditionFilter> onFilterChanged;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onRowsPerPageChanged;

  @override
  Widget build(BuildContext context) {
    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _ReportColors.goldPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: _ReportColors.goldHighlight,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laporan Kondisi Stok Barang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _ReportColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Ringkasan posisi stok terkini dibandingkan terhadap batas minimum setiap barang',
                      style: TextStyle(
                        fontSize: 12,
                        color: _ReportColors.textSecondary,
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
                  color: _ReportColors.cardInner,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _ReportColors.goldPrimary.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  '${numberFormat.format(totalFilteredCount)} barang',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _ReportColors.goldHighlight,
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
                _buildConditionChips(),
              ],
            )
          else ...[
            _buildSearchField(),
            const SizedBox(height: 10),
            _buildConditionChips(),
          ],
          const SizedBox(height: 16),
          if (isLoading && items.isEmpty)
            const SizedBox(
              height: 140,
              child: Center(
                child: CircularProgressIndicator(
                  color: _ReportColors.goldHighlight,
                ),
              ),
            )
          else if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _ReportColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 38,
                    color: _ReportColors.textSecondary,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tidak ada data stok barang yang sesuai',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _ReportColors.textPrimary,
                    ),
                  ),
                ],
              ),
            )
          else if (isWide)
            Container(
              decoration: BoxDecoration(
                color: _ReportColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.18),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    color: _ReportColors.bgSecondary,
                    child: const Row(
                      children: [
                        Expanded(flex: 3, child: _TblHeader('Nama Barang')),
                        SizedBox(width: 10),
                        Expanded(flex: 2, child: _TblHeader('Kategori')),
                        SizedBox(width: 10),
                        Expanded(flex: 2, child: _TblHeader('Lokasi Rak')),
                        SizedBox(width: 10),
                        SizedBox(width: 105, child: _TblHeader('Stok')),
                        SizedBox(width: 10),
                        SizedBox(width: 105, child: _TblHeader('Stok Min')),
                        SizedBox(width: 10),
                        SizedBox(width: 130, child: _TblHeader('Status')),
                      ],
                    ),
                  ),
                  for (int i = 0; i < items.length; i++) ...[
                    _StockTableRow(
                      item: items[i],
                      numberFormat: numberFormat,
                    ),
                    if (i < items.length - 1)
                      Divider(
                        height: 1,
                        color: _ReportColors.goldPrimary.withValues(
                          alpha: 0.1,
                        ),
                      ),
                  ],
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _ReportColors.cardInner,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _ReportColors.goldPrimary.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: const TextStyle(
                                color: _ReportColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StockStatusPill(
                            stock: item.stock,
                            isLowStock: item.isLowStock,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                        style: const TextStyle(
                          color: _ReportColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Stok: ${numberFormat.format(item.stock)} ${item.unit} • Min: ${numberFormat.format(item.minStock)} ${item.unit} • Rak: ${(item.rackLocation != null && item.rackLocation!.isNotEmpty) ? item.rackLocation : '-'}',
                        style: const TextStyle(
                          color: _ReportColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          if (totalFilteredCount > 0) ...[
            const SizedBox(height: 14),
            _ReportPaginationBar(
              currentPage: currentPage,
              totalPages: totalPages,
              rowsPerPage: rowsPerPage,
              startIndex: startIndex,
              endIndex: endIndex,
              totalItems: totalFilteredCount,
              onPageChanged: onPageChanged,
              onRowsPerPageChanged: onRowsPerPageChanged,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return SaasFocusField(
      focusColor: _ReportColors.goldPrimary,
      borderRadius: 12,
      child: TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        style: const TextStyle(color: _ReportColors.textPrimary, fontSize: 13.5),
        cursorColor: _ReportColors.goldHighlight,
        decoration: InputDecoration(
          hintText: 'Cari nama, SKU, atau kategori stok...',
          hintStyle: const TextStyle(
            color: _ReportColors.textSecondary,
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _ReportColors.goldPrimary,
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: onClearSearch,
                  color: _ReportColors.goldHighlight,
                  icon: const Icon(Icons.clear_rounded),
                )
              : null,
          filled: true,
          fillColor: _ReportColors.cardInner,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: _ReportColors.goldPrimary.withValues(alpha: 0.24),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: _ReportColors.goldPrimary.withValues(alpha: 0.24),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: _ReportColors.goldHighlight,
              width: 1.5,
            ),
          ),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildConditionChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: _StockConditionFilter.values.map((f) {
        final selected = selectedFilter == f;
        final (border, bg, text) = switch (f) {
          _StockConditionFilter.all => (
            _ReportColors.goldHighlight,
            _ReportColors.cardBg,
            _ReportColors.bgPrimary,
          ),
          _StockConditionFilter.safe => (
            _ReportColors.emeraldSafe,
            const Color(0xFF0E261A),
            _ReportColors.emeraldText,
          ),
          _StockConditionFilter.low => (
            _ReportColors.amberLow,
            const Color(0xFF2B1E08),
            _ReportColors.amberText,
          ),
          _StockConditionFilter.out => (
            _ReportColors.roseCritical,
            const Color(0xFF2A1216),
            _ReportColors.roseText,
          ),
        };
        return _LuxuryPeriodPill(
          label: f.label,
          isSelected: selected,
          useGoldGradient: f == _StockConditionFilter.all,
          activeBorder: border,
          activeBg: bg,
          activeText: text,
          onTap: () => onFilterChanged(f),
        );
      }).toList(),
    );
  }
}

class _StockTableRow extends StatefulWidget {
  const _StockTableRow({required this.item, required this.numberFormat});

  final ItemModel item;
  final NumberFormat numberFormat;

  @override
  State<_StockTableRow> createState() => _StockTableRowState();
}

class _StockTableRowState extends State<_StockTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final hasRack =
        item.rackLocation != null && item.rackLocation!.trim().isNotEmpty;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        color: _hovered
            ? _ReportColors.goldPrimary.withValues(alpha: 0.08)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ReportColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'SKU: ${item.sku}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ReportColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Text(
                item.categoryName ?? 'Tanpa Kategori',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ReportColors.textPrimary,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Text(
                hasRack ? item.rackLocation! : '-',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 105,
              child: Text(
                '${widget.numberFormat.format(item.stock)} ${item.unit}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: item.stock <= 0
                      ? _ReportColors.roseText
                      : (item.isLowStock
                            ? _ReportColors.amberText
                            : _ReportColors.textPrimary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 105,
              child: Text(
                '${widget.numberFormat.format(item.minStock)} ${item.unit}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ReportColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 130,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _StockStatusPill(
                  stock: item.stock,
                  isLowStock: item.isLowStock,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockStatusPill extends StatelessWidget {
  const _StockStatusPill({required this.stock, required this.isLowStock});

  final int stock;
  final bool isLowStock;

  @override
  Widget build(BuildContext context) {
    final isOut = stock <= 0;
    final bg = isOut
        ? const Color(0xFF2A1216)
        : (isLowStock ? const Color(0xFF2B1F08) : const Color(0xFF0E291C));
    final border = isOut
        ? _ReportColors.roseCritical.withValues(alpha: 0.55)
        : (isLowStock
              ? _ReportColors.amberLow.withValues(alpha: 0.55)
              : _ReportColors.emeraldSafe.withValues(alpha: 0.5));
    final textColor = isOut
        ? _ReportColors.roseText
        : (isLowStock ? _ReportColors.amberText : _ReportColors.emeraldText);
    final label = isOut
        ? 'Stok Habis'
        : (isLowStock ? 'Stok Menipis' : 'Stok Aman');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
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
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TblHeader extends StatelessWidget {
  const _TblHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: _ReportColors.goldHighlight,
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.65,
      ),
    );
  }
}

class _ReportPaginationBar extends StatelessWidget {
  const _ReportPaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.rowsPerPage,
    required this.startIndex,
    required this.endIndex,
    required this.totalItems,
    required this.onPageChanged,
    required this.onRowsPerPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final int rowsPerPage;
  final int startIndex;
  final int endIndex;
  final int totalItems;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onRowsPerPageChanged;

  @override
  Widget build(BuildContext context) {
    final safeRows = const [10, 20, 50].contains(rowsPerPage) ? rowsPerPage : 10;

    final info = Text(
      'Menampilkan $startIndex–$endIndex dari $totalItems data',
      style: const TextStyle(
        color: _ReportColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );

    final controls = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 7,
      runSpacing: 7,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Per halaman:',
              style: TextStyle(
                color: _ReportColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: _ReportColors.cardInner,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.22),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: safeRows,
                  dropdownColor: _ReportColors.cardBg,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: _ReportColors.goldHighlight,
                    size: 16,
                  ),
                  style: const TextStyle(
                    color: _ReportColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  items: const [10, 20, 50]
                      .map(
                        (n) => DropdownMenuItem<int>(
                          value: n,
                          child: Text('$n'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onRowsPerPageChanged(v);
                  },
                ),
              ),
            ),
          ],
        ),
        _PageBtn(
          icon: Icons.chevron_left_rounded,
          enabled: currentPage > 1,
          onTap: () => onPageChanged(currentPage - 1),
        ),
        for (int p = 1; p <= totalPages; p++)
          if (totalPages <= 5 ||
              p == 1 ||
              p == totalPages ||
              (p - currentPage).abs() <= 1)
            InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => onPageChanged(p),
              child: Container(
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                decoration: BoxDecoration(
                  gradient: p == currentPage
                      ? _ReportColors.goldGradient
                      : null,
                  color: p == currentPage ? null : _ReportColors.cardInner,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: p == currentPage
                        ? _ReportColors.goldHighlight
                        : _ReportColors.goldPrimary.withValues(alpha: 0.22),
                  ),
                ),
                child: Center(
                  widthFactor: 1.0,
                  child: Text(
                    '$p',
                    style: TextStyle(
                      color: p == currentPage
                          ? _ReportColors.bgPrimary
                          : _ReportColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        _PageBtn(
          icon: Icons.chevron_right_rounded,
          enabled: currentPage < totalPages,
          onTap: () => onPageChanged(currentPage + 1),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 600) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              info,
              const SizedBox(width: 12),
              Flexible(child: controls),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [info, const SizedBox(height: 8), controls],
        );
      },
    );
  }
}

class _PageBtn extends StatelessWidget {
  const _PageBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: _ReportColors.cardInner,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: _ReportColors.goldPrimary.withValues(
              alpha: enabled ? 0.30 : 0.12,
            ),
          ),
        ),
        child: Icon(
          icon,
          size: 17,
          color: enabled
              ? _ReportColors.goldHighlight
              : _ReportColors.textSecondary.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _LuxuryPeriodPill extends StatefulWidget {
  const _LuxuryPeriodPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.useGoldGradient = true,
    this.activeBorder = _ReportColors.goldHighlight,
    this.activeBg = _ReportColors.cardBg,
    this.activeText = _ReportColors.bgPrimary,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool useGoldGradient;
  final Color activeBorder;
  final Color activeBg;
  final Color activeText;

  @override
  State<_LuxuryPeriodPill> createState() => _LuxuryPeriodPillState();
}

class _LuxuryPeriodPillState extends State<_LuxuryPeriodPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final gradientActive = widget.isSelected && widget.useGoldGradient;
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7.5),
          decoration: BoxDecoration(
            gradient: gradientActive ? _ReportColors.goldGradient : null,
            color: gradientActive
                ? null
                : (widget.isSelected
                      ? widget.activeBg
                      : (_hovered
                            ? _ReportColors.cardBg
                            : _ReportColors.cardInner)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected
                  ? widget.activeBorder
                  : (_hovered
                        ? _ReportColors.goldPrimary.withValues(alpha: 0.45)
                        : _ReportColors.goldPrimary.withValues(alpha: 0.22)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 14,
                  color: widget.isSelected
                      ? widget.activeText
                      : _ReportColors.goldHighlight,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.isSelected
                      ? widget.activeText
                      : _ReportColors.textPrimary,
                  fontWeight:
                      widget.isSelected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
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
        color: _ReportColors.roseCritical.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _ReportColors.roseCritical.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: _ReportColors.roseText,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _ReportColors.roseText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: _ReportColors.goldHighlight,
            ),
            onPressed: onRetry,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _LuxuryGlassCard extends StatelessWidget {
  const _LuxuryGlassCard({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _ReportColors.cardBg.withValues(alpha: 0.96),
            _ReportColors.bgSecondary.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ReportColors.goldPrimary.withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _GoldGradientButton extends StatefulWidget {
  const _GoldGradientButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final bool isLoading;

  @override
  State<_GoldGradientButton> createState() => _GoldGradientButtonState();
}

class _GoldGradientButtonState extends State<_GoldGradientButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (enabled) setState(() => _hovered = true);
      },
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: (_hovered && enabled) ? 1.015 : 1.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          decoration: BoxDecoration(
            gradient: enabled
                ? _ReportColors.goldGradient
                : LinearGradient(
                    colors: [
                      _ReportColors.goldPrimary.withValues(alpha: 0.35),
                      _ReportColors.goldDeep.withValues(alpha: 0.35),
                    ],
                  ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: _ReportColors.goldPrimary.withValues(
                        alpha: _hovered ? 0.38 : 0.22,
                      ),
                      blurRadius: _hovered ? 18 : 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: widget.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12.5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isLoading)
                      const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _ReportColors.bgPrimary,
                        ),
                      )
                    else
                      Icon(
                        widget.icon,
                        size: 18,
                        color: _ReportColors.bgPrimary,
                      ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ReportColors.bgPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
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

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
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
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _hovered
                    ? _ReportColors.goldPrimary.withValues(alpha: 0.14)
                    : _ReportColors.cardBg.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: _hovered
                      ? _ReportColors.goldHighlight.withValues(alpha: 0.55)
                      : _ReportColors.goldPrimary.withValues(alpha: 0.24),
                ),
              ),
              child: widget.isLoading
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _ReportColors.goldHighlight,
                      ),
                    )
                  : Icon(
                      widget.icon,
                      size: 19,
                      color: _ReportColors.goldHighlight,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomRangePreset {
  const _CustomRangePreset({
    required this.label,
    required this.rangeBuilder,
  });

  final String label;
  final DateTimeRange Function(DateTime today) rangeBuilder;
}

/// Modal pemilih rentang tanggal khusus bertema Luxury Dark Gold dengan
/// kartu pratinjau Mulai/Akhir, preset periode cepat, dan kalender interaktif
/// dua bulan (desktop) atau satu bulan (mobile).
class _LuxuryCustomDateRangeDialog extends StatefulWidget {
  const _LuxuryCustomDateRangeDialog({
    required this.firstDate,
    required this.lastDate,
    required this.initialStart,
    required this.initialEnd,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime initialStart;
  final DateTime initialEnd;

  @override
  State<_LuxuryCustomDateRangeDialog> createState() =>
      _LuxuryCustomDateRangeDialogState();
}

class _LuxuryCustomDateRangeDialogState
    extends State<_LuxuryCustomDateRangeDialog> {
  late DateTime _draftStart;
  DateTime? _draftEnd;
  bool _awaitingEnd = false;
  late DateTime _visibleMonth;

  static final List<_CustomRangePreset> _presets = [
    _CustomRangePreset(
      label: 'Hari Ini',
      rangeBuilder: (today) => DateTimeRange(start: today, end: today),
    ),
    _CustomRangePreset(
      label: '7 Hari Terakhir',
      rangeBuilder: (today) => DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
    ),
    _CustomRangePreset(
      label: '14 Hari Terakhir',
      rangeBuilder: (today) => DateTimeRange(
        start: today.subtract(const Duration(days: 13)),
        end: today,
      ),
    ),
    _CustomRangePreset(
      label: '30 Hari Terakhir',
      rangeBuilder: (today) => DateTimeRange(
        start: today.subtract(const Duration(days: 29)),
        end: today,
      ),
    ),
    _CustomRangePreset(
      label: 'Bulan Ini',
      rangeBuilder: (today) => DateTimeRange(
        start: DateTime(today.year, today.month, 1),
        end: today,
      ),
    ),
    _CustomRangePreset(
      label: 'Bulan Lalu',
      rangeBuilder: (today) {
        final prevEnd = DateTime(today.year, today.month, 0);
        final prevStart = DateTime(prevEnd.year, prevEnd.month, 1);
        return DateTimeRange(start: prevStart, end: prevEnd);
      },
    ),
    _CustomRangePreset(
      label: '90 Hari Terakhir',
      rangeBuilder: (today) => DateTimeRange(
        start: today.subtract(const Duration(days: 89)),
        end: today,
      ),
    ),
  ];

  bool _didInitVisibleMonth = false;

  @override
  void initState() {
    super.initState();
    _draftStart = _dateOnly(widget.initialStart);
    _draftEnd = _dateOnly(widget.initialEnd);
    _visibleMonth = DateTime(_draftStart.year, _draftStart.month);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitVisibleMonth) return;
    _didInitVisibleMonth = true;
    final isDualMonth = MediaQuery.of(context).size.width >= 760;
    final effectiveEnd = _effectiveEnd;
    if (isDualMonth &&
        _draftStart.year == effectiveEnd.year &&
        _draftStart.month == effectiveEnd.month &&
        _visibleMonth.isAfter(_firstMonth)) {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get _effectiveEnd => _draftEnd ?? _draftStart;

  int get _selectedDayCount => _effectiveEnd.difference(_draftStart).inDays + 1;

  DateTime get _firstMonth =>
      DateTime(widget.firstDate.year, widget.firstDate.month);

  DateTime get _lastMonth =>
      DateTime(widget.lastDate.year, widget.lastDate.month);

  bool _canGoPreviousMonth() {
    return _visibleMonth.isAfter(_firstMonth);
  }

  bool _canGoNextMonth(bool isDualMonth) {
    final maxMonth = isDualMonth
        ? DateTime(_lastMonth.year, _lastMonth.month - 1)
        : _lastMonth;
    return _visibleMonth.isBefore(maxMonth);
  }

  void _shiftMonth(int delta, bool isDualMonth) {
    var next = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    if (next.isBefore(_firstMonth)) {
      next = _firstMonth;
    }
    final maxMonth = isDualMonth
        ? DateTime(_lastMonth.year, _lastMonth.month - 1)
        : _lastMonth;
    if (next.isAfter(maxMonth)) {
      next = maxMonth;
    }
    setState(() => _visibleMonth = next);
  }

  void _jumpToMonth(DateTime date, bool isDualMonth) {
    var target = DateTime(date.year, date.month);
    if (target.isBefore(_firstMonth)) target = _firstMonth;
    final maxMonth = isDualMonth
        ? DateTime(_lastMonth.year, _lastMonth.month - 1)
        : _lastMonth;
    if (target.isAfter(maxMonth)) target = maxMonth;
    setState(() => _visibleMonth = target);
  }

  void _onTapDay(DateTime date) {
    final day = _dateOnly(date);
    setState(() {
      if (!_awaitingEnd) {
        _draftStart = day;
        _draftEnd = null;
        _awaitingEnd = true;
      } else {
        if (day.isBefore(_draftStart)) {
          _draftEnd = _draftStart;
          _draftStart = day;
        } else {
          _draftEnd = day;
        }
        _awaitingEnd = false;
      }
    });
  }

  void _applyPreset(_CustomRangePreset preset, bool isDualMonth) {
    final now = DateTime.now();
    final today = _dateOnly(now);
    final range = preset.rangeBuilder(today);
    final clampedStart = range.start.isBefore(widget.firstDate)
        ? _dateOnly(widget.firstDate)
        : _dateOnly(range.start);
    final clampedEnd = range.end.isAfter(widget.lastDate)
        ? _dateOnly(widget.lastDate)
        : _dateOnly(range.end);

    setState(() {
      _draftStart = clampedStart;
      _draftEnd = clampedEnd;
      _awaitingEnd = false;
      var target = DateTime(clampedStart.year, clampedStart.month);
      if (isDualMonth &&
          clampedStart.year == clampedEnd.year &&
          clampedStart.month == clampedEnd.month &&
          target.isAfter(_firstMonth)) {
        target = DateTime(target.year, target.month - 1);
      }
      final maxMonth = isDualMonth
          ? DateTime(_lastMonth.year, _lastMonth.month - 1)
          : _lastMonth;
      if (target.isBefore(_firstMonth)) target = _firstMonth;
      if (target.isAfter(maxMonth)) target = maxMonth;
      _visibleMonth = target;
    });
  }

  bool _matchesPreset(_CustomRangePreset preset) {
    if (_awaitingEnd || _draftEnd == null) return false;
    final now = DateTime.now();
    final today = _dateOnly(now);
    final range = preset.rangeBuilder(today);
    return _draftStart == _dateOnly(range.start) &&
        _effectiveEnd == _dateOnly(range.end);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final shortDateFormat = DateFormat('dd MMM yyyy', 'id_ID');
    final weekdayFormat = DateFormat('EEEE', 'id_ID');
    final monthYearFormat = DateFormat('MMMM yyyy', 'id_ID');

    final rightMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
    final now = DateTime.now();
    final today = _dateOnly(now);

    return LayoutBuilder(
      builder: (context, viewport) {
        final viewportWidth = viewport.maxWidth.isFinite
            ? viewport.maxWidth
            : media.size.width;
        final isWide = viewportWidth >= 760;
        final isCompactMobile = viewportWidth < 520;
        final isDualMonth = isWide;

        return Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 24 : 12,
              vertical: isWide ? 20 : 14,
            ),
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isWide ? 860 : 470,
                  maxHeight: media.size.height * 0.92,
                ),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF181818), Color(0xFF0E0E0E)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.36),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.72),
                    blurRadius: 34,
                    offset: const Offset(0, 18),
                  ),
                  BoxShadow(
                    color: _ReportColors.goldPrimary.withValues(alpha: 0.09),
                    blurRadius: 28,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        isWide ? 22 : 16,
                        16,
                        12,
                        14,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF131313), Color(0xFF0D0D0D)],
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: _ReportColors.goldGradient,
                              borderRadius: BorderRadius.circular(13),
                              boxShadow: [
                                BoxShadow(
                                  color: _ReportColors.goldPrimary.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.date_range_rounded,
                              color: _ReportColors.bgPrimary,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rentang Tanggal Khusus',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: _ReportColors.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Tentukan tanggal awal dan akhir untuk analisis laporan stok & transaksi.',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _ReportColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _LuxuryAppBarIconButton(
                            tooltip: 'Tutup',
                            icon: Icons.close_rounded,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            _ReportColors.goldPrimary.withValues(alpha: 0.45),
                            _ReportColors.goldHighlight.withValues(alpha: 0.6),
                            _ReportColors.goldPrimary.withValues(alpha: 0.45),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),

                    // Scrollable Body
                    Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(isWide ? 20 : 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Kartu Preview Start & End
                            if (isCompactMobile) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: _CustomRangeDateEndpointCard(
                                      title: 'Tanggal Mulai',
                                      dateText: shortDateFormat.format(
                                        _draftStart,
                                      ),
                                      subtitle: weekdayFormat.format(
                                        _draftStart,
                                      ),
                                      icon: Icons.login_rounded,
                                      isActive: !_awaitingEnd,
                                      onTap: () => _jumpToMonth(
                                        _draftStart,
                                        isDualMonth,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _CustomRangeDateEndpointCard(
                                      title: 'Tanggal Akhir',
                                      dateText: _draftEnd == null
                                          ? 'Pilih tanggal'
                                          : shortDateFormat.format(_draftEnd!),
                                      subtitle: _draftEnd == null
                                          ? 'Klik di kalender'
                                          : weekdayFormat.format(_draftEnd!),
                                      icon: Icons.logout_rounded,
                                      isActive: _awaitingEnd,
                                      isPlaceholder: _draftEnd == null,
                                      onTap: () => _jumpToMonth(
                                        _effectiveEnd,
                                        isDualMonth,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _ReportColors.goldPrimary.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _ReportColors.goldPrimary
                                          .withValues(alpha: 0.36),
                                    ),
                                  ),
                                  child: Text(
                                    '$_selectedDayCount Hari Dipilih',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: _ReportColors.goldHighlight,
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              Row(
                                children: [
                                  Expanded(
                                    child: _CustomRangeDateEndpointCard(
                                      title: 'Tanggal Mulai',
                                      dateText: shortDateFormat.format(
                                        _draftStart,
                                      ),
                                      subtitle: weekdayFormat.format(
                                        _draftStart,
                                      ),
                                      icon: Icons.event_available_rounded,
                                      isActive: !_awaitingEnd,
                                      onTap: () => _jumpToMonth(
                                        _draftStart,
                                        isDualMonth,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: _ReportColors.cardInner,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: _ReportColors.goldPrimary
                                                  .withValues(alpha: 0.36),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 15,
                                            color: _ReportColors.goldHighlight,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _ReportColors.goldPrimary
                                                .withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: _ReportColors.goldPrimary
                                                  .withValues(alpha: 0.32),
                                            ),
                                          ),
                                          child: Text(
                                            '$_selectedDayCount Hari',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  _ReportColors.goldHighlight,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: _CustomRangeDateEndpointCard(
                                      title: 'Tanggal Akhir',
                                      dateText: _draftEnd == null
                                          ? 'Pilih tanggal akhir'
                                          : shortDateFormat.format(_draftEnd!),
                                      subtitle: _draftEnd == null
                                          ? 'Klik tanggal pada kalender'
                                          : weekdayFormat.format(_draftEnd!),
                                      icon: Icons.event_rounded,
                                      isActive: _awaitingEnd,
                                      isPlaceholder: _draftEnd == null,
                                      onTap: () => _jumpToMonth(
                                        _effectiveEnd,
                                        isDualMonth,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                            const SizedBox(height: 14),

                            // Preset Cepat
                            Row(
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  size: 15,
                                  color: _ReportColors.goldHighlight,
                                ),
                                const SizedBox(width: 5),
                                const Text(
                                  'Pilihan Cepat',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _ReportColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _awaitingEnd
                                        ? 'Klik tanggal akhir pada kalender'
                                        : 'Klik tanggal untuk memilih rentang baru',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _awaitingEnd
                                          ? _ReportColors.goldHighlight
                                          : _ReportColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _presets.map((preset) {
                                return _CustomRangePresetChip(
                                  label: preset.label,
                                  isSelected: _matchesPreset(preset),
                                  onTap: () =>
                                      _applyPreset(preset, isDualMonth),
                                );
                              }).toList(),
                            ),

                            const SizedBox(height: 14),

                            // Kalender Container
                            Container(
                              padding: EdgeInsets.all(isWide ? 16 : 12),
                              decoration: BoxDecoration(
                                color: _ReportColors.cardInner,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: _ReportColors.goldPrimary.withValues(
                                    alpha: 0.22,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  // Navigasi Bulan
                                  Row(
                                    children: [
                                      _CalendarNavIconButton(
                                        icon: Icons.chevron_left_rounded,
                                        tooltip: 'Bulan sebelumnya',
                                        onPressed: _canGoPreviousMonth()
                                            ? () =>
                                                _shiftMonth(-1, isDualMonth)
                                            : null,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Center(
                                          child: Text(
                                            isDualMonth
                                                ? '${monthYearFormat.format(_visibleMonth)}  —  ${monthYearFormat.format(rightMonth)}'
                                                : monthYearFormat.format(
                                                    _visibleMonth,
                                                  ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  _ReportColors.goldHighlight,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (!isCompactMobile) ...[
                                        OutlinedButton(
                                          onPressed: () =>
                                              _jumpToMonth(today, isDualMonth),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                _ReportColors.goldHighlight,
                                            backgroundColor:
                                                _ReportColors.cardBg,
                                            side: BorderSide(
                                              color: _ReportColors.goldPrimary
                                                  .withValues(alpha: 0.28),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                          ),
                                          child: const Text(
                                            'Bulan Ini',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      _CalendarNavIconButton(
                                        icon: Icons.chevron_right_rounded,
                                        tooltip: 'Bulan berikutnya',
                                        onPressed: _canGoNextMonth(isDualMonth)
                                            ? () => _shiftMonth(1, isDualMonth)
                                            : null,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Grid Bulan (2 bulan berdampingan di desktop, 1 bulan di mobile)
                                  if (isDualMonth)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _LuxuryMonthCalendarGrid(
                                            month: _visibleMonth,
                                            firstDate: widget.firstDate,
                                            lastDate: widget.lastDate,
                                            today: today,
                                            rangeStart: _draftStart,
                                            rangeEnd: _draftEnd,
                                            onSelectDate: _onTapDay,
                                            showMonthTitle: true,
                                          ),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 270,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                          ),
                                          color: _ReportColors.goldPrimary
                                              .withValues(alpha: 0.14),
                                        ),
                                        Expanded(
                                          child: _LuxuryMonthCalendarGrid(
                                            month: rightMonth,
                                            firstDate: widget.firstDate,
                                            lastDate: widget.lastDate,
                                            today: today,
                                            rangeStart: _draftStart,
                                            rangeEnd: _draftEnd,
                                            onSelectDate: _onTapDay,
                                            showMonthTitle: true,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    _LuxuryMonthCalendarGrid(
                                      month: _visibleMonth,
                                      firstDate: widget.firstDate,
                                      lastDate: widget.lastDate,
                                      today: today,
                                      rangeStart: _draftStart,
                                      rangeEnd: _draftEnd,
                                      onSelectDate: _onTapDay,
                                      showMonthTitle: false,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Footer Aksi
                    Container(
                      height: 1,
                      color: _ReportColors.goldPrimary.withValues(alpha: 0.16),
                    ),
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        isWide ? 22 : 14,
                        12,
                        isWide ? 22 : 14,
                        14,
                      ),
                      color: const Color(0xFF101010),
                      child: isCompactMobile
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.info_outline_rounded,
                                      size: 14,
                                      color: _ReportColors.goldHighlight,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${shortDateFormat.format(_draftStart)} – ${shortDateFormat.format(_effectiveEnd)} ($_selectedDayCount hari)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _ReportColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              _ReportColors.textPrimary,
                                          backgroundColor:
                                              _ReportColors.cardBg,
                                          side: BorderSide(
                                            color: _ReportColors.goldPrimary
                                                .withValues(alpha: 0.28),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12.5,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(13),
                                          ),
                                        ),
                                        child: const Text(
                                          'Batal',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 2,
                                      child: _GoldGradientButton(
                                        icon: Icons.check_rounded,
                                        label: 'Terapkan Rentang',
                                        onPressed: () => Navigator.of(context)
                                            .pop(
                                          DateTimeRange(
                                            start: _draftStart,
                                            end: _effectiveEnd,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month_rounded,
                                  size: 16,
                                  color: _ReportColors.goldHighlight,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${shortDateFormat.format(_draftStart)}  –  ${shortDateFormat.format(_effectiveEnd)}  ($_selectedDayCount hari)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: _ReportColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _ReportColors.textPrimary,
                                    backgroundColor: _ReportColors.cardBg,
                                    side: BorderSide(
                                      color: _ReportColors.goldPrimary
                                          .withValues(alpha: 0.28),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                  ),
                                  child: const Text(
                                    'Batal',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _GoldGradientButton(
                                  icon: Icons.check_rounded,
                                  label: 'Terapkan Rentang',
                                  onPressed: () => Navigator.of(context).pop(
                                    DateTimeRange(
                                      start: _draftStart,
                                      end: _effectiveEnd,
                                    ),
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
      ),
    );
      },
    );
  }
}

class _CustomRangeDateEndpointCard extends StatelessWidget {
  const _CustomRangeDateEndpointCard({
    required this.title,
    required this.dateText,
    required this.subtitle,
    required this.icon,
    required this.isActive,
    required this.onTap,
    this.isPlaceholder = false,
  });

  final String title;
  final String dateText;
  final String subtitle;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: isActive
                ? _ReportColors.goldPrimary.withValues(alpha: 0.11)
                : _ReportColors.cardInner,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isActive
                  ? _ReportColors.goldHighlight.withValues(alpha: 0.65)
                  : _ReportColors.goldPrimary.withValues(alpha: 0.2),
              width: isActive ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _ReportColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: _ReportColors.goldHighlight,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _ReportColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: isPlaceholder
                            ? _ReportColors.goldHighlight
                            : _ReportColors.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _ReportColors.textSecondary,
                      ),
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

class _CustomRangePresetChip extends StatefulWidget {
  const _CustomRangePresetChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_CustomRangePresetChip> createState() => _CustomRangePresetChipState();
}

class _CustomRangePresetChipState extends State<_CustomRangePresetChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              gradient: widget.isSelected ? _ReportColors.goldGradient : null,
              color: widget.isSelected
                  ? null
                  : (_hovered
                        ? _ReportColors.goldPrimary.withValues(alpha: 0.12)
                        : _ReportColors.cardBg),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.isSelected
                    ? _ReportColors.goldHighlight
                    : (_hovered
                          ? _ReportColors.goldPrimary.withValues(alpha: 0.45)
                          : _ReportColors.goldPrimary.withValues(alpha: 0.2)),
              ),
              boxShadow: widget.isSelected
                  ? [
                      BoxShadow(
                        color: _ReportColors.goldPrimary.withValues(
                          alpha: 0.25,
                        ),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Text(
              widget.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: widget.isSelected
                    ? FontWeight.w800
                    : FontWeight.w600,
                color: widget.isSelected
                    ? _ReportColors.bgPrimary
                    : _ReportColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalendarNavIconButton extends StatelessWidget {
  const _CalendarNavIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _ReportColors.cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: enabled
                    ? _ReportColors.goldPrimary.withValues(alpha: 0.34)
                    : _ReportColors.textSecondary.withValues(alpha: 0.16),
              ),
            ),
            child: Icon(
              icon,
              size: 19,
              color: enabled
                  ? _ReportColors.goldHighlight
                  : _ReportColors.textSecondary.withValues(alpha: 0.35),
            ),
          ),
        ),
      ),
    );
  }
}

class _LuxuryMonthCalendarGrid extends StatelessWidget {
  const _LuxuryMonthCalendarGrid({
    required this.month,
    required this.firstDate,
    required this.lastDate,
    required this.today,
    required this.rangeStart,
    required this.rangeEnd,
    required this.onSelectDate,
    required this.showMonthTitle,
  });

  final DateTime month;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime today;
  final DateTime rangeStart;
  final DateTime? rangeEnd;
  final ValueChanged<DateTime> onSelectDate;
  final bool showMonthTitle;

  static const List<String> _weekdayLabels = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  @override
  Widget build(BuildContext context) {
    final monthFormat = DateFormat('MMMM yyyy', 'id_ID');
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstDayOfMonth.weekday - 1; // Senin = 0 .. Min = 6
    final totalSlots = leadingBlanks + daysInMonth;
    final rowCount = (totalSlots / 7).ceil();

    final effectiveEnd = rangeEnd ?? rangeStart;
    final minDate = DateTime(firstDate.year, firstDate.month, firstDate.day);
    final maxDate = DateTime(lastDate.year, lastDate.month, lastDate.day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showMonthTitle) ...[
          Center(
            child: Text(
              monthFormat.format(month),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _ReportColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: _weekdayLabels.asMap().entries.map((entry) {
            final isWeekend = entry.key >= 5;
            return Expanded(
              child: Center(
                child: Text(
                  entry.value,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isWeekend
                        ? _ReportColors.goldPrimary.withValues(alpha: 0.78)
                        : _ReportColors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        ...List.generate(rowCount, (weekIndex) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: List.generate(7, (weekdayIndex) {
                final slot = weekIndex * 7 + weekdayIndex;
                final dayNumber = slot - leadingBlanks + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const Expanded(child: SizedBox(height: 36));
                }

                final date = DateTime(month.year, month.month, dayNumber);
                final isDisabled =
                    date.isBefore(minDate) || date.isAfter(maxDate);
                final isStart = date == rangeStart;
                final isEnd = date == effectiveEnd;
                final isSingleDay = rangeStart == effectiveEnd;
                final isInRange = !isSingleDay &&
                    !date.isBefore(rangeStart) &&
                    !date.isAfter(effectiveEnd);
                final isToday = date == today;

                return Expanded(
                  child: SizedBox(
                    height: 36,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (isInRange)
                          Positioned.fill(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 3,
                                    ),
                                    color: isStart
                                        ? Colors.transparent
                                        : _ReportColors.goldPrimary.withValues(
                                            alpha: 0.16,
                                          ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 3,
                                    ),
                                    color: isEnd
                                        ? Colors.transparent
                                        : _ReportColors.goldPrimary.withValues(
                                            alpha: 0.16,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: isDisabled
                                ? null
                                : () => onSelectDate(date),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: (isStart || isEnd)
                                    ? _ReportColors.goldGradient
                                    : null,
                                borderRadius: BorderRadius.circular(10),
                                border: !(isStart || isEnd) && isToday
                                    ? Border.all(
                                        color: _ReportColors.goldHighlight
                                            .withValues(alpha: 0.72),
                                        width: 1.2,
                                      )
                                    : null,
                                boxShadow: (isStart || isEnd)
                                    ? [
                                        BoxShadow(
                                          color: _ReportColors.goldPrimary
                                              .withValues(alpha: 0.35),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                '$dayNumber',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: (isStart || isEnd || isToday)
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isDisabled
                                      ? _ReportColors.textSecondary.withValues(
                                          alpha: 0.25,
                                        )
                                      : (isStart || isEnd)
                                      ? _ReportColors.bgPrimary
                                      : isInRange
                                      ? _ReportColors.goldHighlight
                                      : (weekdayIndex >= 5)
                                      ? _ReportColors.goldHighlight.withValues(
                                          alpha: 0.85,
                                        )
                                      : _ReportColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ],
    );
  }
}

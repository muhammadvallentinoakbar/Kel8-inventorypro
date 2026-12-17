import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../widgets/saas_motion.dart';
import '../controllers/stock_transaction_controller.dart';

/// Palet warna Luxury Dark Gold untuk halaman Riwayat Transaksi InventoryPro.
class _TxHistoryColors {
  _TxHistoryColors._();

  static const Color bgPrimary = Color(0xFF090909);
  static const Color bgSecondary = Color(0xFF151515);
  static const Color cardBg = Color(0xFF1C1C1C);
  static const Color cardInner = Color(0xFF111111);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD978);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);

  static const Color emeraldIn = Color(0xFF22C55E);
  static const Color emeraldText = Color(0xFF4ADE80);
  static const Color roseOut = Color(0xFFF43F5E);
  static const Color roseText = Color(0xFFFCA5A5);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD978), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

/// Halaman **Riwayat Transaksi Stok** (IN/OUT) bertema Luxury Dark Gold dengan
/// pencarian, filter tipe transaksi, dan filter tanggal.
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

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _TxHistoryColors.bgPrimary,
      canvasColor: _TxHistoryColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _TxHistoryColors.goldPrimary,
        onPrimary: _TxHistoryColors.bgPrimary,
        secondary: _TxHistoryColors.goldHighlight,
        surface: _TxHistoryColors.cardBg,
        onSurface: _TxHistoryColors.textPrimary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _TxHistoryColors.goldHighlight,
        selectionColor: _TxHistoryColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: _TxHistoryColors.goldHighlight,
      ),
    );
  }

  Future<void> _pickFilterDate() async {
    final now = DateTime.now();
    final initial = _controller.selectedDateFilter.value ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      builder: (dialogContext, child) {
        return Theme(
          data: _buildLuxuryDarkTheme(dialogContext).copyWith(
            datePickerTheme: DatePickerThemeData(
              backgroundColor: _TxHistoryColors.bgSecondary,
              surfaceTintColor: Colors.transparent,
              headerBackgroundColor: _TxHistoryColors.cardInner,
              headerForegroundColor: _TxHistoryColors.goldHighlight,
              dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return _TxHistoryColors.bgPrimary;
                }
                return _TxHistoryColors.textPrimary;
              }),
              dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return _TxHistoryColors.goldPrimary;
                }
                return null;
              }),
              todayForegroundColor: const WidgetStatePropertyAll(
                _TxHistoryColors.goldHighlight,
              ),
              todayBorder: const BorderSide(
                color: _TxHistoryColors.goldPrimary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.35),
                ),
              ),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      _controller.selectedDateFilter.value = picked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Scaffold(
        backgroundColor: _TxHistoryColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: _TxHistoryColors.bgPrimary,
          foregroundColor: _TxHistoryColors.textPrimary,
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
                    _TxHistoryColors.goldPrimary.withValues(alpha: 0.42),
                    _TxHistoryColors.goldHighlight.withValues(alpha: 0.55),
                    _TxHistoryColors.goldPrimary.withValues(alpha: 0.42),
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
                      _TxHistoryColors.goldHighlight,
                      _TxHistoryColors.goldPrimary,
                      _TxHistoryColors.goldDeep,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _TxHistoryColors.goldHighlight.withValues(
                      alpha: 0.55,
                    ),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _TxHistoryColors.goldPrimary.withValues(
                        alpha: 0.28,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 19,
                  color: _TxHistoryColors.bgPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Transaksi',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: _TxHistoryColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _TxHistoryColors.goldHighlight,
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
                  onPressed: isBusy ? null : _controller.fetchTransactions,
                ),
              );
            }),
          ],
        ),
        floatingActionButton: _GoldGradientFab(
          onPressed: () => Get.toNamed(Routes.stockTransaction),
          icon: Icons.swap_vert_rounded,
          label: 'Catat Transaksi',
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
                        _TxHistoryColors.goldPrimary.withValues(alpha: 0.08),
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
                final isWide = w >= 860;
                final columns = w >= 1040 ? 2 : 1;
                final hPad = w >= 1280 ? 32.0 : (w >= 720 ? 24.0 : 16.0);

                return RefreshIndicator(
                  color: _TxHistoryColors.goldHighlight,
                  backgroundColor: _TxHistoryColors.cardBg,
                  onRefresh: _controller.fetchTransactions,
                  child: Obx(() {
                    final isLoadingInitial =
                        _controller.isLoading.value &&
                        _controller.transactions.isEmpty;
                    final list = _controller.filteredTransactions;
                    final hasFilter =
                        _controller.searchQuery.value.trim().isNotEmpty ||
                        _controller.selectedTypeFilter.value != null ||
                        _controller.selectedDateFilter.value != null;
                    final rowCount = (list.length / columns).ceil();

                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 18, hPad, 12),
                          sliver: SliverToBoxAdapter(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1600,
                                ),
                                child: SaasEntrance(
                                  child: _HistoryFilterPanel(
                                    searchController: _searchController,
                                    controller: _controller,
                                    isWide: isWide,
                                    onPickDate: _pickFilterDate,
                                  ),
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
                                color: _TxHistoryColors.goldHighlight,
                              ),
                            ),
                          )
                        else if (list.isEmpty)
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
                                    delay: const Duration(milliseconds: 80),
                                    child: _EmptyTransactionState(
                                      hasFilter: hasFilter,
                                      onResetFilter: () {
                                        _searchController.clear();
                                        _controller.resetFilters();
                                      },
                                      onRecordTransaction: () => Get.toNamed(
                                        Routes.stockTransaction,
                                      ),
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
                                  rowWidget = _TransactionCard(
                                    tx: list[rowIndex],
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
                                            child: (start + col) < list.length
                                                ? _TransactionCard(
                                                    tx: list[start + col],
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
                                      maxWidth: 1600,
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
                ? _TxHistoryColors.goldPrimary.withValues(alpha: 0.16)
                : _TxHistoryColors.bgSecondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _TxHistoryColors.goldPrimary.withValues(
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
                    color: _TxHistoryColors.goldHighlight,
                  ),
                )
              : Icon(
                  widget.icon,
                  size: 18,
                  color: _TxHistoryColors.goldHighlight,
                ),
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
            gradient: _TxHistoryColors.goldGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _TxHistoryColors.goldHighlight.withValues(alpha: 0.65),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: _TxHistoryColors.goldPrimary.withValues(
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
              splashColor: _TxHistoryColors.bgPrimary.withValues(alpha: 0.14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.icon,
                      color: _TxHistoryColors.bgPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: _TxHistoryColors.bgPrimary,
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

class _HistoryFilterPanel extends StatelessWidget {
  const _HistoryFilterPanel({
    required this.searchController,
    required this.controller,
    required this.isWide,
    required this.onPickDate,
  });

  final TextEditingController searchController;
  final StockTransactionController controller;
  final bool isWide;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final searchField = Obx(
      () => SaasFocusField(
        focusColor: _TxHistoryColors.goldPrimary,
        borderRadius: 14,
        child: TextField(
          controller: searchController,
          onChanged: (value) => controller.searchQuery.value = value,
          style: const TextStyle(
            color: _TxHistoryColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: _TxHistoryColors.goldHighlight,
          decoration: InputDecoration(
            hintText: 'Cari nama barang atau SKU...',
            hintStyle: const TextStyle(color: Color(0xFF6B665D), fontSize: 13.5),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _TxHistoryColors.goldPrimary,
            ),
            suffixIcon: controller.searchQuery.value.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      controller.searchQuery.value = '';
                    },
                    color: _TxHistoryColors.goldHighlight,
                    icon: const Icon(Icons.clear_rounded),
                  )
                : null,
            filled: true,
            fillColor: _TxHistoryColors.cardInner.withValues(alpha: 0.90),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _TxHistoryColors.goldHighlight,
                width: 1.7,
              ),
            ),
            isDense: true,
          ),
        ),
      ),
    );

    final summaryBadges = Obx(() {
      final filtered = controller.filteredTransactions;
      final inCount = filtered.where((t) => t.isStockIn).length;
      final outCount = filtered.length - inCount;

      return Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _MiniCountPill(
            icon: Icons.receipt_long_rounded,
            label: 'Total: ${filtered.length}',
            color: _TxHistoryColors.goldHighlight,
            bgColor: const Color(0xFF251E0D),
          ),
          _MiniCountPill(
            icon: Icons.arrow_downward_rounded,
            label: 'Masuk: $inCount',
            color: _TxHistoryColors.emeraldText,
            bgColor: const Color(0xFF0E261A),
          ),
          _MiniCountPill(
            icon: Icons.arrow_upward_rounded,
            label: 'Keluar: $outCount',
            color: _TxHistoryColors.roseText,
            bgColor: const Color(0xFF281316),
          ),
        ],
      );
    });

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _TxHistoryColors.cardBg.withValues(alpha: 0.96),
            _TxHistoryColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.26),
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
                    child: summaryBadges,
                  ),
                ),
              ],
            )
          else ...[
            summaryBadges,
            const SizedBox(height: 12),
            searchField,
          ],
          const SizedBox(height: 12),
          Obx(() {
            final selectedType = controller.selectedTypeFilter.value;
            final selectedDate = controller.selectedDateFilter.value;

            return SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _LuxuryFilterPill(
                      label: 'Semua',
                      isSelected: selectedType == null,
                      onTap: () => controller.selectedTypeFilter.value = null,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _LuxuryFilterPill(
                      label: 'Stok Masuk (IN)',
                      icon: Icons.arrow_downward_rounded,
                      isSelected: selectedType == StockTransactionType.inType,
                      useGoldGradientWhenSelected: false,
                      activeBorderColor: _TxHistoryColors.emeraldIn,
                      activeTextColor: _TxHistoryColors.emeraldText,
                      activeBackgroundColor: const Color(0xFF0E261A),
                      onTap: () {
                        controller.selectedTypeFilter.value =
                            selectedType == StockTransactionType.inType
                            ? null
                            : StockTransactionType.inType;
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _LuxuryFilterPill(
                      label: 'Stok Keluar (OUT)',
                      icon: Icons.arrow_upward_rounded,
                      isSelected: selectedType == StockTransactionType.outType,
                      useGoldGradientWhenSelected: false,
                      activeBorderColor: _TxHistoryColors.roseOut,
                      activeTextColor: _TxHistoryColors.roseText,
                      activeBackgroundColor: const Color(0xFF281316),
                      onTap: () {
                        controller.selectedTypeFilter.value =
                            selectedType == StockTransactionType.outType
                            ? null
                            : StockTransactionType.outType;
                      },
                    ),
                  ),
                  _LuxuryFilterPill(
                    label: selectedDate == null
                        ? 'Filter Tanggal'
                        : DateFormat('dd MMM yyyy').format(selectedDate),
                    icon: Icons.calendar_today_outlined,
                    isSelected: selectedDate != null,
                    useGoldGradientWhenSelected: false,
                    activeBorderColor: _TxHistoryColors.goldHighlight,
                    activeTextColor: _TxHistoryColors.goldHighlight,
                    activeBackgroundColor: const Color(0xFF261E0C),
                    onTap: onPickDate,
                  ),
                  if (selectedDate != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _LuxuryFilterPill(
                        label: 'Hapus Tanggal',
                        icon: Icons.close_rounded,
                        isSelected: true,
                        useGoldGradientWhenSelected: false,
                        activeBorderColor: _TxHistoryColors.roseOut.withValues(
                          alpha: 0.65,
                        ),
                        activeTextColor: _TxHistoryColors.roseText,
                        activeBackgroundColor: const Color(0xFF281316),
                        onTap: () => controller.selectedDateFilter.value = null,
                      ),
                    ),
                ],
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
    this.icon,
    this.useGoldGradientWhenSelected = true,
    this.activeBorderColor = _TxHistoryColors.goldHighlight,
    this.activeTextColor = _TxHistoryColors.bgPrimary,
    this.activeBackgroundColor = _TxHistoryColors.cardBg,
  });

  final String label;
  final IconData? icon;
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
    final fgColor = widget.isSelected
        ? widget.activeTextColor
        : (_hovered
              ? _TxHistoryColors.textPrimary
              : _TxHistoryColors.textSecondary);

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
            gradient: useGoldGradient ? _TxHistoryColors.goldGradient : null,
            color: useGoldGradient
                ? null
                : (widget.isSelected
                      ? widget.activeBackgroundColor
                      : (_hovered
                            ? const Color(0xFF222019)
                            : _TxHistoryColors.cardInner)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected
                  ? widget.activeBorderColor
                  : (_hovered
                        ? _TxHistoryColors.goldPrimary.withValues(alpha: 0.48)
                        : _TxHistoryColors.goldPrimary.withValues(alpha: 0.22)),
            ),
            boxShadow: (widget.isSelected && useGoldGradient)
                ? [
                    BoxShadow(
                      color: _TxHistoryColors.goldPrimary.withValues(
                        alpha: 0.24,
                      ),
                      blurRadius: 10,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 14,
                  color: widget.isSelected
                      ? fgColor
                      : _TxHistoryColors.goldPrimary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  color: fgColor,
                  fontWeight: widget.isSelected
                      ? FontWeight.w800
                      : FontWeight.w600,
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

class _EmptyTransactionState extends StatelessWidget {
  const _EmptyTransactionState({
    required this.hasFilter,
    required this.onResetFilter,
    required this.onRecordTransaction,
  });

  final bool hasFilter;
  final VoidCallback onResetFilter;
  final VoidCallback onRecordTransaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _TxHistoryColors.cardBg.withValues(alpha: 0.96),
            _TxHistoryColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.28),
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
              color: _TxHistoryColors.cardInner,
              shape: BoxShape.circle,
              border: Border.all(
                color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.14),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Icon(
              hasFilter
                  ? Icons.filter_list_off_rounded
                  : Icons.receipt_long_outlined,
              size: 46,
              color: _TxHistoryColors.goldHighlight,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter
                ? 'Transaksi Tidak Ditemukan'
                : 'Belum ada riwayat transaksi',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: _TxHistoryColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilter
                ? 'Coba ubah kata kunci pencarian, tipe, atau tanggal transaksi.'
                : 'Catat stok masuk atau stok keluar pertama Anda untuk melihat riwayat di sini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _TxHistoryColors.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          if (hasFilter)
            OutlinedButton.icon(
              onPressed: onResetFilter,
              style: OutlinedButton.styleFrom(
                backgroundColor: _TxHistoryColors.bgSecondary,
                foregroundColor: _TxHistoryColors.goldHighlight,
                side: BorderSide(
                  color: _TxHistoryColors.goldPrimary.withValues(alpha: 0.55),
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
              onPressed: onRecordTransaction,
              backgroundColor: _TxHistoryColors.goldPrimary,
              foregroundColor: _TxHistoryColors.bgPrimary,
              gradient: _TxHistoryColors.goldGradient,
              borderRadius: 12,
              verticalPadding: 13,
              icon: Icons.swap_vert_rounded,
              label: 'Catat Transaksi',
            ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatefulWidget {
  const _TransactionCard({required this.tx});

  final StockTransactionModel tx;

  @override
  State<_TransactionCard> createState() => _TransactionCardState();
}

class _TransactionCardState extends State<_TransactionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final isIn = tx.isStockIn;
    final badgeAccent = isIn
        ? _TxHistoryColors.emeraldText
        : _TxHistoryColors.roseText;
    final badgeBorder = isIn
        ? _TxHistoryColors.emeraldIn
        : _TxHistoryColors.roseOut;
    final badgeBg = isIn ? const Color(0xFF0E261A) : const Color(0xFF281316);
    final formattedDate = DateFormat(
      'dd MMM yyyy, HH:mm',
    ).format(tx.tanggal.toLocal());
    final formattedQty = NumberFormat.decimalPattern().format(tx.jumlah);
    final unit = tx.itemUnit ?? 'unit';

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2.5 : 0, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [const Color(0xFF232018), _TxHistoryColors.bgSecondary]
                : [_TxHistoryColors.cardBg, _TxHistoryColors.bgSecondary],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hovered
                ? _TxHistoryColors.goldHighlight.withValues(alpha: 0.60)
                : _TxHistoryColors.goldPrimary.withValues(alpha: 0.24),
            width: _hovered ? 1.15 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.56 : 0.42),
              blurRadius: _hovered ? 22 : 14,
              offset: Offset(0, _hovered ? 10 : 5),
            ),
            BoxShadow(
              color: _TxHistoryColors.goldPrimary.withValues(
                alpha: _hovered ? 0.12 : 0.04,
              ),
              blurRadius: _hovered ? 16 : 10,
              spreadRadius: -2,
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: badgeBorder.withValues(alpha: 0.50)),
                boxShadow: [
                  BoxShadow(
                    color: badgeBorder.withValues(alpha: 0.16),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(
                isIn
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: badgeAccent,
                size: 22,
              ),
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
                          tx.itemName ?? 'Barang',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: _TxHistoryColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: badgeBorder.withValues(alpha: 0.50),
                          ),
                        ),
                        child: Text(
                          '${isIn ? '+' : '-'}$formattedQty $unit (${tx.tipe.code})',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: badgeAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'SKU: ${tx.itemSku ?? '-'} • $formattedDate',
                    style: const TextStyle(
                      color: _TxHistoryColors.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (tx.catatan != null && tx.catatan!.trim().isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _TxHistoryColors.cardInner,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _TxHistoryColors.goldPrimary.withValues(
                            alpha: 0.16,
                          ),
                        ),
                      ),
                      child: Text(
                        tx.catatan!,
                        style: const TextStyle(
                          color: _TxHistoryColors.textPrimary,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 14.5,
                        color: _TxHistoryColors.goldPrimary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Dicatat oleh: ${tx.userName ?? '-'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _TxHistoryColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (!tx.synced) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2B1E08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _TxHistoryColors.goldPrimary.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Belum Sync',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _TxHistoryColors.goldHighlight,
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
      ),
    );
  }
}

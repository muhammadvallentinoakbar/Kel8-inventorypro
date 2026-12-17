import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../widgets/saas_motion.dart';
import '../../items/controllers/item_controller.dart';
import '../controllers/stock_transaction_controller.dart';
import 'widgets/stock_in_form.dart';
import 'widgets/stock_out_form.dart';
import 'widgets/stock_transaction_form_shared.dart';

/// Halaman utama **Transaksi Stok** dengan pilihan **Stok Masuk** dan **Stok Keluar**
/// yang mengisi layar penuh pada laptop/desktop serta responsif di tablet dan HP.
class StockTransactionPage extends StatefulWidget {
  const StockTransactionPage({super.key});

  @override
  State<StockTransactionPage> createState() => _StockTransactionPageState();
}

class _StockTransactionPageState extends State<StockTransactionPage> {
  StockTransactionType _activeType = StockTransactionType.inType;
  ItemModel? _initialItem;

  ItemController get _itemController => Get.find<ItemController>();
  StockTransactionController get _txController =>
      Get.find<StockTransactionController>();

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is StockTransactionType) {
      _activeType = args;
    } else if (args is ItemModel) {
      _initialItem = args;
    } else if (args is Map<String, dynamic>) {
      final type = args['initialType'];
      final item = args['item'];
      if (type is StockTransactionType) {
        _activeType = type;
      }
      if (item is ItemModel) {
        _initialItem = item;
      }
    }

    if (_itemController.items.isEmpty && !_itemController.isLoading.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _itemController.loadInitialData();
      });
    }
    if (_txController.transactions.isEmpty &&
        !_txController.isLoading.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _txController.fetchTransactions();
      });
    }
  }

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: StockTxColors.bgPrimary,
      canvasColor: StockTxColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: StockTxColors.goldPrimary,
        onPrimary: StockTxColors.bgPrimary,
        secondary: StockTxColors.goldHighlight,
        surface: StockTxColors.cardBg,
        onSurface: StockTxColors.textPrimary,
        error: const Color(0xFFFCA5A5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: StockTxColors.goldHighlight,
        selectionColor: StockTxColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: StockTxColors.goldHighlight,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Scaffold(
        backgroundColor: StockTxColors.bgPrimary,
        appBar: AppBar(
          backgroundColor: StockTxColors.bgPrimary,
          foregroundColor: StockTxColors.textPrimary,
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
                    StockTxColors.goldPrimary.withValues(alpha: 0.42),
                    StockTxColors.goldHighlight.withValues(alpha: 0.55),
                    StockTxColors.goldPrimary.withValues(alpha: 0.42),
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
                      StockTxColors.goldHighlight,
                      StockTxColors.goldPrimary,
                      StockTxColors.goldDeep,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: StockTxColors.goldHighlight.withValues(alpha: 0.55),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: StockTxColors.goldPrimary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.swap_vert_rounded,
                  size: 19,
                  color: StockTxColors.bgPrimary,
                ),
              ),
              const SizedBox(width: 12),
              const Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transaksi Stok',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: StockTxColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'InventoryPro',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: StockTxColors.goldHighlight,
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
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _LuxuryAppBarIconButton(
                tooltip: 'Riwayat Transaksi',
                icon: Icons.history_rounded,
                onPressed: () => Get.toNamed(Routes.transactionHistory),
              ),
            ),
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
                        StockTxColors.goldPrimary.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final isDesktop = w >= 920;
                  final hPad = w >= 1280 ? 32.0 : (isDesktop ? 24.0 : 16.0);

                  return Obx(() {
                    if (_itemController.isLoading.value &&
                        _itemController.items.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: StockTxColors.goldHighlight,
                        ),
                      );
                    }

                    final modeCards = _buildModeSelector(
                      vertical: isDesktop,
                    );
                    final formSection = _buildMainFormSection(context);

                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: hPad,
                        vertical: 22,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 44).clamp(
                            0,
                            double.infinity,
                          ),
                        ),
                        child: SizedBox(
                          width: w - hPad * 2,
                          child: isDesktop
                              ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SaasEntrance(
                                      child: _TransactionOverviewBanner(
                                        activeType: _activeType,
                                        totalProducts:
                                            _itemController.totalProducts,
                                        totalInToday:
                                            _txController.totalInToday,
                                        totalOutToday:
                                            _txController.totalOutToday,
                                        onOpenHistory: () => Get.toNamed(
                                          Routes.transactionHistory,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 4,
                                          child: SaasEntrance(
                                            delay: const Duration(
                                              milliseconds: 60,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                modeCards,
                                                const SizedBox(height: 18),
                                                _RecentActivitySidebar(
                                                  transactions: _txController
                                                      .transactions
                                                      .take(4)
                                                      .toList(),
                                                  onViewAll: () => Get.toNamed(
                                                    Routes.transactionHistory,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 22),
                                        Expanded(
                                          flex: 8,
                                          child: SaasEntrance(
                                            delay: const Duration(
                                              milliseconds: 110,
                                            ),
                                            child: formSection,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SaasEntrance(child: modeCards),
                                    const SizedBox(height: 18),
                                    SaasEntrance(
                                      delay: const Duration(milliseconds: 70),
                                      child: formSection,
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    );
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelector({required bool vertical}) {
    final inCard = _TransactionModeCard(
      title: 'Stok Masuk',
      subtitle: 'Tambah stok barang (IN)',
      icon: Icons.arrow_downward_rounded,
      accentColor: StockTxColors.emeraldIn,
      accentTextColor: StockTxColors.emeraldText,
      isSelected: _activeType == StockTransactionType.inType,
      onTap: () {
        setState(() {
          _activeType = StockTransactionType.inType;
        });
      },
    );

    final outCard = _TransactionModeCard(
      title: 'Stok Keluar',
      subtitle: 'Keluarkan stok barang (OUT)',
      icon: Icons.arrow_upward_rounded,
      accentColor: StockTxColors.roseOut,
      accentTextColor: StockTxColors.roseText,
      isSelected: _activeType == StockTransactionType.outType,
      onTap: () {
        setState(() {
          _activeType = StockTransactionType.outType;
        });
      },
    );

    if (vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [inCard, const SizedBox(height: 12), outCard],
      );
    }

    return Row(
      children: [
        Expanded(child: inCard),
        const SizedBox(width: 12),
        Expanded(child: outCard),
      ],
    );
  }

  Widget _buildMainFormSection(BuildContext context) {
    if (_itemController.items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              StockTxColors.cardBg.withValues(alpha: 0.96),
              StockTxColors.bgSecondary.withValues(alpha: 0.98),
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: StockTxColors.goldPrimary.withValues(alpha: 0.28),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.48),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: StockTxColors.cardInner,
                shape: BoxShape.circle,
                border: Border.all(
                  color: StockTxColors.goldPrimary.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: StockTxColors.goldHighlight,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Belum ada data barang',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: StockTxColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tambahkan barang terlebih dahulu sebelum mencatat transaksi stok masuk atau keluar.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: StockTxColors.textSecondary,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 18),
            SaasActionButton(
              onPressed: () => Get.toNamed(Routes.itemForm),
              backgroundColor: StockTxColors.goldPrimary,
              foregroundColor: StockTxColors.bgPrimary,
              gradient: StockTxColors.goldGradient,
              borderRadius: 12,
              verticalPadding: 13,
              icon: Icons.add_rounded,
              label: 'Tambah Barang',
            ),
          ],
        ),
      );
    }

    final isIn = _activeType == StockTransactionType.inType;
    final modeColor = isIn
        ? StockTxColors.emeraldText
        : StockTxColors.roseText;
    final modeBg = isIn ? const Color(0xFF0E261A) : const Color(0xFF281316);
    final modeBorder = isIn ? StockTxColors.emeraldIn : StockTxColors.roseOut;

    return SaasHoverCard(
      padding: const EdgeInsets.all(24),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          StockTxColors.cardBg.withValues(alpha: 0.96),
          StockTxColors.bgSecondary.withValues(alpha: 0.98),
        ],
      ),
      borderColor: StockTxColors.goldPrimary.withValues(alpha: 0.28),
      hoverBorderColor: StockTxColors.goldHighlight,
      shadowColor: Colors.black,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: modeBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: modeBorder.withValues(alpha: 0.45)),
                ),
                child: Icon(
                  isIn
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: modeColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isIn ? 'Form Stok Masuk' : 'Form Stok Keluar',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: StockTxColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isIn
                          ? 'Catat penambahan stok barang ke gudang'
                          : 'Catat pengeluaran stok barang dengan validasi ketersediaan',
                      style: const TextStyle(
                        color: StockTxColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    StockTxColors.goldPrimary.withValues(alpha: 0.32),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          if (isIn)
            StockInForm(initialItem: _initialItem)
          else
            StockOutForm(initialItem: _initialItem),
        ],
      ),
    );
  }
}

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    required this.tooltip,
    required this.icon,
    this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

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
                ? StockTxColors.goldPrimary.withValues(alpha: 0.16)
                : StockTxColors.bgSecondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: StockTxColors.goldPrimary.withValues(
                alpha: _hovered ? 0.55 : 0.22,
              ),
            ),
          ),
          child: Icon(
            widget.icon,
            size: 18,
            color: StockTxColors.goldHighlight,
          ),
        ),
      ),
    );
  }
}

class _TransactionOverviewBanner extends StatelessWidget {
  const _TransactionOverviewBanner({
    required this.activeType,
    required this.totalProducts,
    required this.totalInToday,
    required this.totalOutToday,
    required this.onOpenHistory,
  });

  final StockTransactionType activeType;
  final int totalProducts;
  final int totalInToday;
  final int totalOutToday;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern();
    final isIn = activeType == StockTransactionType.inType;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.55, 1.0],
          colors: [
            Color(0xFF0C0C0E),
            StockTxColors.bgSecondary,
            Color(0xFF231C0F),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: StockTxColors.goldPrimary.withValues(alpha: 0.34),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.22,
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
                    StockTxColors.bgPrimary.withValues(alpha: 0.90),
                    StockTxColors.bgSecondary.withValues(alpha: 0.70),
                    const Color(0xFF211A0E).withValues(alpha: 0.74),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: StockTxColors.goldGradient,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: StockTxColors.goldPrimary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    isIn
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    color: StockTxColors.bgPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isIn
                            ? 'Operasional Stok Masuk Gudang'
                            : 'Operasional Stok Keluar Gudang',
                        style: const TextStyle(
                          color: StockTxColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Setiap transaksi tercatat atomik dan langsung memperbarui saldo stok.',
                        style: TextStyle(
                          color: StockTxColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _HeaderStatChip(
                      label: 'Produk',
                      value: fmt.format(totalProducts),
                      color: StockTxColors.goldHighlight,
                    ),
                    _HeaderStatChip(
                      label: 'Masuk Hari Ini',
                      value: '+${fmt.format(totalInToday)}',
                      color: StockTxColors.emeraldText,
                    ),
                    _HeaderStatChip(
                      label: 'Keluar Hari Ini',
                      value: '-${fmt.format(totalOutToday)}',
                      color: StockTxColors.roseText,
                    ),
                    OutlinedButton.icon(
                      onPressed: onOpenHistory,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: StockTxColors.bgSecondary,
                        foregroundColor: StockTxColors.goldHighlight,
                        side: BorderSide(
                          color: StockTxColors.goldPrimary.withValues(
                            alpha: 0.45,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.history_rounded, size: 17),
                      label: const Text(
                        'Lihat Riwayat',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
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

class _HeaderStatChip extends StatelessWidget {
  const _HeaderStatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: StockTxColors.bgPrimary.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: StockTxColors.goldPrimary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: StockTxColors.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentActivitySidebar extends StatelessWidget {
  const _RecentActivitySidebar({
    required this.transactions,
    required this.onViewAll,
  });

  final List<StockTransactionModel> transactions;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            StockTxColors.cardBg.withValues(alpha: 0.95),
            StockTxColors.bgSecondary.withValues(alpha: 0.98),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: StockTxColors.goldPrimary.withValues(alpha: 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.44),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 17,
                    color: StockTxColors.goldHighlight,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Aktivitas Terbaru',
                    style: TextStyle(
                      color: StockTxColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  foregroundColor: StockTxColors.goldHighlight,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Semua',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (transactions.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              decoration: BoxDecoration(
                color: StockTxColors.cardInner,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: StockTxColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              child: const Text(
                'Belum ada transaksi tercatat. Simpan form di kanan untuk melihat aktivitas terbaru.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: StockTxColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < transactions.length; i++) ...[
                  _MiniActivityRow(tx: transactions[i]),
                  if (i < transactions.length - 1)
                    const Divider(height: 12, color: Color(0xFF262626)),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniActivityRow extends StatelessWidget {
  const _MiniActivityRow({required this.tx});

  final StockTransactionModel tx;

  @override
  Widget build(BuildContext context) {
    final isIn = tx.isStockIn;
    final fg = isIn ? StockTxColors.emeraldText : StockTxColors.roseText;
    final bg = isIn ? const Color(0xFF0E261A) : const Color(0xFF281316);
    final fmtDate = DateFormat('dd MMM, HH:mm').format(tx.tanggal.toLocal());

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            isIn ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            size: 16,
            color: fg,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tx.itemName ?? 'Barang',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: StockTxColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              Text(
                '${tx.itemSku ?? '-'} • $fmtDate',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: StockTxColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${isIn ? '+' : '-'}${tx.jumlah}',
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

class _TransactionModeCard extends StatefulWidget {
  const _TransactionModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.accentTextColor,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color accentTextColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_TransactionModeCard> createState() => _TransactionModeCardState();
}

class _TransactionModeCardState extends State<_TransactionModeCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.isSelected
                ? [
                    Color.alphaBlend(
                      widget.accentColor.withValues(alpha: 0.14),
                      StockTxColors.cardBg,
                    ),
                    StockTxColors.bgSecondary,
                  ]
                : (_hovered
                      ? [const Color(0xFF211F19), StockTxColors.bgSecondary]
                      : [StockTxColors.cardBg, StockTxColors.bgSecondary]),
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: widget.isSelected
                ? widget.accentTextColor.withValues(alpha: 0.85)
                : (_hovered
                      ? StockTxColors.goldPrimary.withValues(alpha: 0.45)
                      : StockTxColors.goldPrimary.withValues(alpha: 0.22)),
            width: widget.isSelected ? 1.8 : 1.0,
          ),
          boxShadow: widget.isSelected
              ? [
                  BoxShadow(
                    color: widget.accentColor.withValues(alpha: 0.20),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            splashColor: widget.accentColor.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.accentColor.withValues(alpha: 0.50),
                      ),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.accentTextColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            color: widget.isSelected
                                ? widget.accentTextColor
                                : StockTxColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: StockTxColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: widget.accentTextColor,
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

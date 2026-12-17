import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/models/item_model.dart';
import '../../../../widgets/item_image_box.dart';
import '../../../../widgets/saas_motion.dart';

/// Palet warna Luxury Dark Gold untuk form Transaksi Stok InventoryPro.
class StockTxColors {
  StockTxColors._();

  static const Color bgPrimary = Color(0xFF090909);
  static const Color bgSecondary = Color(0xFF151515);
  static const Color cardBg = Color(0xFF1C1C1C);
  static const Color cardInner = Color(0xFF111111);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD978);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);
  static const Color inputBorder = Color(0xFF332D22);

  static const Color emeraldIn = Color(0xFF22C55E);
  static const Color emeraldText = Color(0xFF4ADE80);
  static const Color roseOut = Color(0xFFF43F5E);
  static const Color roseText = Color(0xFFFCA5A5);
  static const Color amberLow = Color(0xFFF59E0B);
  static const Color amberText = Color(0xFFFBBF24);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD978), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );

  static const TextStyle inputTextStyle = TextStyle(
    color: textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static ThemeData buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgPrimary,
      canvasColor: cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: goldPrimary,
        onPrimary: bgPrimary,
        secondary: goldHighlight,
        surface: cardBg,
        onSurface: textPrimary,
        error: const Color(0xFFFCA5A5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: goldHighlight,
        selectionColor: goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: goldHighlight,
      ),
    );
  }

  static InputDecoration buildInputDecoration({
    required String label,
    String? hint,
    String? suffixText,
    required Widget prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffixText,
      labelStyle: const TextStyle(
        color: textSecondary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: const TextStyle(
        color: goldHighlight,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: Color(0xFF6B665D), fontSize: 13.5),
      suffixStyle: const TextStyle(
        color: goldHighlight,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      errorStyle: const TextStyle(
        color: Color(0xFFFCA5A5),
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: IconTheme(
        data: const IconThemeData(color: goldPrimary, size: 20),
        child: prefixIcon,
      ),
      suffixIcon: suffixIcon != null
          ? IconTheme(
              data: const IconThemeData(color: goldHighlight, size: 20),
              child: suffixIcon,
            )
          : null,
      filled: true,
      fillColor: bgSecondary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: goldHighlight, width: 1.7),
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
}

/// Kartu informasi stok barang terpilih beserta pratinjau estimasi stok
/// setelah transaksi masuk atau keluar berdasarkan data stok aktual.
class SelectedItemSummaryCard extends StatelessWidget {
  const SelectedItemSummaryCard({
    super.key,
    required this.item,
    this.isStockIn = true,
    this.transactionQuantity = 0,
  });

  final ItemModel item;
  final bool isStockIn;
  final int transactionQuantity;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern();
    final isLow = item.isLowStock;
    final statusColor = isLow
        ? StockTxColors.amberText
        : StockTxColors.emeraldText;
    final statusBorder = isLow
        ? StockTxColors.amberLow
        : StockTxColors.emeraldIn;
    final statusBg = isLow
        ? const Color(0xFF2B1F08)
        : const Color(0xFF0E291C);

    final validQty = transactionQuantity > 0 ? transactionQuantity : 0;
    final estimatedStock = isStockIn
        ? item.stock + validQty
        : item.stock - validQty;
    final isNegativeEstimate = estimatedStock < 0;

    final txColor = isStockIn
        ? StockTxColors.emeraldText
        : (isNegativeEstimate
              ? StockTxColors.roseText
              : StockTxColors.amberText);

    final afterColor = isNegativeEstimate
        ? StockTxColors.roseText
        : (estimatedStock <= item.minStock
              ? StockTxColors.amberText
              : StockTxColors.goldHighlight);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: StockTxColors.cardInner,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: StockTxColors.goldPrimary.withValues(alpha: 0.30),
        ),
        boxShadow: [
          BoxShadow(
            color: StockTxColors.goldPrimary.withValues(alpha: 0.05),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ItemImageBox(
                imageUrl: item.imageUrl,
                localImagePath: item.localImagePath,
                width: 60,
                height: 60,
                borderRadius: 12,
                placeholderIconSize: 24,
                backgroundColor: StockTxColors.bgSecondary,
                borderColor: StockTxColors.goldPrimary.withValues(alpha: 0.30),
                placeholderIconColor: StockTxColors.goldPrimary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: StockTxColors.textPrimary,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'SKU: ${item.sku}',
                          style: const TextStyle(
                            color: StockTxColors.goldHighlight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          '•',
                          style: TextStyle(color: StockTxColors.textSecondary),
                        ),
                        Text(
                          item.categoryName ?? 'Tanpa Kategori',
                          style: const TextStyle(
                            color: StockTxColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const Text(
                          '•',
                          style: TextStyle(color: StockTxColors.textSecondary),
                        ),
                        Text(
                          'Satuan: ${item.unit}',
                          style: const TextStyle(
                            color: StockTxColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: statusBorder.withValues(alpha: 0.50),
                            ),
                          ),
                          child: Text(
                            'Stok saat ini: ${fmt.format(item.stock)} ${item.unit}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                        Text(
                          'Min: ${fmt.format(item.minStock)} ${item.unit}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: StockTxColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: StockTxColors.bgSecondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: StockTxColors.goldPrimary.withValues(alpha: 0.22),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 430;
                final currentTile = _StockCalcMetric(
                  label: 'Stok Tersedia',
                  value: '${fmt.format(item.stock)} ${item.unit}',
                  valueColor: StockTxColors.textPrimary,
                );
                final deltaTile = _StockCalcMetric(
                  label: isStockIn ? 'Barang Masuk' : 'Barang Keluar',
                  value:
                      '${isStockIn ? '+' : '-'}${fmt.format(validQty)} ${item.unit}',
                  valueColor: txColor,
                );
                final afterTile = _StockCalcMetric(
                  label: 'Estimasi Setelah Transaksi',
                  value: isNegativeEstimate
                      ? 'Tidak Mencukupi'
                      : '${fmt.format(estimatedStock)} ${item.unit}',
                  valueColor: afterColor,
                );

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: currentTile),
                          const SizedBox(width: 8),
                          Expanded(child: deltaTile),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1, color: Color(0xFF262626)),
                      ),
                      afterTile,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: currentTile),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: StockTxColors.goldPrimary,
                      ),
                    ),
                    Expanded(child: deltaTile),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.drag_handle_rounded,
                        size: 16,
                        color: StockTxColors.goldPrimary,
                      ),
                    ),
                    Expanded(child: afterTile),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StockCalcMetric extends StatelessWidget {
  const _StockCalcMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: StockTxColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Dropdown pemilih barang dari daftar barang aktif Supabase.
class TransactionItemDropdown extends StatelessWidget {
  const TransactionItemDropdown({
    super.key,
    required this.items,
    required this.selectedItemId,
    required this.onChanged,
  });

  final List<ItemModel> items;
  final String? selectedItemId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final validSelectedId = items.any((e) => e.id == selectedItemId)
        ? selectedItemId
        : null;

    return SaasFocusField(
      focusColor: StockTxColors.goldPrimary,
      borderRadius: 14,
      child: DropdownButtonFormField<String>(
        initialValue: validSelectedId,
        isExpanded: true,
        dropdownColor: StockTxColors.cardBg,
        iconEnabledColor: StockTxColors.goldHighlight,
        style: StockTxColors.inputTextStyle,
        decoration: StockTxColors.buildInputDecoration(
          label: 'Pilih Barang *',
          prefixIcon: const Icon(Icons.inventory_2_outlined),
        ),
        hint: const Text(
          'Pilih barang berdasarkan nama / SKU',
          style: TextStyle(color: Color(0xFF6B665D), fontSize: 13.5),
        ),
        items: items
            .map(
              (item) => DropdownMenuItem<String>(
                value: item.id,
                child: Text(
                  '${item.name} (${item.sku}) • Stok: ${item.stock} ${item.unit}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: StockTxColors.textPrimary),
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Pilih barang terlebih dahulu.';
          }
          return null;
        },
      ),
    );
  }
}

/// Field pemilih tanggal & jam transaksi dengan tema dark charcoal & gold.
class TransactionDatePickerField extends StatelessWidget {
  const TransactionDatePickerField({
    super.key,
    required this.selectedDate,
    required this.onPickDate,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onPickDate;

  Future<void> _openPicker(BuildContext context) async {
    final now = DateTime.now();
    final darkGoldTheme = StockTxColors.buildLuxuryDarkTheme(context).copyWith(
      datePickerTheme: DatePickerThemeData(
        backgroundColor: StockTxColors.bgSecondary,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: StockTxColors.cardInner,
        headerForegroundColor: StockTxColors.goldHighlight,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return StockTxColors.bgPrimary;
          }
          return StockTxColors.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return StockTxColors.goldPrimary;
          }
          return null;
        }),
        todayForegroundColor: const WidgetStatePropertyAll(
          StockTxColors.goldHighlight,
        ),
        todayBorder: const BorderSide(color: StockTxColors.goldPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: StockTxColors.goldPrimary.withValues(alpha: 0.35),
          ),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: StockTxColors.bgSecondary,
        dialBackgroundColor: StockTxColors.cardInner,
        dialHandColor: StockTxColors.goldPrimary,
        hourMinuteColor: StockTxColors.cardBg,
        hourMinuteTextColor: StockTxColors.goldHighlight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: StockTxColors.goldPrimary.withValues(alpha: 0.35),
          ),
        ),
      ),
    );

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
      builder: (dialogContext, child) => Theme(
        data: darkGoldTheme,
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selectedDate),
      builder: (dialogContext, child) => Theme(
        data: darkGoldTheme,
        child: child ?? const SizedBox.shrink(),
      ),
    );

    final resolved = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime?.hour ?? selectedDate.hour,
      pickedTime?.minute ?? selectedDate.minute,
    );
    onPickDate(resolved);
  }

  @override
  Widget build(BuildContext context) {
    final formatted = DateFormat('dd MMM yyyy, HH:mm').format(selectedDate);

    return InkWell(
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: StockTxColors.buildInputDecoration(
          label: 'Tanggal Transaksi *',
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          suffixIcon: const Icon(Icons.edit_calendar_outlined),
        ),
        child: Text(
          formatted,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: StockTxColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Baris tombol aksi Simpan Transaksi (Gold Gradient) dan Batal (Dark Outline).
class TransactionActionButtons extends StatelessWidget {
  const TransactionActionButtons({
    super.key,
    required this.isBusy,
    required this.onCancel,
    required this.onSubmit,
    required this.submitLabel,
    required this.submitIcon,
  });

  final bool isBusy;
  final VoidCallback onCancel;
  final VoidCallback? onSubmit;
  final String submitLabel;
  final IconData submitIcon;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 400;

        final cancelBtn = OutlinedButton.icon(
          onPressed: isBusy ? null : onCancel,
          style: OutlinedButton.styleFrom(
            backgroundColor: StockTxColors.bgSecondary,
            foregroundColor: StockTxColors.textSecondary,
            side: BorderSide(
              color: StockTxColors.goldPrimary.withValues(alpha: 0.30),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.close_rounded, size: 18),
          label: const Text(
            'Batal',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        );

        final submitBtn = SaasActionButton(
          onPressed: isBusy ? null : onSubmit,
          isLoading: isBusy,
          backgroundColor: StockTxColors.goldPrimary,
          foregroundColor: StockTxColors.bgPrimary,
          gradient: StockTxColors.goldGradient,
          borderRadius: 14,
          icon: submitIcon,
          label: submitLabel,
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              submitBtn,
              const SizedBox(height: 10),
              cancelBtn,
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 2, child: cancelBtn),
            const SizedBox(width: 12),
            Expanded(flex: 5, child: submitBtn),
          ],
        );
      },
    );
  }
}

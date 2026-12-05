import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/inventory_palette.dart';
import '../../../../data/models/item_model.dart';
import '../../../../widgets/item_image_box.dart';

/// Kartu ringkasan barang terpilih pada form transaksi stok.
class SelectedItemSummaryCard extends StatelessWidget {
  const SelectedItemSummaryCard({super.key, required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final isLow = item.isLowStock;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: InventoryPalette.inputFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      child: Row(
        children: [
          ItemImageBox(
            imageUrl: item.imageUrl,
            localImagePath: item.localImagePath,
            width: 56,
            height: 56,
            borderRadius: 12,
            placeholderIconSize: 24,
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
                    fontWeight: FontWeight.w700,
                    color: InventoryPalette.slateDark,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: InventoryPalette.textMuted,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 6),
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
                        color: isLow
                            ? Colors.orange.shade100
                            : Colors.green.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Stok saat ini: ${NumberFormat.decimalPattern().format(item.stock)} ${item.unit}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isLow
                              ? Colors.orange.shade900
                              : Colors.green.shade900,
                        ),
                      ),
                    ),
                    Text(
                      'Min: ${item.minStock} ${item.unit}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: InventoryPalette.textMuted,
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

    return DropdownButtonFormField<String>(
      initialValue: validSelectedId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Pilih Barang *',
        prefixIcon: const Icon(Icons.inventory_2_outlined),
        filled: true,
        fillColor: InventoryPalette.inputFill,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      hint: const Text('Pilih barang berdasarkan nama / SKU'),
      items: items
          .map(
            (item) => DropdownMenuItem<String>(
              value: item.id,
              child: Text(
                '${item.name} (${item.sku}) • Stok: ${item.stock} ${item.unit}',
                overflow: TextOverflow.ellipsis,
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
    );
  }
}

/// Field pemilih tanggal & jam transaksi.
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
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (pickedDate == null || !context.mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selectedDate),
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
        decoration: InputDecoration(
          labelText: 'Tanggal Transaksi *',
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          suffixIcon: const Icon(Icons.edit_calendar_outlined),
          filled: true,
          fillColor: InventoryPalette.inputFill,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(
          formatted,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: InventoryPalette.slateDark,
          ),
        ),
      ),
    );
  }
}

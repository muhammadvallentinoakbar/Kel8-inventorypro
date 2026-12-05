import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/inventory_palette.dart';
import '../../../../data/models/item_model.dart';
import '../../../items/controllers/item_controller.dart';
import '../../controllers/stock_transaction_controller.dart';
import 'stock_transaction_form_shared.dart';

/// Form transaksi **Stok Masuk (IN)**.
class StockInForm extends StatefulWidget {
  const StockInForm({super.key, this.initialItem});

  final ItemModel? initialItem;

  @override
  State<StockInForm> createState() => _StockInFormState();
}

class _StockInFormState extends State<StockInForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String? _selectedItemId;
  DateTime _selectedDate = DateTime.now();

  ItemController get _itemController => Get.find<ItemController>();
  StockTransactionController get _txController =>
      Get.find<StockTransactionController>();

  @override
  void initState() {
    super.initState();
    _selectedItemId = widget.initialItem?.id;
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(ItemModel? selectedItem) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (selectedItem == null) return;

    FocusScope.of(context).unfocus();
    final jumlah = int.parse(_qtyController.text.trim());

    final success = await _txController.submitStockIn(
      item: selectedItem,
      jumlah: jumlah,
      tanggal: _selectedDate,
      catatan: _noteController.text,
    );

    if (success && mounted) {
      _qtyController.clear();
      _noteController.clear();
      setState(() {
        _selectedDate = DateTime.now();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            final items = _itemController.items.toList();
            final selectedItem = _selectedItemId == null
                ? null
                : _itemController.findById(_selectedItemId!);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TransactionItemDropdown(
                  items: items,
                  selectedItemId: _selectedItemId,
                  onChanged: (value) {
                    setState(() {
                      _selectedItemId = value;
                    });
                  },
                ),
                if (selectedItem != null) ...[
                  const SizedBox(height: 14),
                  SelectedItemSummaryCard(item: selectedItem),
                ],
              ],
            );
          }),
          const SizedBox(height: 16),
          Obx(() {
            // Baca unit dari list reaktif saat item dipilih.
            _itemController.items.length;
            final selectedItem = _selectedItemId == null
                ? null
                : _itemController.findById(_selectedItemId!);
            return TextFormField(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Jumlah Stok Masuk *',
                hintText: 'Masukkan jumlah (> 0)',
                prefixIcon: const Icon(Icons.add_circle_outline_rounded),
                suffixText: selectedItem?.unit,
                filled: true,
                fillColor: InventoryPalette.inputFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              validator: _txController.validateQuantity,
            );
          }),
          const SizedBox(height: 16),
          TransactionDatePickerField(
            selectedDate: _selectedDate,
            onPickDate: (date) {
              setState(() {
                _selectedDate = date;
              });
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _noteController,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Catatan / Keterangan',
              hintText: 'Contoh: Restock dari supplier PT Maju Jaya',
              alignLabelWithHint: true,
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Icons.notes_rounded),
              ),
              filled: true,
              fillColor: InventoryPalette.inputFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Obx(() {
            final isBusy = _txController.isSubmitting.value;
            final selectedItem = _selectedItemId == null
                ? null
                : _itemController.findById(_selectedItemId!);
            return FilledButton.icon(
              onPressed: isBusy ? null : () => _submit(selectedItem),
              style: FilledButton.styleFrom(
                backgroundColor: InventoryPalette.accentEmerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.arrow_downward_rounded),
              label: Text(
                isBusy ? 'Menyimpan Stok Masuk...' : 'Simpan Stok Masuk',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

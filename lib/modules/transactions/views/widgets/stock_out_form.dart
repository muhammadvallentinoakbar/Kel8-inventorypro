import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/inventory_palette.dart';
import '../../../../data/models/item_model.dart';
import '../../../items/controllers/item_controller.dart';
import '../../controllers/stock_transaction_controller.dart';
import 'stock_transaction_form_shared.dart';

/// Form transaksi **Stok Keluar (OUT)** dengan validasi stok tersedia.
class StockOutForm extends StatefulWidget {
  const StockOutForm({super.key, this.initialItem});

  final ItemModel? initialItem;

  @override
  State<StockOutForm> createState() => _StockOutFormState();
}

class _StockOutFormState extends State<StockOutForm> {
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

    final success = await _txController.submitStockOut(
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
            _itemController.items.length;
            final selectedItem = _selectedItemId == null
                ? null
                : _itemController.findById(_selectedItemId!);
            final typedQty = int.tryParse(_qtyController.text.trim()) ?? 0;
            final isInsufficient =
                selectedItem != null && typedQty > selectedItem.stock;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Jumlah Stok Keluar *',
                    hintText: 'Masukkan jumlah (> 0)',
                    prefixIcon: const Icon(Icons.remove_circle_outline_rounded),
                    suffixText: selectedItem?.unit,
                    filled: true,
                    fillColor: InventoryPalette.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (value) {
                    if (selectedItem == null) {
                      return _txController.validateQuantity(value);
                    }
                    return _txController.validateStockOutQuantity(
                      value,
                      selectedItem.stock,
                    );
                  },
                ),
                if (isInsufficient) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Stok tidak mencukupi. Tersedia ${selectedItem.stock} ${selectedItem.unit}, diminta $typedQty ${selectedItem.unit}.',
                            style: TextStyle(
                              color: Colors.red.shade900,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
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
              hintText: 'Contoh: Pengiriman order pelanggan #INV-2026',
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
                backgroundColor: InventoryPalette.accentRose,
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
                  : const Icon(Icons.arrow_upward_rounded),
              label: Text(
                isBusy ? 'Menyimpan Stok Keluar...' : 'Simpan Stok Keluar',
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

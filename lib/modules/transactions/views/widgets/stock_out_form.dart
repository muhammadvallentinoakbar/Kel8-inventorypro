import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../data/models/item_model.dart';
import '../../../../widgets/saas_motion.dart';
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
    final typedQty = int.tryParse(_qtyController.text.trim()) ?? 0;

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
                  SelectedItemSummaryCard(
                    item: selectedItem,
                    isStockIn: false,
                    transactionQuantity: typedQty,
                  ),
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
            final isInsufficient =
                selectedItem != null && typedQty > selectedItem.stock;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SaasFocusField(
                  focusColor: StockTxColors.goldPrimary,
                  borderRadius: 14,
                  child: TextFormField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    style: StockTxColors.inputTextStyle,
                    cursorColor: StockTxColors.goldHighlight,
                    onChanged: (_) => setState(() {}),
                    decoration: StockTxColors.buildInputDecoration(
                      label: 'Jumlah Stok Keluar *',
                      hint: 'Masukkan jumlah (> 0)',
                      suffixText: selectedItem?.unit,
                      prefixIcon: const Icon(Icons.remove_circle_outline_rounded),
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
                ),
                if (isInsufficient) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: StockTxColors.roseOut.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: StockTxColors.roseOut.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: StockTxColors.roseText,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Stok tidak mencukupi. Tersedia ${selectedItem.stock} ${selectedItem.unit}, diminta $typedQty ${selectedItem.unit}.',
                            style: TextStyle(
                              color: StockTxColors.textPrimary,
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
          SaasFocusField(
            focusColor: StockTxColors.goldPrimary,
            borderRadius: 14,
            child: TextFormField(
              controller: _noteController,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              style: StockTxColors.inputTextStyle,
              cursorColor: StockTxColors.goldHighlight,
              decoration: StockTxColors.buildInputDecoration(
                label: 'Catatan / Keterangan',
                hint: 'Contoh: Pengiriman order pelanggan #INV-2026',
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Icon(Icons.notes_rounded),
                ),
              ).copyWith(alignLabelWithHint: true),
            ),
          ),
          const SizedBox(height: 22),
          Obx(() {
            final isBusy = _txController.isSubmitting.value;
            final selectedItem = _selectedItemId == null
                ? null
                : _itemController.findById(_selectedItemId!);
            return TransactionActionButtons(
              isBusy: isBusy,
              onCancel: () => Get.back(),
              onSubmit: () => _submit(selectedItem),
              submitIcon: Icons.arrow_upward_rounded,
              submitLabel: isBusy
                  ? 'Menyimpan Stok Keluar...'
                  : 'Simpan Stok Keluar',
            );
          }),
        ],
      ),
    );
  }
}

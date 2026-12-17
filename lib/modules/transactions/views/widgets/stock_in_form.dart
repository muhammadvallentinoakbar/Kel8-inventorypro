import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../data/models/item_model.dart';
import '../../../../widgets/saas_motion.dart';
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
                    isStockIn: true,
                    transactionQuantity: typedQty,
                  ),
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
            return SaasFocusField(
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
                  label: 'Jumlah Stok Masuk *',
                  hint: 'Masukkan jumlah (> 0)',
                  suffixText: selectedItem?.unit,
                  prefixIcon: const Icon(Icons.add_circle_outline_rounded),
                ),
                validator: _txController.validateQuantity,
              ),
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
                hint: 'Contoh: Restock dari supplier PT Maju Jaya',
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
              submitIcon: Icons.arrow_downward_rounded,
              submitLabel: isBusy
                  ? 'Menyimpan Stok Masuk...'
                  : 'Simpan Stok Masuk',
            );
          }),
        ],
      ),
    );
  }
}

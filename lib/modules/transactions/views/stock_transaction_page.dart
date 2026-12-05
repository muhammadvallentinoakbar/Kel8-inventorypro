import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/item_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../items/controllers/item_controller.dart';
import 'widgets/stock_in_form.dart';
import 'widgets/stock_out_form.dart';

/// Halaman utama **Transaksi Stok** dengan pilihan **Stok Masuk** dan **Stok Keluar**.
class StockTransactionPage extends StatefulWidget {
  const StockTransactionPage({super.key});

  @override
  State<StockTransactionPage> createState() => _StockTransactionPageState();
}

class _StockTransactionPageState extends State<StockTransactionPage> {
  StockTransactionType _activeType = StockTransactionType.inType;
  ItemModel? _initialItem;

  ItemController get _itemController => Get.find<ItemController>();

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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventoryPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        title: const Text(
          'Transaksi Stok',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat Transaksi',
            onPressed: () => Get.toNamed(Routes.transactionHistory),
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (_itemController.isLoading.value && _itemController.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _TransactionModeCard(
                            title: 'Stok Masuk',
                            subtitle: 'Tambah stok barang (IN)',
                            icon: Icons.arrow_downward_rounded,
                            accentColor: InventoryPalette.accentEmerald,
                            isSelected:
                                _activeType == StockTransactionType.inType,
                            onTap: () {
                              setState(() {
                                _activeType = StockTransactionType.inType;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TransactionModeCard(
                            title: 'Stok Keluar',
                            subtitle: 'Keluarkan stok barang (OUT)',
                            icon: Icons.arrow_upward_rounded,
                            accentColor: InventoryPalette.accentRose,
                            isSelected:
                                _activeType == StockTransactionType.outType,
                            onTap: () {
                              setState(() {
                                _activeType = StockTransactionType.outType;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (_itemController.items.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: InventoryPalette.cardBorder,
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              size: 56,
                              color: InventoryPalette.textMuted,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Belum ada data barang',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: InventoryPalette.slateDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Tambahkan barang terlebih dahulu sebelum mencatat transaksi stok masuk atau keluar.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: InventoryPalette.textMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => Get.toNamed(Routes.itemForm),
                              style: FilledButton.styleFrom(
                                backgroundColor: InventoryPalette.slateDark,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Tambah Barang'),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: InventoryPalette.cardBorder,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: InventoryPalette.slateDark.withValues(
                                alpha: 0.04,
                              ),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _activeType == StockTransactionType.inType
                                  ? 'Form Stok Masuk'
                                  : 'Form Stok Keluar',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: InventoryPalette.slateDark,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _activeType == StockTransactionType.inType
                                  ? 'Catat penambahan stok barang ke gudang'
                                  : 'Catat pengeluaran stok barang dengan validasi ketersediaan',
                              style: const TextStyle(
                                color: InventoryPalette.textMuted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (_activeType == StockTransactionType.inType)
                              StockInForm(initialItem: _initialItem)
                            else
                              StockOutForm(initialItem: _initialItem),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _TransactionModeCard extends StatelessWidget {
  const _TransactionModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? Colors.white : InventoryPalette.inputFill,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? accentColor : InventoryPalette.cardBorder,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? InventoryPalette.slateDark
                            : InventoryPalette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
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
        ),
      ),
    );
  }
}

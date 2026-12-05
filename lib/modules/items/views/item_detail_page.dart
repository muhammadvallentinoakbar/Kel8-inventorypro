import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../widgets/item_image_box.dart';
import '../controllers/item_controller.dart';

/// Halaman Detail Barang dengan aksi Edit dan Hapus/Nonaktifkan.
class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage({super.key});

  ItemController get _controller => Get.find<ItemController>();

  Future<void> _confirmDelete(BuildContext context, ItemModel item) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Konfirmasi Hapus Barang'),
        content: Text(
          item.hasTransactions
              ? 'Barang "${item.name}" memiliki riwayat transaksi sehingga akan dinonaktifkan (soft delete). Lanjutkan?'
              : 'Apakah Anda yakin ingin menghapus "${item.name}"? Jika barang memiliki riwayat transaksi, barang akan dinonaktifkan otomatis.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _controller.deleteItem(item);
      if (success) {
        Get.back();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final arg = Get.arguments;
    if (arg is! ItemModel) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Barang')),
        body: const Center(child: Text('Data barang tidak ditemukan.')),
      );
    }

    return Obx(() {
      final item = _controller.findById(arg.id) ?? arg;
      final isLow = item.isLowStock;

      return Scaffold(
        appBar: AppBar(
          title: const Text('Detail Barang'),
          actions: [
            IconButton(
              tooltip: 'Edit Barang',
              onPressed: () => Get.toNamed(Routes.itemForm, arguments: item),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Hapus Barang',
              onPressed: _controller.isSubmitting.value
                  ? null
                  : () => _confirmDelete(context, item),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ItemImageBox(
              imageUrl: item.imageUrl,
              height: 210,
              width: double.infinity,
              borderRadius: 14,
              placeholderIconSize: 56,
              emptyLabel: 'Belum ada foto barang',
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isLow
                        ? Colors.orange.shade100
                        : Colors.green.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isLow ? 'Stok Menipis' : 'Stok Aman',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isLow
                          ? Colors.orange.shade900
                          : Colors.green.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _DetailRow(label: 'SKU / Kode', value: item.sku),
                    const Divider(),
                    _DetailRow(
                      label: 'Kategori',
                      value: item.categoryName ?? 'Tanpa Kategori',
                    ),
                    const Divider(),
                    _DetailRow(label: 'Satuan', value: item.unit),
                    const Divider(),
                    _DetailRow(
                      label: 'Stok Saat Ini',
                      value: '${item.stock} ${item.unit}',
                    ),
                    const Divider(),
                    _DetailRow(
                      label: 'Stok Minimum',
                      value: '${item.minStock} ${item.unit}',
                    ),
                    const Divider(),
                    _DetailRow(
                      label: 'Lokasi Rak',
                      value:
                          (item.rackLocation != null &&
                              item.rackLocation!.isNotEmpty)
                          ? item.rackLocation!
                          : '-',
                    ),
                    if (item.updatedAt != null) ...[
                      const Divider(),
                      _DetailRow(
                        label: 'Terakhir Diperbarui',
                        value: DateFormat(
                          'dd MMM yyyy, HH:mm',
                        ).format(item.updatedAt!.toLocal()),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        Get.toNamed(Routes.itemForm, arguments: item),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit Barang'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _controller.isSubmitting.value
                        ? null
                        : () => _confirmDelete(context, item),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Get.toNamed(
                      Routes.stockTransaction,
                      arguments: {
                        'initialType': StockTransactionType.inType,
                        'item': item,
                      },
                    ),
                    icon: const Icon(Icons.arrow_downward_rounded),
                    label: const Text('Stok Masuk'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Get.toNamed(
                      Routes.stockTransaction,
                      arguments: {
                        'initialType': StockTransactionType.outType,
                        'item': item,
                      },
                    ),
                    icon: const Icon(Icons.arrow_upward_rounded),
                    label: const Text('Stok Keluar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: colorScheme.onSurfaceVariant)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

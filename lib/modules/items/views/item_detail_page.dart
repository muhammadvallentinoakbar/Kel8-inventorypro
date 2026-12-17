import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../data/models/stock_transaction_model.dart';
import '../../../data/services/location_service.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../../transactions/controllers/stock_transaction_controller.dart';
import '../controllers/item_controller.dart';

/// Palet warna Luxury Dark Gold untuk halaman Detail Barang InventoryPro.
class _DetailColors {
  _DetailColors._();

  static const Color bgPrimary = Color(0xFF090909);
  static const Color bgSecondary = Color(0xFF151515);
  static const Color cardBg = Color(0xFF1C1C1C);
  static const Color cardInner = Color(0xFF111111);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD978);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);

  static const Color emeraldSafe = Color(0xFF22C55E);
  static const Color emeraldText = Color(0xFF4ADE80);
  static const Color amberLow = Color(0xFFF59E0B);
  static const Color amberText = Color(0xFFFBBF24);
  static const Color roseCritical = Color(0xFFF43F5E);
  static const Color roseText = Color(0xFFFCA5A5);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFD978), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

/// Halaman Detail Barang bertema Premium Luxury Dark Gold dengan informasi
/// utama, analisis stok, koordinat GPS, riwayat mutasi timeline, dan aksi cepat.
class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage({super.key});

  ItemController get _controller => Get.find<ItemController>();

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _DetailColors.bgPrimary,
      canvasColor: _DetailColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _DetailColors.goldPrimary,
        onPrimary: _DetailColors.bgPrimary,
        secondary: _DetailColors.goldHighlight,
        surface: _DetailColors.cardBg,
        onSurface: _DetailColors.textPrimary,
      ),
      dividerColor: _DetailColors.goldPrimary.withValues(alpha: 0.14),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ItemModel item) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: _DetailColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: _DetailColors.goldPrimary.withValues(alpha: 0.28),
          ),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: _DetailColors.roseText,
              size: 24,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Konfirmasi Hapus Barang',
                style: TextStyle(
                  color: _DetailColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          item.hasTransactions
              ? 'Barang "${item.name}" memiliki riwayat transaksi sehingga akan dinonaktifkan (soft delete). Lanjutkan?'
              : 'Apakah Anda yakin ingin menghapus "${item.name}"? Jika barang memiliki riwayat transaksi, barang akan dinonaktifkan otomatis.',
          style: const TextStyle(
            color: _DetailColors.textSecondary,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _DetailColors.textSecondary,
              side: BorderSide(
                color: _DetailColors.goldPrimary.withValues(alpha: 0.28),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _DetailColors.roseCritical,
              foregroundColor: _DetailColors.textPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Get.back(result: true),
            child: const Text(
              'Hapus',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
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

  PreferredSizeWidget _buildAppBar({
    required BuildContext context,
    ItemModel? item,
    bool isSubmitting = false,
  }) {
    return AppBar(
      backgroundColor: _DetailColors.bgPrimary,
      foregroundColor: _DetailColors.textPrimary,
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
                _DetailColors.goldPrimary.withValues(alpha: 0.42),
                _DetailColors.goldHighlight.withValues(alpha: 0.55),
                _DetailColors.goldPrimary.withValues(alpha: 0.42),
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
                  _DetailColors.goldHighlight,
                  _DetailColors.goldPrimary,
                  _DetailColors.goldDeep,
                ],
              ),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: _DetailColors.goldHighlight.withValues(alpha: 0.55),
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: _DetailColors.goldPrimary.withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              size: 19,
              color: _DetailColors.bgPrimary,
            ),
          ),
          const SizedBox(width: 12),
          const Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detail Barang',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: _DetailColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'InventoryPro',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _DetailColors.goldHighlight,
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
      actions: item == null
          ? null
          : [
              _LuxuryAppBarIconButton(
                tooltip: 'Edit',
                icon: Icons.edit_outlined,
                onPressed: () => Get.toNamed(Routes.itemForm, arguments: item),
              ),
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _LuxuryAppBarIconButton(
                  tooltip: 'Hapus Barang',
                  icon: Icons.delete_outline_rounded,
                  accentColor: _DetailColors.roseText,
                  onPressed: isSubmitting
                      ? null
                      : () => _confirmDelete(context, item),
                ),
              ),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final arg = Get.arguments;
    if (arg is! ItemModel) {
      return Theme(
        data: _buildLuxuryDarkTheme(context),
        child: Scaffold(
          backgroundColor: _DetailColors.bgPrimary,
          appBar: _buildAppBar(context: context),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _LuxuryGlassCard(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _DetailColors.goldPrimary.withValues(
                          alpha: 0.12,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _DetailColors.goldPrimary.withValues(
                            alpha: 0.32,
                          ),
                        ),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: _DetailColors.goldHighlight,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Data barang tidak ditemukan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _DetailColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _LuxurySecondaryActionButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Kembali ke Daftar Barang',
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Theme(
      data: _buildLuxuryDarkTheme(context),
      child: Obx(() {
        final item = _controller.findById(arg.id) ?? arg;
        final isSubmitting = _controller.isSubmitting.value;

        return Scaffold(
          backgroundColor: _DetailColors.bgPrimary,
          appBar: _buildAppBar(
            context: context,
            item: item,
            isSubmitting: isSubmitting,
          ),
          body: Stack(
            children: [
              // Subtle luxury radial gold ambient glow
              Positioned(
                top: -120,
                right: -90,
                child: IgnorePointer(
                  child: Container(
                    width: 380,
                    height: 380,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _DetailColors.goldPrimary.withValues(alpha: 0.09),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -140,
                left: -100,
                child: IgnorePointer(
                  child: Container(
                    width: 340,
                    height: 340,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _DetailColors.goldDeep.withValues(alpha: 0.07),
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
                  final isDesktop = w >= 980;
                  final hPad = w >= 1280 ? 32.0 : (w >= 720 ? 24.0 : 16.0);

                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: hPad,
                      vertical: 22,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1360),
                        child: isDesktop
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      children: [
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 40,
                                          ),
                                          child: _HeroPhotoCard(item: item),
                                        ),
                                        const SizedBox(height: 18),
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 110,
                                          ),
                                          child: _ActionButtonsCard(
                                            item: item,
                                            isSubmitting: isSubmitting,
                                            onEdit: () => Get.toNamed(
                                              Routes.itemForm,
                                              arguments: item,
                                            ),
                                            onDelete: () =>
                                                _confirmDelete(context, item),
                                            onStockIn: () => Get.toNamed(
                                              Routes.stockTransaction,
                                              arguments: {
                                                'initialType':
                                                    StockTransactionType.inType,
                                                'item': item,
                                              },
                                            ),
                                            onStockOut: () => Get.toNamed(
                                              Routes.stockTransaction,
                                              arguments: {
                                                'initialType':
                                                    StockTransactionType
                                                        .outType,
                                                'item': item,
                                              },
                                            ),
                                            onBackToList: () => Get.back(),
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 170,
                                          ),
                                          child: _GpsLocationCard(item: item),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  Expanded(
                                    flex: 7,
                                    child: Column(
                                      children: [
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 70,
                                          ),
                                          child: _MainInfoCard(item: item),
                                        ),
                                        const SizedBox(height: 18),
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 130,
                                          ),
                                          child: _StockOverviewCard(item: item),
                                        ),
                                        if (Get.isRegistered<
                                            StockTransactionController>()) ...[
                                          const SizedBox(height: 18),
                                          SaasEntrance(
                                            delay: const Duration(
                                              milliseconds: 190,
                                            ),
                                            child: _ItemMutationHistoryCard(
                                              itemId: item.id,
                                              unit: item.unit,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  SaasEntrance(
                                    delay: const Duration(milliseconds: 30),
                                    child: _HeroPhotoCard(item: item),
                                  ),
                                  const SizedBox(height: 16),
                                  SaasEntrance(
                                    delay: const Duration(milliseconds: 80),
                                    child: _MainInfoCard(item: item),
                                  ),
                                  const SizedBox(height: 16),
                                  SaasEntrance(
                                    delay: const Duration(milliseconds: 120),
                                    child: _StockOverviewCard(item: item),
                                  ),
                                  const SizedBox(height: 16),
                                  SaasEntrance(
                                    delay: const Duration(milliseconds: 160),
                                    child: _ActionButtonsCard(
                                      item: item,
                                      isSubmitting: isSubmitting,
                                      onEdit: () => Get.toNamed(
                                        Routes.itemForm,
                                        arguments: item,
                                      ),
                                      onDelete: () =>
                                          _confirmDelete(context, item),
                                      onStockIn: () => Get.toNamed(
                                        Routes.stockTransaction,
                                        arguments: {
                                          'initialType':
                                              StockTransactionType.inType,
                                          'item': item,
                                        },
                                      ),
                                      onStockOut: () => Get.toNamed(
                                        Routes.stockTransaction,
                                        arguments: {
                                          'initialType':
                                              StockTransactionType.outType,
                                          'item': item,
                                        },
                                      ),
                                      onBackToList: () => Get.back(),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  SaasEntrance(
                                    delay: const Duration(milliseconds: 200),
                                    child: _GpsLocationCard(item: item),
                                  ),
                                  if (Get.isRegistered<
                                      StockTransactionController>()) ...[
                                    const SizedBox(height: 16),
                                    SaasEntrance(
                                      delay: const Duration(milliseconds: 240),
                                      child: _ItemMutationHistoryCard(
                                        itemId: item.id,
                                        unit: item.unit,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _HeroPhotoCard extends StatelessWidget {
  const _HeroPhotoCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final isOut = item.stock <= 0;
    final isLow = item.isLowStock;

    final statusColor = isOut
        ? _DetailColors.roseCritical
        : (isLow ? _DetailColors.amberLow : _DetailColors.emeraldSafe);
    final statusTextColor = isOut
        ? _DetailColors.roseText
        : (isLow ? _DetailColors.amberText : _DetailColors.emeraldText);
    final statusLabel = isOut
        ? 'Stok Habis'
        : (isLow ? 'Stok Menipis' : 'Stok Aman');

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.photo_library_outlined,
                color: _DetailColors.goldHighlight,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Visual Produk Gudang',
                  style: TextStyle(
                    color: _DetailColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.42),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusTextColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusTextColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Stack(
            children: [
              ItemImageBox(
                imageUrl: item.imageUrl,
                localImagePath: item.localImagePath,
                height: 270,
                width: double.infinity,
                borderRadius: 16,
                placeholderIconSize: 58,
                emptyLabel: 'Belum ada foto barang',
                backgroundColor: _DetailColors.cardInner,
                borderColor: _DetailColors.goldPrimary.withValues(alpha: 0.25),
                placeholderIconColor: _DetailColors.goldPrimary.withValues(
                  alpha: 0.65,
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _DetailColors.bgPrimary.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _DetailColors.goldPrimary.withValues(alpha: 0.36),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.qr_code_2_rounded,
                        size: 14,
                        color: _DetailColors.goldHighlight,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.sku,
                        style: const TextStyle(
                          color: _DetailColors.goldHighlight,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MainInfoCard extends StatelessWidget {
  const _MainInfoCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final isOut = item.stock <= 0;
    final isLow = item.isLowStock;

    final statusColor = isOut
        ? _DetailColors.roseCritical
        : (isLow ? _DetailColors.amberLow : _DetailColors.emeraldSafe);
    final statusTextColor = isOut
        ? _DetailColors.roseText
        : (isLow ? _DetailColors.amberText : _DetailColors.emeraldText);
    final statusLabel = isOut
        ? 'Stok Habis'
        : (isLow ? 'Stok Menipis' : 'Stok Aman');

    final rackValue =
        (item.rackLocation != null && item.rackLocation!.trim().isNotEmpty)
        ? item.rackLocation!.trim()
        : 'Belum ditentukan';
    final categoryValue =
        (item.categoryName != null && item.categoryName!.trim().isNotEmpty)
        ? item.categoryName!.trim()
        : 'Tanpa Kategori';

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _DetailColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.34),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.category_outlined,
                      size: 13,
                      color: _DetailColors.goldHighlight,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      categoryValue,
                      style: const TextStyle(
                        color: _DetailColors.goldHighlight,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusTextColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _DetailColors.cardInner,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  item.isActive ? 'Status: Aktif' : 'Status: Nonaktif',
                  style: const TextStyle(
                    color: _DetailColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.name,
            style: const TextStyle(
              color: _DetailColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _DetailColors.goldPrimary.withValues(alpha: 0.35),
                  _DetailColors.goldPrimary.withValues(alpha: 0.05),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final twoCols = c.maxWidth >= 520;
              final specs = [
                _SpecTileData(
                  icon: Icons.qr_code_rounded,
                  label: 'SKU / Kode Barang',
                  value: item.sku,
                ),
                _SpecTileData(
                  icon: Icons.folder_outlined,
                  label: 'Kategori Barang',
                  value: categoryValue,
                ),
                _SpecTileData(
                  icon: Icons.straighten_rounded,
                  label: 'Satuan Barang',
                  value: item.unit,
                ),
                _SpecTileData(
                  icon: Icons.shelves,
                  label: 'Lokasi Rak Penyimpanan',
                  value: rackValue,
                ),
                if (item.updatedAt != null)
                  _SpecTileData(
                    icon: Icons.schedule_rounded,
                    label: 'Terakhir Diperbarui',
                    value: DateFormat(
                      'dd MMM yyyy, HH:mm',
                    ).format(item.updatedAt!.toLocal()),
                  ),
              ];

              if (!twoCols) {
                return Column(
                  children: [
                    for (int i = 0; i < specs.length; i++) ...[
                      _SpecTile(data: specs[i]),
                      if (i < specs.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              }

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: specs
                    .map(
                      (s) => SizedBox(
                        width: (c.maxWidth - 12) / 2,
                        child: _SpecTile(data: s),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StockOverviewCard extends StatelessWidget {
  const _StockOverviewCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    int totalIn = 0;
    int totalOut = 0;
    if (Get.isRegistered<StockTransactionController>()) {
      final txs = Get.find<StockTransactionController>().transactionsForItem(
        item.id,
      );
      for (final tx in txs) {
        if (tx.isStockIn) {
          totalIn += tx.jumlah;
        } else {
          totalOut += tx.jumlah;
        }
      }
    }

    final isOut = item.stock <= 0;
    final isLow = item.isLowStock;

    final conditionColor = isOut
        ? _DetailColors.roseCritical
        : (isLow ? _DetailColors.amberLow : _DetailColors.emeraldSafe);
    final conditionTextColor = isOut
        ? _DetailColors.roseText
        : (isLow ? _DetailColors.amberText : _DetailColors.emeraldText);
    final conditionTitle = isOut
        ? 'Kritis • Stok Habis'
        : (isLow ? 'Peringatan • Stok Menipis' : 'Optimal • Stok Aman');

    final double ratio;
    if (item.minStock <= 0) {
      ratio = item.stock > 0 ? 1.0 : 0.0;
    } else {
      final referenceCap = math.max(item.minStock * 2, 1);
      ratio = (item.stock / referenceCap).clamp(0.0, 1.0);
    }

    final diffVsMin = item.stock - item.minStock;
    final conditionSubtitle = isOut
        ? 'Segera lakukan transaksi stok masuk agar operasional tidak terhambat.'
        : (isLow
              ? 'Selisih ${diffVsMin.abs()} ${item.unit} di batas minimum (${item.minStock} ${item.unit}).'
              : 'Surplus $diffVsMin ${item.unit} di atas batas minimum (${item.minStock} ${item.unit}).');

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _DetailColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.analytics_outlined,
                  color: _DetailColors.goldHighlight,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi & Analisis Stok',
                      style: TextStyle(
                        color: _DetailColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pemantauan ketersediaan, batas minimum, dan total mutasi',
                      style: TextStyle(
                        color: _DetailColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, c) {
              final twoCols = c.maxWidth >= 520;
              final tiles = [
                _StockMetricBox(
                  label: 'Total Stok Tersedia',
                  value: '${item.stock} ${item.unit}',
                  icon: Icons.inventory_rounded,
                  accent: conditionTextColor,
                ),
                _StockMetricBox(
                  label: 'Stok Minimum',
                  value: '${item.minStock} ${item.unit}',
                  icon: Icons.shield_outlined,
                  accent: _DetailColors.goldHighlight,
                ),
                _StockMetricBox(
                  label: 'Total Barang Masuk',
                  value: '$totalIn ${item.unit}',
                  icon: Icons.south_west_rounded,
                  accent: _DetailColors.emeraldText,
                ),
                _StockMetricBox(
                  label: 'Total Barang Keluar',
                  value: '$totalOut ${item.unit}',
                  icon: Icons.north_east_rounded,
                  accent: _DetailColors.roseText,
                ),
              ];

              if (!twoCols) {
                return Column(
                  children: [
                    for (int i = 0; i < tiles.length; i++) ...[
                      tiles[i],
                      if (i < tiles.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              }

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: tiles
                    .map(
                      (tile) => SizedBox(
                        width: (c.maxWidth - 12) / 2,
                        child: tile,
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _DetailColors.cardInner,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: conditionColor.withValues(alpha: 0.34),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isOut
                          ? Icons.error_outline_rounded
                          : (isLow
                                ? Icons.warning_amber_rounded
                                : Icons.verified_outlined),
                      size: 18,
                      color: conditionTextColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        conditionTitle,
                        style: TextStyle(
                          color: conditionTextColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      '${(ratio * 100).round()}% Kapasitas Ideal',
                      style: const TextStyle(
                        color: _DetailColors.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 9,
                    width: double.infinity,
                    color: _DetailColors.cardBg,
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      widthFactor: ratio,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              conditionColor.withValues(alpha: 0.78),
                              conditionTextColor,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  conditionSubtitle,
                  style: const TextStyle(
                    color: _DetailColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GpsLocationCard extends StatelessWidget {
  const _GpsLocationCard({required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final address = item.resolvedLocationSummary;
    final hasCoords = item.hasCoordinates;

    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _DetailColors.goldPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: _DetailColors.goldHighlight,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Lokasi GPS',
                      style: TextStyle(
                        color: _DetailColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Koordinat dan alamat penyimpanan aktual',
                      style: TextStyle(
                        color: _DetailColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasCoords && address == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _DetailColors.cardInner,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _DetailColors.goldPrimary.withValues(alpha: 0.16),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.location_off_outlined,
                    size: 18,
                    color: _DetailColors.textSecondary,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Koordinat GPS belum disimpan untuk barang ini. Gunakan menu Edit untuk menambahkan lokasi GPS.',
                      style: TextStyle(
                        color: _DetailColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (address != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _DetailColors.cardInner,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alamat Lokasi',
                      style: TextStyle(
                        color: _DetailColors.goldHighlight,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      address,
                      style: const TextStyle(
                        color: _DetailColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            if (hasCoords) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _CoordBadge(
                      label: 'Latitude',
                      value: item.latitude!.toStringAsFixed(6),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CoordBadge(
                      label: 'Longitude',
                      value: item.longitude!.toStringAsFixed(6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: _LuxurySecondaryActionButton(
                  icon: Icons.map_outlined,
                  label: 'Lihat Lokasi di Peta',
                  accentColor: _DetailColors.goldHighlight,
                  onPressed: () {
                    final uri = LocationService.buildOpenStreetMapUri(
                      item.latitude!,
                      item.longitude!,
                    );
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ActionButtonsCard extends StatelessWidget {
  const _ActionButtonsCard({
    required this.item,
    required this.isSubmitting,
    required this.onEdit,
    required this.onDelete,
    required this.onStockIn,
    required this.onStockOut,
    required this.onBackToList,
  });

  final ItemModel item;
  final bool isSubmitting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onStockIn;
  final VoidCallback onStockOut;
  final VoidCallback onBackToList;

  @override
  Widget build(BuildContext context) {
    return _LuxuryGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.tune_rounded,
                color: _DetailColors.goldHighlight,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                'Aksi Pengelolaan Barang',
                style: TextStyle(
                  color: _DetailColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _GoldGradientButton(
            onPressed: onEdit,
            icon: Icons.edit_outlined,
            label: 'Edit Barang',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LuxurySecondaryActionButton(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Tambah Stok',
                  accentColor: _DetailColors.emeraldText,
                  borderTint: _DetailColors.emeraldSafe.withValues(alpha: 0.42),
                  onPressed: onStockIn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LuxurySecondaryActionButton(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Kurangi Stok',
                  accentColor: _DetailColors.amberText,
                  borderTint: _DetailColors.amberLow.withValues(alpha: 0.42),
                  onPressed: onStockOut,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LuxurySecondaryActionButton(
                  icon: Icons.delete_outline_rounded,
                  label: 'Hapus Barang',
                  accentColor: _DetailColors.roseText,
                  borderTint: _DetailColors.roseCritical.withValues(
                    alpha: 0.38,
                  ),
                  onPressed: isSubmitting ? null : onDelete,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _LuxurySecondaryActionButton(
                  icon: Icons.arrow_back_rounded,
                  label: 'Kembali ke Daftar',
                  onPressed: onBackToList,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemMutationHistoryCard extends StatelessWidget {
  const _ItemMutationHistoryCard({required this.itemId, required this.unit});

  final String itemId;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final txController = Get.find<StockTransactionController>();

    return Obx(() {
      final list = txController.transactionsForItem(itemId).take(10).toList();
      return _LuxuryGlassCard(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: _DetailColors.goldPrimary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    color: _DetailColors.goldHighlight,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Riwayat Aktivitas Barang',
                        style: TextStyle(
                          color: _DetailColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Timeline 10 mutasi stok masuk & keluar terakhir',
                        style: TextStyle(
                          color: _DetailColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: _DetailColors.goldHighlight,
                  ),
                  onPressed: () => Get.toNamed(Routes.transactionHistory),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text(
                    'Lihat Semua',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (list.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _DetailColors.cardInner,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _DetailColors.goldPrimary.withValues(alpha: 0.16),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.timeline_rounded,
                      color: _DetailColors.textSecondary,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Belum ada riwayat mutasi stok untuk barang ini.',
                        style: TextStyle(
                          color: _DetailColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  for (int i = 0; i < list.length; i++)
                    _TimelineTxRow(
                      tx: list[i],
                      unit: unit,
                      isLast: i == list.length - 1,
                    ),
                ],
              ),
          ],
        ),
      );
    });
  }
}

class _TimelineTxRow extends StatelessWidget {
  const _TimelineTxRow({
    required this.tx,
    required this.unit,
    required this.isLast,
  });

  final StockTransactionModel tx;
  final String unit;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final isIn = tx.isStockIn;
    final accent = isIn ? _DetailColors.emeraldSafe : _DetailColors.roseCritical;
    final textAccent = isIn
        ? _DetailColors.emeraldText
        : _DetailColors.roseText;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Icon(
                    isIn
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    size: 15,
                    color: textAccent,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: _DetailColors.goldPrimary.withValues(alpha: 0.22),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _DetailColors.cardInner,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _DetailColors.goldPrimary.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${isIn ? '+' : '-'}${tx.jumlah} $unit',
                          style: TextStyle(
                            color: textAccent,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.36),
                          ),
                        ),
                        child: Text(
                          isIn ? 'Stok Masuk (${tx.tipe.code})' : 'Stok Keluar (${tx.tipe.code})',
                          style: TextStyle(
                            color: textAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 13,
                        color: _DetailColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          DateFormat(
                            'dd MMM yyyy, HH:mm',
                          ).format(tx.tanggal.toLocal()),
                          style: const TextStyle(
                            color: _DetailColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (!tx.synced)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: _DetailColors.amberLow.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _DetailColors.amberLow.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Belum Sync',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: _DetailColors.amberText,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (tx.catatan != null && tx.catatan!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      tx.catatan!,
                      style: const TextStyle(
                        color: _DetailColors.textPrimary,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecTileData {
  const _SpecTileData({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({required this.data});

  final _SpecTileData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _DetailColors.cardInner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _DetailColors.goldPrimary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _DetailColors.goldPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              data.icon,
              size: 16,
              color: _DetailColors.goldHighlight,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.label,
                  style: const TextStyle(
                    color: _DetailColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _DetailColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StockMetricBox extends StatelessWidget {
  const _StockMetricBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _DetailColors.cardInner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _DetailColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoordBadge extends StatelessWidget {
  const _CoordBadge({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _DetailColors.cardInner,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _DetailColors.goldPrimary.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _DetailColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: _DetailColors.goldHighlight,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LuxuryGlassCard extends StatelessWidget {
  const _LuxuryGlassCard({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _DetailColors.cardBg.withValues(alpha: 0.96),
            _DetailColors.bgSecondary.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _DetailColors.goldPrimary.withValues(alpha: 0.24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: _DetailColors.goldPrimary.withValues(alpha: 0.05),
            blurRadius: 18,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _GoldGradientButton extends StatefulWidget {
  const _GoldGradientButton({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  State<_GoldGradientButton> createState() => _GoldGradientButtonState();
}

class _GoldGradientButtonState extends State<_GoldGradientButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.01 : 1.0,
        duration: const Duration(milliseconds: 160),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: _DetailColors.goldGradient,
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: _DetailColors.goldPrimary.withValues(
                  alpha: _hovered ? 0.38 : 0.24,
                ),
                blurRadius: _hovered ? 18 : 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: widget.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.icon,
                      size: 19,
                      color: _DetailColors.bgPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: _DetailColors.bgPrimary,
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

class _LuxurySecondaryActionButton extends StatefulWidget {
  const _LuxurySecondaryActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accentColor = _DetailColors.textPrimary,
    this.borderTint,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color accentColor;
  final Color? borderTint;

  @override
  State<_LuxurySecondaryActionButton> createState() =>
      _LuxurySecondaryActionButtonState();
}

class _LuxurySecondaryActionButtonState
    extends State<_LuxurySecondaryActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final borderColor = !enabled
        ? _DetailColors.textSecondary.withValues(alpha: 0.16)
        : (_hovered
              ? _DetailColors.goldHighlight.withValues(alpha: 0.65)
              : (widget.borderTint ??
                    _DetailColors.goldPrimary.withValues(alpha: 0.28)));

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) {
        if (enabled) setState(() => _hovered = true);
      },
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: _hovered
              ? _DetailColors.cardBg
              : _DetailColors.cardInner.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.icon,
                    size: 16,
                    color: enabled
                        ? widget.accentColor
                        : _DetailColors.textSecondary.withValues(alpha: 0.45),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: enabled
                            ? widget.accentColor
                            : _DetailColors.textSecondary.withValues(
                                alpha: 0.45,
                              ),
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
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

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.accentColor = _DetailColors.goldHighlight,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color accentColor;

  @override
  State<_LuxuryAppBarIconButton> createState() =>
      _LuxuryAppBarIconButtonState();
}

class _LuxuryAppBarIconButtonState extends State<_LuxuryAppBarIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _hovered
                    ? widget.accentColor.withValues(alpha: 0.14)
                    : _DetailColors.cardBg.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: _hovered
                      ? widget.accentColor.withValues(alpha: 0.52)
                      : _DetailColors.goldPrimary.withValues(alpha: 0.24),
                ),
              ),
              child: Icon(
                widget.icon,
                size: 19,
                color: enabled
                    ? widget.accentColor
                    : _DetailColors.textSecondary.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

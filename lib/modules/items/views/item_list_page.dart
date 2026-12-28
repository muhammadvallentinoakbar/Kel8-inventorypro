import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/inventory_navigation_sidebar.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';
import '../controllers/item_controller.dart';

/// Palet warna Premium Dark Luxury Black & Gold untuk halaman Daftar Barang.
class _ListColors {
  _ListColors._();

  static const Color bgPrimary = Color(0xFF080809);
  static const Color sidebarBg = Color(0xFF0C0C0E);
  static const Color bgSecondary = Color(0xFF121215);
  static const Color cardBg = Color(0xFF16161A);
  static const Color cardInner = Color(0xFF101013);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFF3CE68);
  static const Color goldDeep = Color(0xFF9E7718);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA1A1AA);

  static const Color emeraldSafe = Color(0xFF22C55E);
  static const Color emeraldText = Color(0xFF4ADE80);
  static const Color amberLow = Color(0xFFF59E0B);
  static const Color amberText = Color(0xFFFBBF24);
  static const Color roseCritical = Color(0xFFEF4444);
  static const Color roseText = Color(0xFFFCA5A5);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF3CE68), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );
}

enum _ItemSortOption {
  defaultOrder('Urutan Default'),
  nameAsc('Nama (A–Z)'),
  nameDesc('Nama (Z–A)'),
  stockDesc('Stok Terbanyak'),
  stockAsc('Stok Tersedikit');

  const _ItemSortOption(this.label);
  final String label;
}

/// Halaman Daftar Barang bertema **Premium Dark Luxury Black & Gold** yang
/// konsisten dengan Dashboard, dilengkapi sidebar navigasi responsif, 4 kartu
/// statistik interaktif, search bar luas, multi-filter & sorting, tabel modern
/// desktop, kartu responsif mobile/tablet, aksi CRUD, dan pagination elegan.
class ItemListPage extends StatefulWidget {
  const ItemListPage({super.key});

  @override
  State<ItemListPage> createState() => _ItemListPageState();
}

class _ItemListPageState extends State<ItemListPage> {
  final TextEditingController _searchController = TextEditingController();

  String? _selectedRackFilter;
  bool _onlyOutOfStock = false;
  _ItemSortOption _sortOption = _ItemSortOption.defaultOrder;
  int _currentPage = 1;
  int _rowsPerPage = 10;

  ItemController get _controller => Get.find<ItemController>();
  AuthController? get _authController => Get.isRegistered<AuthController>()
      ? Get.find<AuthController>()
      : null;
  NotificationController? get _notificationController =>
      Get.isRegistered<NotificationController>()
      ? Get.find<NotificationController>()
      : null;
  SyncController? get _syncController => Get.isRegistered<SyncController>()
      ? Get.find<SyncController>()
      : null;

  @override
  void initState() {
    super.initState();
    _searchController.text = _controller.searchQuery.value;
    if (_controller.items.isEmpty && !_controller.isLoading.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.loadInitialData();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _ListColors.bgPrimary,
      canvasColor: _ListColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _ListColors.goldPrimary,
        onPrimary: _ListColors.bgPrimary,
        secondary: _ListColors.goldHighlight,
        surface: _ListColors.cardBg,
        onSurface: _ListColors.textPrimary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _ListColors.goldHighlight,
        selectionColor: _ListColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: _ListColors.goldHighlight,
      ),
    );
  }

  List<String> _availableRacks(List<ItemModel> allItems) {
    final racks = <String>{};
    for (final item in allItems) {
      final rack = item.rackLocation?.trim();
      if (rack != null && rack.isNotEmpty) {
        racks.add(rack);
      }
    }
    final list = racks.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  List<ItemModel> _applyViewFiltersAndSort(List<ItemModel> baseFiltered) {
    final list = baseFiltered.where((item) {
      if (_onlyOutOfStock && item.stock > 0) {
        return false;
      }
      if (_selectedRackFilter != null &&
          _selectedRackFilter!.isNotEmpty &&
          (item.rackLocation?.trim() ?? '') != _selectedRackFilter) {
        return false;
      }
      return true;
    }).toList();

    switch (_sortOption) {
      case _ItemSortOption.defaultOrder:
        break;
      case _ItemSortOption.nameAsc:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case _ItemSortOption.nameDesc:
        list.sort(
          (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        );
      case _ItemSortOption.stockDesc:
        list.sort((a, b) => b.stock.compareTo(a.stock));
      case _ItemSortOption.stockAsc:
        list.sort((a, b) => a.stock.compareTo(b.stock));
    }

    return list;
  }

  void _resetAllFilters() {
    _searchController.clear();
    _controller.searchQuery.value = '';
    _controller.selectedCategoryId.value = null;
    _controller.stockStatusFilter.value = ItemStockStatusFilter.all;
    setState(() {
      _selectedRackFilter = null;
      _onlyOutOfStock = false;
      _sortOption = _ItemSortOption.defaultOrder;
      _currentPage = 1;
    });
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = _authController;
    if (auth == null) return;

    final shouldLogout = await Get.dialog<bool>(
      Theme(
        data: _buildLuxuryDarkTheme(context),
        child: AlertDialog(
          backgroundColor: _ListColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _ListColors.goldPrimary.withValues(alpha: 0.28),
            ),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.logout_rounded,
                color: _ListColors.goldHighlight,
                size: 22,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Konfirmasi Logout',
                  style: TextStyle(
                    color: _ListColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari InventoryPro?',
            style: TextStyle(color: _ListColors.textSecondary, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              style: TextButton.styleFrom(
                foregroundColor: _ListColors.textSecondary,
              ),
              child: const Text('Batal'),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: _ListColors.goldGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: _ListColors.bgPrimary,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: () => Get.back(result: true),
                child: const Text(
                  'Logout',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (shouldLogout == true) {
      await auth.logout();
    }
  }

  Future<void> _confirmDelete(BuildContext context, ItemModel item) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: _ListColors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: _ListColors.goldPrimary.withValues(alpha: 0.28),
          ),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: _ListColors.roseText,
              size: 24,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Konfirmasi Hapus Barang',
                style: TextStyle(
                  color: _ListColors.textPrimary,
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
            color: _ListColors.textSecondary,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: _ListColors.textSecondary,
              side: BorderSide(
                color: _ListColors.goldPrimary.withValues(alpha: 0.28),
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
              backgroundColor: _ListColors.roseCritical,
              foregroundColor: _ListColors.textPrimary,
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
      await _controller.deleteItem(item);
    }
  }

  Widget _buildSidebar({required bool isDrawer}) {
    return Obx(
      () => InventoryNavigationSidebar(
        activeRoute: Routes.items,
        isDrawer: isDrawer,
        displayName: _authController?.displayName ?? 'Pengguna',
        userEmail: _authController?.userEmail ?? '-',
        lowStockCount: _controller.lowStockCount,
        unreadCount:
            _notificationController?.unreadCount ?? _controller.lowStockCount,
        pendingSyncCount: _syncController?.pendingCount.value ?? 0,
        isOnline: _syncController?.isOnline.value ?? true,
        onLogout: _authController != null
            ? () => _confirmLogout(context)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, viewport) {
        final screenWidth = viewport.maxWidth.isFinite
            ? viewport.maxWidth
            : MediaQuery.sizeOf(context).width;
        final showPermanentSidebar = screenWidth >= 1080;
        final canPop = Navigator.of(context).canPop();

        return Theme(
          data: _buildLuxuryDarkTheme(context),
          child: Scaffold(
            backgroundColor: _ListColors.bgPrimary,
            drawer: showPermanentSidebar
                ? null
                : Drawer(
                    width: 276,
                    backgroundColor: _ListColors.sidebarBg,
                    surfaceTintColor: Colors.transparent,
                    child: SafeArea(child: _buildSidebar(isDrawer: true)),
                  ),
            appBar: AppBar(
              backgroundColor: _ListColors.sidebarBg,
              foregroundColor: _ListColors.textPrimary,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              toolbarHeight: 64,
              automaticallyImplyLeading: false,
              titleSpacing: showPermanentSidebar ? 22 : 8,
              leadingWidth: showPermanentSidebar
                  ? (canPop ? 56 : 0)
                  : (canPop ? 108 : 56),
              leading: showPermanentSidebar
                  ? (canPop
                        ? _LuxuryAppBarIconButton(
                            tooltip: 'Kembali',
                            icon: Icons.arrow_back_rounded,
                            onPressed: () => Get.back(),
                          )
                        : null)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Builder(
                          builder: (drawerContext) => _LuxuryAppBarIconButton(
                            key: const ValueKey('items_drawer_button'),
                            tooltip: 'Menu Navigasi',
                            icon: Icons.menu_rounded,
                            onPressed: () =>
                                Scaffold.of(drawerContext).openDrawer(),
                          ),
                        ),
                        if (canPop)
                          _LuxuryAppBarIconButton(
                            tooltip: 'Kembali',
                            icon: Icons.arrow_back_rounded,
                            onPressed: () => Get.back(),
                          ),
                      ],
                    ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(
                  height: 1,
                  color: _ListColors.goldPrimary.withValues(alpha: 0.16),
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
                          _ListColors.goldHighlight,
                          _ListColors.goldPrimary,
                          _ListColors.goldDeep,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _ListColors.goldHighlight.withValues(alpha: 0.45),
                        width: 0.8,
                      ),
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      size: 19,
                      color: _ListColors.bgPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Daftar Barang',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16.5,
                            color: _ListColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (screenWidth >= 520)
                          const Text(
                            'Manajemen Katalog & Stok InventoryPro',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _ListColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                Obx(() {
                  final isBusy = _controller.isLoading.value;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _LuxuryAppBarIconButton(
                      tooltip: 'Muat Ulang',
                      icon: Icons.refresh_rounded,
                      isLoading: isBusy,
                      onPressed: isBusy ? null : _controller.loadInitialData,
                    ),
                  );
                }),
              ],
            ),
            floatingActionButton: showPermanentSidebar
                ? null
                : _GoldGradientFab(
                    onPressed: () => Get.toNamed(Routes.itemForm),
                    icon: Icons.add_rounded,
                    label: 'Tambah Barang',
                  ),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showPermanentSidebar)
                  Container(
                    key: const ValueKey('items_desktop_sidebar'),
                    width: 256,
                    decoration: BoxDecoration(
                      color: _ListColors.sidebarBg,
                      border: Border(
                        right: BorderSide(
                          color: _ListColors.goldPrimary.withValues(
                            alpha: 0.14,
                          ),
                        ),
                      ),
                    ),
                    child: _buildSidebar(isDrawer: false),
                  ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned(
                        top: -140,
                        right: -120,
                        child: IgnorePointer(
                          child: Container(
                            width: 320,
                            height: 320,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  _ListColors.goldPrimary.withValues(
                                    alpha: 0.045,
                                  ),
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
                          final isDesktopTable = w >= 880;
                          final hPad = w >= 1140
                              ? 28.0
                              : (w >= 640 ? 22.0 : 16.0);

                          return RefreshIndicator(
                            color: _ListColors.goldHighlight,
                            backgroundColor: _ListColors.cardBg,
                            onRefresh: _controller.loadInitialData,
                            child: Obx(() {
                              final allItems = _controller.items;
                              final isLoadingInitial =
                                  _controller.isLoading.value &&
                                  allItems.isEmpty;
                              final isSubmitting = _controller.isSubmitting.value;

                              final total = _controller.totalProducts;
                              final low = _controller.lowStockCount;
                              final safe = (total - low).clamp(0, total);
                              final critical = allItems
                                  .where((i) => i.stock <= 0)
                                  .length;

                              final racks = _availableRacks(allItems);
                              if (_selectedRackFilter != null &&
                                  !racks.contains(_selectedRackFilter)) {
                                _selectedRackFilter = null;
                              }

                              final filtered = _applyViewFiltersAndSort(
                                _controller.filteredItems,
                              );

                              final safeRowsPerPage =
                                  _rowsPerPage > 0 ? _rowsPerPage : 10;
                              final totalPages = math.max(
                                1,
                                (filtered.length / safeRowsPerPage).ceil(),
                              );
                              final effectivePage = _currentPage > 0
                                  ? _currentPage.clamp(1, totalPages)
                                  : 1;
                              final startIdx =
                                  (effectivePage - 1) * safeRowsPerPage;
                              final endIdx = math.min(
                                startIdx + safeRowsPerPage,
                                filtered.length,
                              );
                              final pagedItems = filtered.isEmpty
                                  ? const <ItemModel>[]
                                  : filtered.sublist(startIdx, endIdx);

                              final hasFilter =
                                  _controller.searchQuery.value
                                      .trim()
                                      .isNotEmpty ||
                                  _controller.selectedCategoryId.value !=
                                      null ||
                                  _controller.stockStatusFilter.value !=
                                      ItemStockStatusFilter.all ||
                                  _selectedRackFilter != null ||
                                  _onlyOutOfStock ||
                                  _sortOption != _ItemSortOption.defaultOrder;

                              return SingleChildScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  hPad,
                                  20,
                                  hPad,
                                  showPermanentSidebar ? 32 : 96,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1640,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        SaasEntrance(
                                          child: _CatalogHeaderBanner(
                                            totalCount: total,
                                            onNavigateDashboard: () =>
                                                Get.offAllNamed(
                                                  Routes.dashboard,
                                                ),
                                            onAddItem: () =>
                                                Get.toNamed(Routes.itemForm),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 45,
                                          ),
                                          child: _InventorySummaryStatGrid(
                                            maxWidth: w,
                                            total: total,
                                            safe: safe,
                                            low: low,
                                            critical: critical,
                                            selectedStatus: _controller
                                                .stockStatusFilter
                                                .value,
                                            onlyOutOfStock: _onlyOutOfStock,
                                            onSelectTotal: () {
                                              _controller
                                                      .stockStatusFilter
                                                      .value =
                                                  ItemStockStatusFilter.all;
                                              setState(() {
                                                _onlyOutOfStock = false;
                                                _currentPage = 1;
                                              });
                                            },
                                            onSelectSafe: () {
                                              _controller
                                                      .stockStatusFilter
                                                      .value =
                                                  ItemStockStatusFilter.safe;
                                              setState(() {
                                                _onlyOutOfStock = false;
                                                _currentPage = 1;
                                              });
                                            },
                                            onSelectLow: () {
                                              _controller
                                                      .stockStatusFilter
                                                      .value =
                                                  ItemStockStatusFilter.low;
                                              setState(() {
                                                _onlyOutOfStock = false;
                                                _currentPage = 1;
                                              });
                                            },
                                            onSelectCritical: () {
                                              _controller
                                                      .stockStatusFilter
                                                      .value =
                                                  ItemStockStatusFilter.low;
                                              setState(() {
                                                _onlyOutOfStock = true;
                                                _currentPage = 1;
                                              });
                                            },
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        SaasEntrance(
                                          delay: const Duration(
                                            milliseconds: 80,
                                          ),
                                          child: _FilterControlPanel(
                                            searchController:
                                                _searchController,
                                            controller: _controller,
                                            isWide: w >= 860,
                                            racks: racks,
                                            selectedRack: _selectedRackFilter,
                                            onlyOutOfStock: _onlyOutOfStock,
                                            sortOption: _sortOption,
                                            hasActiveFilter: hasFilter,
                                            shownCount: filtered.length,
                                            totalCount: total,
                                            onSearchChanged: (value) {
                                              _controller.searchQuery.value =
                                                  value;
                                              setState(() => _currentPage = 1);
                                            },
                                            onSelectCategory: (catId) {
                                              _controller
                                                      .selectedCategoryId
                                                      .value =
                                                  catId;
                                              setState(() => _currentPage = 1);
                                            },
                                            onSelectStatus: (status, outOnly) {
                                              _controller
                                                      .stockStatusFilter
                                                      .value =
                                                  status;
                                              setState(() {
                                                _onlyOutOfStock = outOnly;
                                                _currentPage = 1;
                                              });
                                            },
                                            onSelectRack: (rack) {
                                              setState(() {
                                                _selectedRackFilter = rack;
                                                _currentPage = 1;
                                              });
                                            },
                                            onSelectSort: (sort) {
                                              setState(() {
                                                _sortOption = sort;
                                                _currentPage = 1;
                                              });
                                            },
                                            onResetFilters: _resetAllFilters,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        if (isLoadingInitial)
                                          const _CatalogSkeletonLoader()
                                        else if (filtered.isEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 10,
                                            ),
                                            child: Center(
                                              child: ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                      maxWidth: 480,
                                                    ),
                                                child: SaasEntrance(
                                                  delay: const Duration(
                                                    milliseconds: 90,
                                                  ),
                                                  child: _EmptyCatalogCard(
                                                    hasFilter: hasFilter,
                                                    onResetFilter:
                                                        _resetAllFilters,
                                                    onAddItem: () =>
                                                        Get.toNamed(
                                                          Routes.itemForm,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        else ...[
                                          if (isDesktopTable)
                                            _DesktopItemsTable(
                                              items: pagedItems,
                                              isSubmitting: isSubmitting,
                                              onViewDetail: (item) =>
                                                  Get.toNamed(
                                                    Routes.itemDetail,
                                                    arguments: item,
                                                  ),
                                              onEdit: (item) => Get.toNamed(
                                                Routes.itemForm,
                                                arguments: item,
                                              ),
                                              onDelete: (item) =>
                                                  _confirmDelete(context, item),
                                            )
                                          else
                                            Column(
                                              children: [
                                                for (
                                                  int i = 0;
                                                  i < pagedItems.length;
                                                  i++
                                                ) ...[
                                                  _ItemCard(
                                                    item: pagedItems[i],
                                                    isSubmitting: isSubmitting,
                                                    onTap: () => Get.toNamed(
                                                      Routes.itemDetail,
                                                      arguments: pagedItems[i],
                                                    ),
                                                    onEdit: () => Get.toNamed(
                                                      Routes.itemForm,
                                                      arguments: pagedItems[i],
                                                    ),
                                                    onDelete: () =>
                                                        _confirmDelete(
                                                          context,
                                                          pagedItems[i],
                                                        ),
                                                  ),
                                                  if (i <
                                                      pagedItems.length - 1)
                                                    const SizedBox(height: 12),
                                                ],
                                              ],
                                            ),
                                          const SizedBox(height: 16),
                                          _LuxuryPaginationBar(
                                            currentPage: effectivePage,
                                            totalPages: totalPages,
                                            rowsPerPage: _rowsPerPage,
                                            startIndex: startIdx + 1,
                                            endIndex: endIdx,
                                            totalItems: filtered.length,
                                            onPageChanged: (page) => setState(
                                              () => _currentPage = page,
                                            ),
                                            onRowsPerPageChanged: (size) =>
                                                setState(() {
                                                  _rowsPerPage = size;
                                                  _currentPage = 1;
                                                }),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CatalogHeaderBanner extends StatelessWidget {
  const _CatalogHeaderBanner({
    required this.totalCount,
    required this.onNavigateDashboard,
    required this.onAddItem,
  });

  final int totalCount;
  final VoidCallback onNavigateDashboard;
  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.60, 1.0],
          colors: [
            Color(0xFF0E0E11),
            _ListColors.bgSecondary,
            Color(0xFF1A160D),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.22),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.14,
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
                    _ListColors.bgPrimary.withValues(alpha: 0.90),
                    _ListColors.bgSecondary.withValues(alpha: 0.72),
                    const Color(0xFF1B160C).withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 640;
                final leftContent = Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _ListColors.goldHighlight,
                            _ListColors.goldPrimary,
                            _ListColors.goldDeep,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _ListColors.goldHighlight.withValues(
                            alpha: 0.45,
                          ),
                          width: 0.8,
                        ),
                      ),
                      child: const Icon(
                        Icons.warehouse_rounded,
                        color: _ListColors.bgPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: onNavigateDashboard,
                                child: const Text(
                                  'Dashboard',
                                  style: TextStyle(
                                    color: _ListColors.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Text.rich(
                                TextSpan(
                                  text: '/  ',
                                  style: TextStyle(
                                    color: _ListColors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Daftar Barang',
                                      style: TextStyle(
                                        color: _ListColors.goldHighlight,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              const Text(
                                'Katalog Inventaris Barang',
                                style: TextStyle(
                                  color: _ListColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 19,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              _MiniCountPill(
                                icon: Icons.inventory_2_rounded,
                                label: 'Total: $totalCount',
                                color: _ListColors.goldHighlight,
                                bgColor: const Color(0xFF221B0D),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Kelola seluruh SKU, lokasi rak, kategori, dan kondisi stok secara real-time.',
                            style: TextStyle(
                              color: _ListColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final addButton = _GoldGradientButton(
                  onPressed: onAddItem,
                  icon: Icons.add_rounded,
                  label: 'Tambah Barang',
                );

                if (!wide) {
                  return leftContent;
                }

                return Row(
                  children: [
                    Expanded(child: leftContent),
                    const SizedBox(width: 16),
                    addButton,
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

class _InventorySummaryStatGrid extends StatelessWidget {
  const _InventorySummaryStatGrid({
    required this.maxWidth,
    required this.total,
    required this.safe,
    required this.low,
    required this.critical,
    required this.selectedStatus,
    required this.onlyOutOfStock,
    required this.onSelectTotal,
    required this.onSelectSafe,
    required this.onSelectLow,
    required this.onSelectCritical,
  });

  final double maxWidth;
  final int total;
  final int safe;
  final int low;
  final int critical;
  final ItemStockStatusFilter selectedStatus;
  final bool onlyOutOfStock;
  final VoidCallback onSelectTotal;
  final VoidCallback onSelectSafe;
  final VoidCallback onSelectLow;
  final VoidCallback onSelectCritical;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryStatCard(
        title: 'Total Barang',
        value: '$total',
        subtitle: 'Semua SKU aktif',
        icon: Icons.inventory_2_outlined,
        accent: _ListColors.goldPrimary,
        textAccent: _ListColors.goldHighlight,
        isSelected:
            selectedStatus == ItemStockStatusFilter.all && !onlyOutOfStock,
        onTap: onSelectTotal,
      ),
      _SummaryStatCard(
        title: 'Stok Aman',
        value: '$safe',
        subtitle: 'Di atas batas minimum',
        icon: Icons.verified_outlined,
        accent: _ListColors.emeraldSafe,
        textAccent: _ListColors.emeraldText,
        isSelected:
            selectedStatus == ItemStockStatusFilter.safe && !onlyOutOfStock,
        onTap: onSelectSafe,
      ),
      _SummaryStatCard(
        title: 'Stok Menipis',
        value: '$low',
        subtitle: 'Perlu restock segera',
        icon: Icons.warning_amber_rounded,
        accent: _ListColors.amberLow,
        textAccent: _ListColors.amberText,
        isSelected:
            selectedStatus == ItemStockStatusFilter.low && !onlyOutOfStock,
        onTap: onSelectLow,
      ),
      _SummaryStatCard(
        title: 'Stok Habis',
        value: '$critical',
        subtitle: 'Stok 0 unit tersedia',
        icon: Icons.error_outline_rounded,
        accent: _ListColors.roseCritical,
        textAccent: _ListColors.roseText,
        isSelected: onlyOutOfStock,
        onTap: onSelectCritical,
      ),
    ];

    if (maxWidth >= 860) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 14),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 12),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }
}

class _SummaryStatCard extends StatefulWidget {
  const _SummaryStatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.textAccent,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color textAccent;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SummaryStatCard> createState() => _SummaryStatCardState();
}

class _SummaryStatCardState extends State<_SummaryStatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isSelected || _hovered;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(18),
          splashColor: widget.accent.withValues(alpha: 0.12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: active
                    ? [
                        Color.lerp(_ListColors.cardBg, widget.accent, 0.06)!,
                        _ListColors.bgSecondary,
                      ]
                    : [_ListColors.cardBg, _ListColors.bgSecondary],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: widget.isSelected
                    ? widget.accent.withValues(alpha: 0.58)
                    : (_hovered
                          ? widget.accent.withValues(alpha: 0.42)
                          : _ListColors.goldPrimary.withValues(alpha: 0.16)),
                width: widget.isSelected ? 1.25 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _hovered ? 0.42 : 0.28),
                  blurRadius: _hovered ? 18 : 12,
                  offset: Offset(0, _hovered ? 8 : 5),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: Container(
                    height: 2.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          widget.accent,
                          widget.accent.withValues(alpha: 0.22),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: widget.accent.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.accent.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Icon(
                          widget.icon,
                          size: 20,
                          color: widget.textAccent,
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
                              style: const TextStyle(
                                color: _ListColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.value,
                              style: TextStyle(
                                color: widget.textAccent,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              widget.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ListColors.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterControlPanel extends StatelessWidget {
  const _FilterControlPanel({
    required this.searchController,
    required this.controller,
    required this.isWide,
    required this.racks,
    required this.selectedRack,
    required this.onlyOutOfStock,
    required this.sortOption,
    required this.hasActiveFilter,
    required this.shownCount,
    required this.totalCount,
    required this.onSearchChanged,
    required this.onSelectCategory,
    required this.onSelectStatus,
    required this.onSelectRack,
    required this.onSelectSort,
    required this.onResetFilters,
  });

  final TextEditingController searchController;
  final ItemController controller;
  final bool isWide;
  final List<String> racks;
  final String? selectedRack;
  final bool onlyOutOfStock;
  final _ItemSortOption sortOption;
  final bool hasActiveFilter;
  final int shownCount;
  final int totalCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onSelectCategory;
  final void Function(ItemStockStatusFilter status, bool outOnly) onSelectStatus;
  final ValueChanged<String?> onSelectRack;
  final ValueChanged<_ItemSortOption> onSelectSort;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final searchField = Obx(
      () => SaasFocusField(
        focusColor: _ListColors.goldPrimary,
        borderRadius: 14,
        child: TextField(
          controller: searchController,
          onChanged: onSearchChanged,
          style: const TextStyle(
            color: _ListColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: _ListColors.goldHighlight,
          decoration: InputDecoration(
            hintText: 'Cari nama barang, SKU, atau kategori...',
            hintStyle: const TextStyle(
              color: Color(0xFF71717A),
              fontSize: 13.5,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _ListColors.goldHighlight,
              size: 20,
            ),
            suffixIcon: controller.searchQuery.value.isNotEmpty
                ? IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged('');
                    },
                    color: _ListColors.goldHighlight,
                    icon: const Icon(Icons.clear_rounded),
                  )
                : null,
            filled: true,
            fillColor: _ListColors.cardInner,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _ListColors.goldPrimary.withValues(alpha: 0.20),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: _ListColors.goldPrimary.withValues(alpha: 0.20),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _ListColors.goldHighlight,
                width: 1.5,
              ),
            ),
            isDense: true,
          ),
        ),
      ),
    );

    final rackDropdown = _LuxuryDropdownBox<String?>(
      icon: Icons.shelves,
      label: 'Lokasi',
      value: selectedRack,
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Semua Lokasi'),
        ),
        for (final rack in racks)
          DropdownMenuItem<String?>(
            value: rack,
            child: Text(rack, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onSelectRack,
    );

    final sortDropdown = _LuxuryDropdownBox<_ItemSortOption>(
      icon: Icons.sort_rounded,
      label: 'Urutkan',
      value: sortOption,
      items: [
        for (final option in _ItemSortOption.values)
          DropdownMenuItem<_ItemSortOption>(
            value: option,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) {
        if (value != null) onSelectSort(value);
      },
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_ListColors.cardBg, _ListColors.bgSecondary],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: EdgeInsets.all(isWide ? 18 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isWide)
            Row(
              children: [
                Expanded(flex: 6, child: searchField),
                const SizedBox(width: 12),
                SizedBox(width: 195, child: rackDropdown),
                const SizedBox(width: 12),
                SizedBox(width: 195, child: sortDropdown),
                if (hasActiveFilter) ...[
                  const SizedBox(width: 10),
                  _ResetFilterButton(onPressed: onResetFilters),
                ],
              ],
            )
          else ...[
            searchField,
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: rackDropdown),
                const SizedBox(width: 10),
                Expanded(child: sortDropdown),
              ],
            ),
            if (hasActiveFilter) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: _ResetFilterButton(onPressed: onResetFilters),
              ),
            ],
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Kategori',
                style: TextStyle(
                  color: _ListColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Obx(() {
                  final categories = controller.categories;
                  final selectedId = controller.selectedCategoryId.value;
                  return SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _LuxuryFilterPill(
                            label: 'Semua',
                            isSelected: selectedId == null,
                            onTap: () => onSelectCategory(null),
                          ),
                        ),
                        ...categories.map((category) {
                          final isSelected = selectedId == category.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _LuxuryFilterPill(
                              label: category.name,
                              isSelected: isSelected,
                              onTap: () => onSelectCategory(
                                isSelected ? null : category.id,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
              ),
              if (isWide) ...[
                const SizedBox(width: 12),
                Text(
                  'Menampilkan $shownCount dari $totalCount barang',
                  style: const TextStyle(
                    color: _ListColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'Status',
                style: TextStyle(
                  color: _ListColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Obx(() {
                  final currentStatus = controller.stockStatusFilter.value;
                  return SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ...ItemStockStatusFilter.values.map((status) {
                          final isSelected =
                              currentStatus == status && !onlyOutOfStock;
                          final Color activeColor;
                          final Color activeTextColor;
                          final Color activeBgColor;
                          switch (status) {
                            case ItemStockStatusFilter.all:
                              activeColor = _ListColors.goldPrimary;
                              activeTextColor = _ListColors.goldHighlight;
                              activeBgColor = const Color(0xFF251E0D);
                            case ItemStockStatusFilter.safe:
                              activeColor = _ListColors.emeraldSafe;
                              activeTextColor = _ListColors.emeraldText;
                              activeBgColor = const Color(0xFF0E261A);
                            case ItemStockStatusFilter.low:
                              activeColor = _ListColors.amberLow;
                              activeTextColor = _ListColors.amberText;
                              activeBgColor = const Color(0xFF2B1E08);
                          }

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _LuxuryFilterPill(
                              label: status.label,
                              isSelected: isSelected,
                              useGoldGradientWhenSelected: false,
                              activeBorderColor: activeColor,
                              activeTextColor: activeTextColor,
                              activeBackgroundColor: activeBgColor,
                              onTap: () => onSelectStatus(status, false),
                            ),
                          );
                        }),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _LuxuryFilterPill(
                            label: 'Stok Habis',
                            isSelected: onlyOutOfStock,
                            useGoldGradientWhenSelected: false,
                            activeBorderColor: _ListColors.roseCritical,
                            activeTextColor: _ListColors.roseText,
                            activeBackgroundColor: const Color(0xFF2A1216),
                            onTap: () =>
                                onSelectStatus(ItemStockStatusFilter.low, true),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
          if (!isWide) ...[
            const SizedBox(height: 10),
            Text(
              'Menampilkan $shownCount dari $totalCount barang',
              style: const TextStyle(
                color: _ListColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LuxuryDropdownBox<T> extends StatelessWidget {
  const _LuxuryDropdownBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _ListColors.cardInner,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _ListColors.goldHighlight),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                dropdownColor: _ListColors.cardBg,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _ListColors.goldHighlight,
                  size: 18,
                ),
                style: const TextStyle(
                  color: _ListColors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
                items: items,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetFilterButton extends StatelessWidget {
  const _ResetFilterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: _ListColors.goldHighlight,
        backgroundColor: _ListColors.cardInner,
        side: BorderSide(
          color: _ListColors.goldPrimary.withValues(alpha: 0.30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
      label: const Text(
        'Reset Filter',
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DesktopItemsTable extends StatelessWidget {
  const _DesktopItemsTable({
    required this.items,
    required this.isSubmitting,
    required this.onViewDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<ItemModel> items;
  final bool isSubmitting;
  final ValueChanged<ItemModel> onViewDetail;
  final ValueChanged<ItemModel> onEdit;
  final ValueChanged<ItemModel> onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_ListColors.cardBg, _ListColors.bgSecondary],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: _ListColors.bgSecondary,
              border: Border(
                bottom: BorderSide(
                  color: _ListColors.goldPrimary.withValues(alpha: 0.18),
                ),
              ),
            ),
            child: const Row(
              children: [
                SizedBox(width: 64, child: _TableHeaderText('Foto')),
                SizedBox(width: 12),
                Expanded(flex: 3, child: _TableHeaderText('Nama Barang')),
                SizedBox(width: 12),
                Expanded(flex: 2, child: _TableHeaderText('Kategori')),
                SizedBox(width: 12),
                Expanded(flex: 2, child: _TableHeaderText('Lokasi')),
                SizedBox(width: 12),
                Expanded(flex: 2, child: _TableHeaderText('Stok')),
                SizedBox(width: 12),
                SizedBox(width: 110, child: _TableHeaderText('Stok Min')),
                SizedBox(width: 12),
                SizedBox(width: 145, child: _TableHeaderText('Status')),
                SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: _TableHeaderText('Aksi'),
                  ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < items.length; i++) ...[
            _DesktopTableRow(
              item: items[i],
              isSubmitting: isSubmitting,
              onTap: () => onViewDetail(items[i]),
              onEdit: () => onEdit(items[i]),
              onDelete: () => onDelete(items[i]),
            ),
            if (i < items.length - 1)
              Divider(
                height: 1,
                color: _ListColors.goldPrimary.withValues(alpha: 0.09),
              ),
          ],
        ],
      ),
    );
  }
}

class _TableHeaderText extends StatelessWidget {
  const _TableHeaderText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: _ListColors.goldHighlight,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _DesktopTableRow extends StatefulWidget {
  const _DesktopTableRow({
    required this.item,
    required this.isSubmitting,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final ItemModel item;
  final bool isSubmitting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_DesktopTableRow> createState() => _DesktopTableRowState();
}

class _DesktopTableRowState extends State<_DesktopTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final fmt = NumberFormat.decimalPattern();
    final hasRack =
        item.rackLocation != null && item.rackLocation!.trim().isNotEmpty;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          splashColor: _ListColors.goldPrimary.withValues(alpha: 0.12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            color: _hovered
                ? _ListColors.goldPrimary.withValues(alpha: 0.06)
                : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ItemImageBox(
                      imageUrl: item.imageUrl,
                      localImagePath: item.localImagePath,
                      width: 52,
                      height: 52,
                      borderRadius: 12,
                      placeholderIconSize: 22,
                      backgroundColor: _ListColors.cardInner,
                      borderColor: _ListColors.goldPrimary.withValues(
                        alpha: _hovered ? 0.45 : 0.20,
                      ),
                      placeholderIconColor: _ListColors.goldPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ListColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'SKU: ${item.sku}',
                            style: const TextStyle(
                              color: _ListColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (!item.synced)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2B1E08),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _ListColors.amberLow.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Belum Sync',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _ListColors.amberText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Text(
                    item.categoryName ?? 'Tanpa Kategori',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ListColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Icon(
                        Icons.shelves,
                        size: 14,
                        color: hasRack
                            ? _ListColors.goldHighlight
                            : _ListColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          hasRack ? item.rackLocation! : '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: hasRack
                                ? _ListColors.textPrimary
                                : _ListColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Text(
                    '${fmt.format(item.stock)} ${item.unit}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: item.stock <= 0
                          ? _ListColors.roseText
                          : (item.isLowStock
                                ? _ListColors.amberText
                                : _ListColors.textPrimary),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: Text(
                    '${fmt.format(item.minStock)} ${item.unit}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ListColors.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 145,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _StockStatusBadge(
                      stock: item.stock,
                      isLowStock: item.isLowStock,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _RowActionIconButton(
                        tooltip: 'Lihat Detail',
                        icon: Icons.visibility_outlined,
                        color: _ListColors.goldHighlight,
                        onPressed: widget.onTap,
                      ),
                      const SizedBox(width: 4),
                      _RowActionIconButton(
                        tooltip: 'Edit Barang',
                        icon: Icons.edit_outlined,
                        color: _ListColors.textPrimary,
                        onPressed: widget.onEdit,
                      ),
                      const SizedBox(width: 4),
                      _RowActionIconButton(
                        tooltip: 'Hapus Barang',
                        icon: Icons.delete_outline_rounded,
                        color: _ListColors.roseText,
                        onPressed: widget.isSubmitting ? null : widget.onDelete,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowActionIconButton extends StatefulWidget {
  const _RowActionIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  State<_RowActionIconButton> createState() => _RowActionIconButtonState();
}

class _RowActionIconButtonState extends State<_RowActionIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: (_hovered && enabled)
                    ? widget.color.withValues(alpha: 0.14)
                    : _ListColors.cardInner,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: (_hovered && enabled)
                      ? widget.color.withValues(alpha: 0.45)
                      : _ListColors.goldPrimary.withValues(alpha: 0.18),
                ),
              ),
              child: Icon(
                widget.icon,
                size: 16,
                color: enabled
                    ? widget.color
                    : _ListColors.textSecondary.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LuxuryPaginationBar extends StatelessWidget {
  const _LuxuryPaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.rowsPerPage,
    required this.startIndex,
    required this.endIndex,
    required this.totalItems,
    required this.onPageChanged,
    required this.onRowsPerPageChanged,
  });

  final int currentPage;
  final int totalPages;
  final int rowsPerPage;
  final int startIndex;
  final int endIndex;
  final int totalItems;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onRowsPerPageChanged;

  @override
  Widget build(BuildContext context) {
    final safeRowsPerPage = const [10, 20, 50].contains(rowsPerPage)
        ? rowsPerPage
        : 10;

    final infoText = Text(
      'Menampilkan $startIndex–$endIndex dari $totalItems data',
      style: const TextStyle(
        color: _ListColors.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );

    final controls = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Per halaman:',
              style: TextStyle(
                color: _ListColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: _ListColors.cardInner,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: _ListColors.goldPrimary.withValues(alpha: 0.20),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: safeRowsPerPage,
                  dropdownColor: _ListColors.cardBg,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: _ListColors.goldHighlight,
                    size: 16,
                  ),
                  style: const TextStyle(
                    color: _ListColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  items: const [10, 20, 50]
                      .map(
                        (n) => DropdownMenuItem<int>(
                          value: n,
                          child: Text('$n'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onRowsPerPageChanged(v);
                  },
                ),
              ),
            ),
          ],
        ),
        _PageButton(
          icon: Icons.chevron_left_rounded,
          enabled: currentPage > 1,
          onTap: () => onPageChanged(currentPage - 1),
        ),
        for (int p = 1; p <= totalPages; p++)
          if (totalPages <= 5 ||
              p == 1 ||
              p == totalPages ||
              (p - currentPage).abs() <= 1)
            _PageNumberPill(
              pageNumber: p,
              isActive: p == currentPage,
              onTap: () => onPageChanged(p),
            ),
        _PageButton(
          icon: Icons.chevron_right_rounded,
          enabled: currentPage < totalPages,
          onTap: () => onPageChanged(currentPage + 1),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _ListColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.18),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth >= 620) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                infoText,
                const SizedBox(width: 12),
                Flexible(child: controls),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              infoText,
              const SizedBox(height: 10),
              controls,
            ],
          );
        },
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: _ListColors.cardInner,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: _ListColors.goldPrimary.withValues(
              alpha: enabled ? 0.28 : 0.12,
            ),
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? _ListColors.goldHighlight
              : _ListColors.textSecondary.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _PageNumberPill extends StatelessWidget {
  const _PageNumberPill({
    required this.pageNumber,
    required this.isActive,
    required this.onTap,
  });

  final int pageNumber;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          gradient: isActive ? _ListColors.goldGradient : null,
          color: isActive ? null : _ListColors.cardInner,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isActive
                ? _ListColors.goldHighlight
                : _ListColors.goldPrimary.withValues(alpha: 0.20),
          ),
        ),
        child: Center(
          widthFactor: 1.0,
          child: Text(
            '$pageNumber',
            style: TextStyle(
              color: isActive
                  ? _ListColors.bgPrimary
                  : _ListColors.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogSkeletonLoader extends StatelessWidget {
  const _CatalogSkeletonLoader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ListColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        children: List.generate(
          5,
          (i) => Container(
            height: 62,
            margin: EdgeInsets.only(bottom: i == 4 ? 0 : 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _ListColors.cardInner,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _ListColors.cardBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 12,
                        width: 180,
                        decoration: BoxDecoration(
                          color: _ListColors.cardBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Container(
                        height: 10,
                        width: 120,
                        decoration: BoxDecoration(
                          color: _ListColors.cardBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
        scale: _hovered ? 1.015 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          decoration: BoxDecoration(
            gradient: _ListColors.goldGradient,
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: _hovered ? 14 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11.5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, size: 18, color: _ListColors.bgPrimary),
                    const SizedBox(width: 7),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: _ListColors.bgPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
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

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    this.onPressed,
    this.isLoading = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isLoading;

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
                ? _ListColors.goldPrimary.withValues(alpha: 0.14)
                : _ListColors.bgSecondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _ListColors.goldPrimary.withValues(
                alpha: _hovered ? 0.45 : 0.18,
              ),
            ),
          ),
          child: widget.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _ListColors.goldHighlight,
                  ),
                )
              : Icon(widget.icon, size: 18, color: _ListColors.goldHighlight),
        ),
      ),
    );
  }
}

class _GoldGradientFab extends StatefulWidget {
  const _GoldGradientFab({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  State<_GoldGradientFab> createState() => _GoldGradientFabState();
}

class _GoldGradientFabState extends State<_GoldGradientFab> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          decoration: BoxDecoration(
            gradient: _ListColors.goldGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _ListColors.goldHighlight.withValues(alpha: 0.55),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.46),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              splashColor: _ListColors.bgPrimary.withValues(alpha: 0.14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(widget.icon, color: _ListColors.bgPrimary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: _ListColors.bgPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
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

class _EmptyCatalogCard extends StatelessWidget {
  const _EmptyCatalogCard({
    required this.hasFilter,
    required this.onResetFilter,
    required this.onAddItem,
  });

  final bool hasFilter;
  final VoidCallback onResetFilter;
  final VoidCallback onAddItem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_ListColors.cardBg, _ListColors.bgSecondary],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _ListColors.goldPrimary.withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _ListColors.cardInner,
              shape: BoxShape.circle,
              border: Border.all(
                color: _ListColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            child: Icon(
              hasFilter ? Icons.search_off_rounded : Icons.inventory_2_outlined,
              size: 42,
              color: _ListColors.goldHighlight,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter ? 'Barang tidak ditemukan' : 'Belum ada barang',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: _ListColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilter
                ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                : 'Tambahkan barang pertama Anda untuk mulai memantau stok.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ListColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 20),
          if (hasFilter)
            _ResetFilterButton(onPressed: onResetFilter)
          else
            SaasActionButton(
              onPressed: onAddItem,
              backgroundColor: _ListColors.goldPrimary,
              foregroundColor: _ListColors.bgPrimary,
              gradient: _ListColors.goldGradient,
              borderRadius: 12,
              verticalPadding: 13,
              icon: Icons.add_rounded,
              label: 'Tambah Barang',
            ),
        ],
      ),
    );
  }
}

class _LuxuryFilterPill extends StatefulWidget {
  const _LuxuryFilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.useGoldGradientWhenSelected = true,
    this.activeBorderColor = _ListColors.goldHighlight,
    this.activeTextColor = _ListColors.bgPrimary,
    this.activeBackgroundColor = _ListColors.cardBg,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool useGoldGradientWhenSelected;
  final Color activeBorderColor;
  final Color activeTextColor;
  final Color activeBackgroundColor;

  @override
  State<_LuxuryFilterPill> createState() => _LuxuryFilterPillState();
}

class _LuxuryFilterPillState extends State<_LuxuryFilterPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final useGoldGradient =
        widget.isSelected && widget.useGoldGradientWhenSelected;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: useGoldGradient ? _ListColors.goldGradient : null,
            color: useGoldGradient
                ? null
                : (widget.isSelected
                      ? widget.activeBackgroundColor
                      : (_hovered
                            ? const Color(0xFF1F1E1A)
                            : _ListColors.cardInner)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected
                  ? widget.activeBorderColor
                  : (_hovered
                        ? _ListColors.goldPrimary.withValues(alpha: 0.38)
                        : _ListColors.goldPrimary.withValues(alpha: 0.18)),
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.isSelected
                  ? widget.activeTextColor
                  : (_hovered
                        ? _ListColors.textPrimary
                        : _ListColors.textSecondary),
              fontWeight: widget.isSelected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniCountPill extends StatelessWidget {
  const _MiniCountPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatefulWidget {
  const _ItemCard({
    required this.item,
    required this.isSubmitting,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final ItemModel item;
  final bool isSubmitting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final fmt = NumberFormat.decimalPattern();
    final hasRack =
        item.rackLocation != null && item.rackLocation!.trim().isNotEmpty;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _hovered
                ? [const Color(0xFF1F1D17), _ListColors.bgSecondary]
                : [_ListColors.cardBg, _ListColors.bgSecondary],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hovered
                ? _ListColors.goldHighlight.withValues(alpha: 0.45)
                : _ListColors.goldPrimary.withValues(alpha: 0.18),
            width: _hovered ? 1.15 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.42 : 0.28),
              blurRadius: _hovered ? 18 : 12,
              offset: Offset(0, _hovered ? 8 : 5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            splashColor: _ListColors.goldPrimary.withValues(alpha: 0.12),
            highlightColor: _ListColors.goldPrimary.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ItemImageBox(
                        imageUrl: item.imageUrl,
                        localImagePath: item.localImagePath,
                        width: 68,
                        height: 68,
                        borderRadius: 14,
                        placeholderIconSize: 28,
                        backgroundColor: _ListColors.cardInner,
                        borderColor: _ListColors.goldPrimary.withValues(
                          alpha: _hovered ? 0.42 : 0.22,
                        ),
                        placeholderIconColor: _ListColors.goldPrimary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: _ListColors.textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _StockStatusBadge(
                                  stock: item.stock,
                                  isLowStock: item.isLowStock,
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'SKU: ${item.sku} • ${item.categoryName ?? 'Tanpa Kategori'}',
                              style: const TextStyle(
                                color: _ListColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (hasRack) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _ListColors.cardInner,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _ListColors.goldPrimary.withValues(
                                      alpha: 0.20,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.shelves,
                                      size: 11.5,
                                      color: _ListColors.goldPrimary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.rackLocation!,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _ListColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _ListColors.cardInner,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _ListColors.goldPrimary.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Stok: ${fmt.format(item.stock)} ${item.unit}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: _ListColors.textPrimary,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                'Min: ${fmt.format(item.minStock)} ${item.unit}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _ListColors.textSecondary,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (!item.synced)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2B1E08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _ListColors.amberLow.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: const Text(
                                    'Belum Sync',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: _ListColors.amberText,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _RowActionIconButton(
                          tooltip: 'Lihat Detail',
                          icon: Icons.visibility_outlined,
                          color: _ListColors.goldHighlight,
                          onPressed: widget.onTap,
                        ),
                        const SizedBox(width: 4),
                        _RowActionIconButton(
                          tooltip: 'Edit Barang',
                          icon: Icons.edit_outlined,
                          color: _ListColors.textPrimary,
                          onPressed: widget.onEdit,
                        ),
                        const SizedBox(width: 4),
                        _RowActionIconButton(
                          tooltip: 'Hapus Barang',
                          icon: Icons.delete_outline_rounded,
                          color: _ListColors.roseText,
                          onPressed: widget.isSubmitting ? null : widget.onDelete,
                        ),
                      ],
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

class _StockStatusBadge extends StatelessWidget {
  const _StockStatusBadge({required this.stock, required this.isLowStock});

  final int stock;
  final bool isLowStock;

  @override
  Widget build(BuildContext context) {
    final isOut = stock <= 0;
    final backgroundColor = isOut
        ? const Color(0xFF2A1216)
        : (isLowStock ? const Color(0xFF2B1F08) : const Color(0xFF0E291C));
    final borderColor = isOut
        ? _ListColors.roseCritical.withValues(alpha: 0.50)
        : (isLowStock
              ? _ListColors.amberLow.withValues(alpha: 0.50)
              : _ListColors.emeraldSafe.withValues(alpha: 0.46));
    final textColor = isOut
        ? _ListColors.roseText
        : (isLowStock ? _ListColors.amberText : _ListColors.emeraldText);
    final label = isOut
        ? 'Stok Habis'
        : (isLowStock ? 'Stok Menipis' : 'Stok Aman');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: textColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

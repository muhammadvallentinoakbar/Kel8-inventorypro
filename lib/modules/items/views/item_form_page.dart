import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/item_model.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/saas_motion.dart';
import '../controllers/item_controller.dart';

class _FormColors {
  _FormColors._();

  static const Color oceanDark = Color(0xFF0B1F2E);
  static const Color pageBg = Color(0xFFF4F7FA);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color border = Color(0xFFE2E8F0);
}

/// Halaman Form Tambah dan Edit Barang bergaya Modern SaaS Dashboard.
class ItemFormPage extends StatefulWidget {
  const ItemFormPage({super.key});

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _unitController;
  late final TextEditingController _stockController;
  late final TextEditingController _minStockController;
  late final TextEditingController _rackController;

  ItemModel? _editingItem;
  String? _selectedCategoryId;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  String? _pickedImageMimeType;
  bool _removeExistingImage = false;
  bool _hasValidationFeedback = false;

  double? _latitude;
  double? _longitude;
  String? _locationAddress;
  String? _locationStreet;
  String? _locationVillage;
  String? _locationDistrict;
  String? _locationCity;
  String? _locationProvince;
  String? _locationWarning;
  bool _clearLocation = false;

  ItemController get _controller => Get.find<ItemController>();
  bool get _isEditMode => _editingItem != null;
  bool get _hasLocationData =>
      (_latitude != null && _longitude != null) ||
      (_locationAddress != null && _locationAddress!.trim().isNotEmpty);

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    if (arg is ItemModel) {
      _editingItem = arg;
    }

    _nameController = TextEditingController(text: _editingItem?.name ?? '');
    _skuController = TextEditingController(text: _editingItem?.sku ?? '');
    _unitController = TextEditingController(text: _editingItem?.unit ?? '');
    _stockController = TextEditingController(
      text: _editingItem != null ? _editingItem!.stock.toString() : '0',
    );
    _minStockController = TextEditingController(
      text: _editingItem != null ? _editingItem!.minStock.toString() : '5',
    );
    _rackController = TextEditingController(
      text: _editingItem?.rackLocation ?? '',
    );
    _selectedCategoryId = _editingItem?.categoryId;
    _latitude = _editingItem?.latitude;
    _longitude = _editingItem?.longitude;
    _locationAddress = _editingItem?.locationAddress;
    _locationStreet = _editingItem?.locationStreet;
    _locationVillage = _editingItem?.locationVillage;
    _locationDistrict = _editingItem?.locationDistrict;
    _locationCity = _editingItem?.locationCity;
    _locationProvince = _editingItem?.locationProvince;
    _controller.locationErrorMessage.value = null;

    if (_controller.categories.isEmpty && !_controller.isLoading.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.loadInitialData();
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _rackController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final result = await _controller.pickItemPhoto(source, context: context);
    if (result == null || !mounted) return;

    setState(() {
      _pickedImageBytes = result.bytes;
      _pickedImageName = result.fileName;
      _pickedImageMimeType = result.mimeType;
      _removeExistingImage = false;
    });
  }

  Future<void> _fetchLocation() async {
    final result = await _controller.fetchCurrentLocation(context: context);
    if (result == null || !mounted) return;

    setState(() {
      _latitude = result.latitude;
      _longitude = result.longitude;
      _locationStreet = result.street;
      _locationVillage = result.village;
      _locationDistrict = result.district;
      _locationCity = result.city;
      _locationProvince = result.province;
      _locationAddress = result.formattedAddress.isNotEmpty
          ? result.formattedAddress
          : null;
      _locationWarning = result.geocodingWarning;
      _clearLocation = false;
    });
  }

  Future<void> _applyLocationToRackField() async {
    final candidate = (_locationAddress != null && _locationAddress!.isNotEmpty)
        ? _locationAddress!
        : (_latitude != null && _longitude != null)
        ? '${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}'
        : '';
    if (candidate.isEmpty) return;

    final existingManual = _rackController.text.trim();
    if (existingManual.isNotEmpty && existingManual != candidate) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Ganti Lokasi Penyimpanan?',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: _FormColors.oceanDark,
            ),
          ),
          content: Text(
            'Lokasi penyimpanan saat ini berisi "$existingManual". '
            'Apakah Anda setuju menggantinya dengan alamat GPS "$candidate"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Pertahankan'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _FormColors.oceanDark,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Gunakan Alamat GPS'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() {
      _rackController.text = candidate;
    });
  }

  void _clearGpsLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _locationAddress = null;
      _locationStreet = null;
      _locationVillage = null;
      _locationDistrict = null;
      _locationCity = null;
      _locationProvince = null;
      _locationWarning = null;
      _clearLocation = true;
    });
    _controller.locationErrorMessage.value = null;
  }

  Future<void> _showPhotoSourceSheet() async {
    await Get.bottomSheet<void>(
      SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: InventoryPalette.inputBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 8),
                title: Text(
                  'Pilih Sumber Foto',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _FormColors.oceanDark,
                  ),
                ),
                subtitle: Text('Format JPG, PNG, atau WEBP (maks. 5 MB)'),
              ),
              const Divider(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: _FormColors.accentTeal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    color: _FormColors.accentTeal,
                  ),
                ),
                title: const Text(
                  'Ambil dari Kamera',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Get.back();
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 4),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: InventoryPalette.accentIndigo.withValues(
                      alpha: 0.12,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    color: InventoryPalette.accentIndigo,
                  ),
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Get.back();
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddCategoryDialog() async {
    final categoryNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final createdName = await Get.dialog<String>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Tambah Kategori Baru',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: _FormColors.oceanDark,
          ),
        ),
        content: Form(
          key: formKey,
          child: SaasFocusField(
            child: TextFormField(
              controller: categoryNameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: _buildInputDecoration(
                label: 'Nama Kategori',
                hint: 'Contoh: Elektronik, ATK, Bahan Baku',
                prefixIcon: Icons.category_outlined,
              ),
              validator: (value) =>
                  _controller.validateRequired(value, 'Nama kategori'),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _FormColors.oceanDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Get.back(result: categoryNameController.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    categoryNameController.dispose();

    if (createdName != null && createdName.isNotEmpty) {
      final created = await _controller.createCategory(createdName);
      if (created != null && mounted) {
        setState(() {
          _selectedCategoryId = created.id;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _hasValidationFeedback = true);
      return;
    }
    if (_hasValidationFeedback) {
      setState(() => _hasValidationFeedback = false);
    }
    FocusScope.of(context).unfocus();

    final saved = await _controller.saveItem(
      editingItem: _editingItem,
      name: _nameController.text,
      sku: _skuController.text,
      categoryId: _selectedCategoryId,
      unit: _unitController.text,
      stock: int.parse(_stockController.text.trim()),
      minStock: int.parse(_minStockController.text.trim()),
      rackLocation: _rackController.text,
      latitude: _latitude,
      longitude: _longitude,
      locationAddress: _locationAddress,
      locationStreet: _locationStreet,
      locationVillage: _locationVillage,
      locationDistrict: _locationDistrict,
      locationCity: _locationCity,
      locationProvince: _locationProvince,
      clearLocation: _clearLocation,
      imageBytes: _pickedImageBytes,
      imageFileName: _pickedImageName,
      imageMimeType: _pickedImageMimeType,
      removeExistingImage: _removeExistingImage,
      showSuccessSnackbar: !_isEditMode,
    );

    if (saved != null && mounted) {
      if (_isEditMode) {
        await _showEditSuccessDialog(saved);
      }
      if (mounted) {
        Get.back(result: saved);
      }
    }
  }

  Future<void> _showEditSuccessDialog(ItemModel saved) async {
    await Get.dialog<void>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: InventoryPalette.accentEmerald.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: InventoryPalette.accentEmerald,
                size: 42,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Edit Barang Berhasil',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: _FormColors.oceanDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              saved.synced
                  ? 'Perubahan pada "${saved.name}" (${saved.sku}) berhasil disimpan & disinkronkan.'
                  : 'Perubahan pada "${saved.name}" (${saved.sku}) berhasil disimpan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: InventoryPalette.textMuted,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _FormColors.oceanDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Get.back(),
                child: const Text(
                  'OK',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );
  }

  InputDecoration _buildInputDecoration({
    required String label,
    String? hint,
    String? helperText,
    required IconData prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      labelStyle: const TextStyle(
        color: InventoryPalette.textMuted,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(
        prefixIcon,
        size: 20,
        color: InventoryPalette.textMuted,
      ),
      filled: true,
      fillColor: InventoryPalette.inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: InventoryPalette.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: InventoryPalette.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _FormColors.accentTeal, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existingUrl = _editingItem?.imageUrl;
    final existingLocalPath = _editingItem?.localImagePath;
    final hasExistingImage =
        !_removeExistingImage &&
        ((existingUrl != null && existingUrl.trim().isNotEmpty) ||
            (existingLocalPath != null && existingLocalPath.trim().isNotEmpty));

    return Scaffold(
      backgroundColor: _FormColors.pageBg,
      appBar: AppBar(
        backgroundColor: _FormColors.oceanDark,
        foregroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 64,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Get.back(),
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_rounded, size: 18),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: _FormColors.accentTeal.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                _isEditMode ? Icons.edit_note_rounded : Icons.add_box_rounded,
                size: 19,
                color: const Color(0xFF5EEAD4),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                _isEditMode ? 'Edit Barang' : 'Tambah Barang',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final isWide = w >= 900;
            final isTwoColInputs = w >= 1100;
            final isNarrowPhone = w < 480;
            final hPad = w >= 1280 ? 32.0 : (isWide ? 24.0 : 16.0);

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 22),
              child: SizedBox(
                width: w - hPad * 2,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SaasEntrance(
                        child: _FormIntroBanner(isEditMode: _isEditMode),
                      ),
                      const SizedBox(height: 18),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: SaasEntrance(
                                delay: const Duration(milliseconds: 80),
                                child: _buildImageSection(
                                  hasExistingImage: hasExistingImage,
                                  existingUrl: existingUrl,
                                  previewHeight: 260,
                                ),
                              ),
                            ),
                            const SizedBox(width: 22),
                            Expanded(
                              flex: 8,
                              child: SaasEntrance(
                                delay: const Duration(milliseconds: 140),
                                child: _buildDetailsCard(
                                  isTwoColInputs: isTwoColInputs,
                                  isNarrowPhone: isNarrowPhone,
                                ),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        SaasEntrance(
                          delay: const Duration(milliseconds: 60),
                          child: _buildImageSection(
                            hasExistingImage: hasExistingImage,
                            existingUrl: existingUrl,
                            previewHeight: 190,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SaasEntrance(
                          delay: const Duration(milliseconds: 120),
                          child: _buildDetailsCard(
                            isTwoColInputs: false,
                            isNarrowPhone: isNarrowPhone,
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
      ),
    );
  }

  Widget _buildDetailsCard({
    required bool isTwoColInputs,
    required bool isNarrowPhone,
  }) {
    final nameField = SaasFocusField(
      child: TextFormField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: _buildInputDecoration(
          label: 'Nama Barang *',
          hint: 'Contoh: Kertas A4 80gsm',
          prefixIcon: Icons.inventory_2_outlined,
        ),
        validator: (value) =>
            _controller.validateRequired(value, 'Nama barang'),
      ),
    );

    final skuField = SaasFocusField(
      child: TextFormField(
        controller: _skuController,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.next,
        decoration: _buildInputDecoration(
          label: 'SKU / Kode Barang *',
          hint: 'Contoh: KRT-A4-001',
          prefixIcon: Icons.qr_code_outlined,
        ),
        validator: (value) =>
            _controller.validateRequired(value, 'SKU atau kode barang'),
      ),
    );

    final categorySelector = Obx(() {
      final categories = _controller.categories;
      final validSelectedId = categories.any((c) => c.id == _selectedCategoryId)
          ? _selectedCategoryId
          : null;
      final selectedCatName = validSelectedId == null
          ? null
          : categories.firstWhere((c) => c.id == validSelectedId).name;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SaasFocusField(
                  child: DropdownButtonFormField<String?>(
                    initialValue: validSelectedId,
                    decoration: _buildInputDecoration(
                      label: 'Kategori',
                      prefixIcon: Icons.category_outlined,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Tanpa Kategori'),
                      ),
                      ...categories.map(
                        (category) => DropdownMenuItem<String?>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedCategoryId = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _AddCategoryButton(onPressed: _showAddCategoryDialog),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: selectedCatName == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _FormColors.accentTeal.withValues(
                              alpha: 0.10,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 14,
                                color: _FormColors.accentTeal,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Kategori dipilih: $selectedCatName',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _FormColors.accentTeal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      );
    });

    final unitField = SaasFocusField(
      child: TextFormField(
        controller: _unitController,
        textInputAction: TextInputAction.next,
        decoration: _buildInputDecoration(
          label: 'Satuan *',
          hint: 'Contoh: pcs, box, rim, kg, unit',
          prefixIcon: Icons.straighten_outlined,
        ),
        validator: (value) => _controller.validateRequired(value, 'Satuan'),
      ),
    );

    final stockField = SaasFocusField(
      child: TextFormField(
        controller: _stockController,
        readOnly: _isEditMode,
        enabled: !_isEditMode,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        decoration: _buildInputDecoration(
          label: _isEditMode ? 'Stok Saat Ini' : 'Stok Awal *',
          helperText: _isEditMode ? 'Ubah via Transaksi Stok' : null,
          prefixIcon: Icons.numbers_outlined,
        ),
        validator: (value) => _isEditMode
            ? null
            : _controller.validateNonNegativeInt(value, 'Stok awal'),
      ),
    );

    final minStockField = SaasFocusField(
      child: TextFormField(
        controller: _minStockController,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        decoration: _buildInputDecoration(
          label: 'Stok Minimum *',
          prefixIcon: Icons.warning_amber_outlined,
        ),
        validator: (value) =>
            _controller.validateNonNegativeInt(value, 'Stok minimum'),
      ),
    );

    final rackField = SaasFocusField(
      child: TextFormField(
        controller: _rackController,
        textInputAction: TextInputAction.done,
        decoration: _buildInputDecoration(
          label: 'Lokasi Rak / Penyimpanan',
          hint: 'Contoh: Rak A-02 atau Gudang Utama',
          prefixIcon: Icons.shelves,
        ),
      ),
    );

    return SaasHoverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardSectionTitle(
            icon: Icons.inventory_2_outlined,
            color: _FormColors.accentTeal,
            title: 'Identitas & Kategori Barang',
            subtitle: 'Lengkapi nama, SKU, kategori, dan satuan barang',
          ),
          const SizedBox(height: 18),
          if (isTwoColInputs) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: nameField),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: skuField),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: categorySelector),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: unitField),
              ],
            ),
          ] else ...[
            nameField,
            const SizedBox(height: 14),
            skuField,
            const SizedBox(height: 14),
            categorySelector,
            const SizedBox(height: 14),
            unitField,
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: _FormColors.border, height: 1),
          ),
          const _CardSectionTitle(
            icon: Icons.warehouse_outlined,
            color: InventoryPalette.accentIndigo,
            title: 'Stok & Lokasi Penyimpanan',
            subtitle: 'Atur jumlah stok, batas minimum peringatan, dan rak',
          ),
          const SizedBox(height: 16),
          if (isTwoColInputs)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stockField),
                const SizedBox(width: 14),
                Expanded(child: minStockField),
                const SizedBox(width: 14),
                Expanded(child: rackField),
              ],
            )
          else if (isNarrowPhone) ...[
            stockField,
            const SizedBox(height: 14),
            minStockField,
            const SizedBox(height: 14),
            rackField,
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stockField),
                const SizedBox(width: 12),
                Expanded(child: minStockField),
              ],
            ),
            const SizedBox(height: 14),
            rackField,
          ],
          const SizedBox(height: 16),
          _buildGpsLocationPanel(),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _hasValidationFeedback
                ? Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: Color(0xFFDC2626),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Periksa kembali kolom wajib yang ditandai merah sebelum menyimpan.',
                              style: TextStyle(
                                color: Color(0xFF991B1B),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 24),
          Obx(() {
            final isBusy = _controller.isSubmitting.value;
            final isUploading = _controller.isUploadingPhoto.value;
            final label = isUploading
                ? 'Mengunggah Foto...'
                : isBusy
                ? 'Menyimpan...'
                : _isEditMode
                ? 'Simpan Perubahan'
                : 'Simpan Barang';

            return SaasActionButton(
              onPressed: _submit,
              isLoading: isBusy,
              backgroundColor: _FormColors.oceanDark,
              icon: Icons.save_outlined,
              label: label,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildGpsLocationPanel() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: InventoryPalette.inputFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _FormColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: _FormColors.accentTeal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: _FormColors.accentTeal,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi GPS & Alamat Penyimpanan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: _FormColors.oceanDark,
                      ),
                    ),
                    Text(
                      'Catat koordinat GPS dan alamat otomatis tanpa menimpa input manual.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: InventoryPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() {
            final fetching = _controller.isFetchingLocation.value;
            final submitting = _controller.isSubmitting.value;
            final disabled = fetching || submitting;
            final errorText = _controller.locationErrorMessage.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (fetching)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _FormColors.border),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _FormColors.accentTeal,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Mengambil koordinat GPS & mengonversi alamat...',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _FormColors.oceanDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (errorText != null &&
                    errorText.trim().isNotEmpty &&
                    !fetching)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _hasLocationData
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _hasLocationData
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFFECACA),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _hasLocationData
                              ? Icons.warning_amber_rounded
                              : Icons.error_outline_rounded,
                          size: 16,
                          color: _hasLocationData
                              ? Colors.amber.shade800
                              : const Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorText,
                            style: TextStyle(
                              fontSize: 12,
                              color: _hasLocationData
                                  ? Colors.amber.shade900
                                  : const Color(0xFF991B1B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_locationWarning != null &&
                    _locationWarning!.trim().isNotEmpty &&
                    errorText == null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Colors.amber.shade800,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _locationWarning!,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_hasLocationData) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _FormColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _LocationInfoRow(
                          label: 'Latitude',
                          value: _latitude?.toStringAsFixed(6) ?? '-',
                        ),
                        _LocationInfoRow(
                          label: 'Longitude',
                          value: _longitude?.toStringAsFixed(6) ?? '-',
                        ),
                        _LocationInfoRow(
                          label: 'Nama Jalan',
                          value: (_locationStreet != null &&
                                  _locationStreet!.trim().isNotEmpty)
                              ? _locationStreet!
                              : '-',
                        ),
                        if (_locationVillage != null &&
                            _locationVillage!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Kelurahan / Desa',
                            value: _locationVillage!,
                          ),
                        if (_locationDistrict != null &&
                            _locationDistrict!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Kecamatan',
                            value: _locationDistrict!,
                          ),
                        if (_locationCity != null &&
                            _locationCity!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Kota / Kabupaten',
                            value: _locationCity!,
                          ),
                        if (_locationProvince != null &&
                            _locationProvince!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Provinsi',
                            value: _locationProvince!,
                            isLast: true,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!_hasLocationData)
                      OutlinedButton.icon(
                        onPressed: disabled ? null : _fetchLocation,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _FormColors.oceanDark,
                          side: const BorderSide(
                            color: InventoryPalette.inputBorder,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.my_location_rounded, size: 18),
                        label: const Text('Ambil Lokasi Sekarang'),
                      )
                    else ...[
                      OutlinedButton.icon(
                        onPressed: disabled ? null : _fetchLocation,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _FormColors.oceanDark,
                          side: const BorderSide(
                            color: InventoryPalette.inputBorder,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Perbarui Lokasi'),
                      ),
                      if (_locationAddress != null &&
                          _locationAddress!.trim().isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: disabled
                              ? null
                              : _applyLocationToRackField,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _FormColors.accentTeal,
                            side: BorderSide(
                              color: _FormColors.accentTeal.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.content_paste_go_rounded,
                            size: 18,
                          ),
                          label: const Text('Salin ke Lokasi Rak'),
                        ),
                      TextButton.icon(
                        onPressed: disabled ? null : _clearGpsLocation,
                        style: TextButton.styleFrom(
                          foregroundColor: InventoryPalette.accentRose,
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Hapus Lokasi'),
                      ),
                    ],
                  ],
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildImageSection({
    required bool hasExistingImage,
    required String? existingUrl,
    required double previewHeight,
  }) {
    final hasAnyPhoto = _pickedImageBytes != null || hasExistingImage;
    final previewKey = _pickedImageBytes != null
        ? 'memory_${_pickedImageName ?? ''}_${_pickedImageBytes!.length}'
        : (hasExistingImage
              ? 'existing_${existingUrl ?? _editingItem?.localImagePath ?? ''}'
              : 'empty');

    return SaasHoverCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_camera_outlined,
                    size: 18,
                    color: _FormColors.accentTeal,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Foto Barang',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _FormColors.oceanDark,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: InventoryPalette.inputFill,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _FormColors.border),
                ),
                child: const Text(
                  'JPG, PNG, WEBP • Maks. 5 MB',
                  style: TextStyle(
                    color: InventoryPalette.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            child: ItemImageBox(
              key: ValueKey(previewKey),
              memoryBytes: _pickedImageBytes,
              localImagePath: hasExistingImage
                  ? _editingItem?.localImagePath
                  : null,
              imageUrl: hasExistingImage ? existingUrl : null,
              height: previewHeight,
              width: double.infinity,
              borderRadius: 14,
              placeholderIconSize: 44,
              emptyLabel: 'Belum ada foto',
            ),
          ),
          const SizedBox(height: 14),
          Obx(() {
            final isBusy = _controller.isSubmitting.value;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!hasAnyPhoto) ...[
                  OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _pickImage(ImageSource.camera),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _FormColors.oceanDark,
                      side: const BorderSide(
                        color: InventoryPalette.inputBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Kamera'),
                  ),
                  OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _FormColors.oceanDark,
                      side: const BorderSide(
                        color: InventoryPalette.inputBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Galeri'),
                  ),
                ] else ...[
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : _showPhotoSourceSheet,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _FormColors.oceanDark,
                      side: const BorderSide(
                        color: InventoryPalette.inputBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: const Text('Ganti Foto'),
                  ),
                  if (_pickedImageBytes != null &&
                      _isEditMode &&
                      !_removeExistingImage &&
                      ((existingUrl?.trim().isNotEmpty ?? false) ||
                          (_editingItem?.localImagePath?.trim().isNotEmpty ??
                              false)))
                    TextButton.icon(
                      onPressed: isBusy
                          ? null
                          : () {
                              setState(() {
                                _pickedImageBytes = null;
                                _pickedImageName = null;
                                _pickedImageMimeType = null;
                              });
                            },
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Batalkan Pilihan'),
                    ),
                  TextButton.icon(
                    onPressed: isBusy
                        ? null
                        : () {
                            setState(() {
                              _pickedImageBytes = null;
                              _pickedImageName = null;
                              _pickedImageMimeType = null;
                              _removeExistingImage = true;
                            });
                          },
                    style: TextButton.styleFrom(
                      foregroundColor: InventoryPalette.accentRose,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus Foto'),
                  ),
                ],
              ],
            );
          }),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: InventoryPalette.inputFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _FormColors.border),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  size: 16,
                  color: _FormColors.accentTeal,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Foto tersimpan aman dan tersinkron ke Supabase Storage.',
                    style: TextStyle(
                      fontSize: 12,
                      color: InventoryPalette.textMuted,
                    ),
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

class _AddCategoryButton extends StatefulWidget {
  const _AddCategoryButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_AddCategoryButton> createState() => _AddCategoryButtonState();
}

class _AddCategoryButtonState extends State<_AddCategoryButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 140),
        child: SizedBox(
          height: 50,
          width: 50,
          child: IconButton.filledTonal(
            tooltip: 'Tambah Kategori Baru',
            style: IconButton.styleFrom(
              backgroundColor: _FormColors.accentTeal.withValues(
                alpha: _hovered ? 0.20 : 0.12,
              ),
              foregroundColor: _FormColors.accentTeal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: widget.onPressed,
            icon: const Icon(Icons.add_rounded),
          ),
        ),
      ),
    );
  }
}

class _FormIntroBanner extends StatelessWidget {
  const _FormIntroBanner({required this.isEditMode});

  final bool isEditMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_FormColors.oceanDark, Color(0xFF134154)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _FormColors.oceanDark.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isEditMode
                  ? Icons.edit_document
                  : Icons.add_shopping_cart_rounded,
              color: const Color(0xFF5EEAD4),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditMode
                      ? 'Perbarui Informasi Produk'
                      : 'Registrasi Produk Gudang Baru',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEditMode
                      ? 'Ubah detail barang atau perbarui foto; stok diatur melalui transaksi.'
                      : 'Isi detail produk, tentukan batas stok minimum, dan unggah foto barang.',
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 12.5,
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

class _CardSectionTitle extends StatelessWidget {
  const _CardSectionTitle({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: _FormColors.oceanDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: InventoryPalette.textMuted,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationInfoRow extends StatelessWidget {
  const _LocationInfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: InventoryPalette.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _FormColors.oceanDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

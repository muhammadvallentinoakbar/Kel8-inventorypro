import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/models/item_model.dart';
import '../controllers/item_controller.dart';

/// Halaman Form Tambah dan Edit Barang.
class ItemFormPage extends StatefulWidget {
  const ItemFormPage({super.key});

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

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
  bool _removeExistingImage = false;

  ItemController get _controller => Get.find<ItemController>();
  bool get _isEditMode => _editingItem != null;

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
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = picked.name;
        _removeExistingImage = false;
      });
    } catch (e) {
      Get.snackbar(
        'Gagal Memilih Foto',
        'Tidak dapat mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $e',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  Future<void> _showAddCategoryDialog() async {
    final categoryNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final createdName = await Get.dialog<String>(
      AlertDialog(
        title: const Text('Tambah Kategori Baru'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: categoryNameController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Kategori',
              hintText: 'Contoh: Elektronik, ATK, Bahan Baku',
              border: OutlineInputBorder(),
            ),
            validator: (value) =>
                _controller.validateRequired(value, 'Nama kategori'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          FilledButton(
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
      return;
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
      imageBytes: _pickedImageBytes,
      imageFileName: _pickedImageName,
      removeExistingImage: _removeExistingImage,
    );

    if (saved != null && mounted) {
      Get.back(result: saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final existingUrl = _editingItem?.imageUrl;
    final hasExistingImage =
        !_removeExistingImage &&
        existingUrl != null &&
        existingUrl.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Barang' : 'Tambah Barang'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildImageSection(
                      colorScheme: colorScheme,
                      hasExistingImage: hasExistingImage,
                      existingUrl: existingUrl,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang *',
                        hintText: 'Contoh: Kertas A4 80gsm',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          _controller.validateRequired(value, 'Nama barang'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _skuController,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'SKU / Kode Barang *',
                        hintText: 'Contoh: KRT-A4-001',
                        prefixIcon: Icon(Icons.qr_code_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => _controller.validateRequired(
                        value,
                        'SKU atau kode barang',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Obx(() {
                      final categories = _controller.categories;
                      final validSelectedId =
                          categories.any((c) => c.id == _selectedCategoryId)
                          ? _selectedCategoryId
                          : null;

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: validSelectedId,
                              decoration: const InputDecoration(
                                labelText: 'Kategori',
                                prefixIcon: Icon(Icons.category_outlined),
                                border: OutlineInputBorder(),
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
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: 'Tambah Kategori Baru',
                            onPressed: _showAddCategoryDialog,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _unitController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Satuan *',
                        hintText: 'Contoh: pcs, box, rim, kg, unit',
                        prefixIcon: Icon(Icons.straighten_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          _controller.validateRequired(value, 'Satuan'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: _isEditMode
                                  ? 'Stok Saat Ini *'
                                  : 'Stok Awal *',
                              prefixIcon: const Icon(Icons.numbers_outlined),
                              border: const OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                _controller.validateNonNegativeInt(
                                  value,
                                  _isEditMode ? 'Stok' : 'Stok awal',
                                ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _minStockController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Stok Minimum *',
                              prefixIcon: Icon(Icons.warning_amber_outlined),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) => _controller
                                .validateNonNegativeInt(value, 'Stok minimum'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _rackController,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi Rak',
                        hintText: 'Contoh: Rak A-02',
                        prefixIcon: Icon(Icons.shelves),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Obx(
                      () => FilledButton.icon(
                        onPressed: _controller.isSubmitting.value
                            ? null
                            : _submit,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: _controller.isSubmitting.value
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _isEditMode ? 'Simpan Perubahan' : 'Simpan Barang',
                        ),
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

  Widget _buildImageSection({
    required ColorScheme colorScheme,
    required bool hasExistingImage,
    required String? existingUrl,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Foto Barang',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              height: 160,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: _pickedImageBytes != null
                  ? Image.memory(_pickedImageBytes!, fit: BoxFit.cover)
                  : hasExistingImage
                  ? Image.network(
                      existingUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                          color: colorScheme.outline,
                        ),
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.image_outlined,
                          size: 44,
                          color: colorScheme.outline,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Belum ada foto',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Kamera'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                ),
                if (_pickedImageBytes != null || hasExistingImage)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _pickedImageBytes = null;
                        _pickedImageName = null;
                        _removeExistingImage = true;
                      });
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus Foto'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

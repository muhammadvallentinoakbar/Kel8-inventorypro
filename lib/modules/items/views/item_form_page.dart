import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/item_model.dart';
import '../../../data/services/location_service.dart';
import '../../../widgets/inventory_navigation_sidebar.dart';
import '../../../widgets/item_image_box.dart';
import '../../../widgets/photo_drop_zone.dart';
import '../../../widgets/saas_motion.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../sync/controllers/sync_controller.dart';
import '../controllers/item_controller.dart';

/// Palet warna Premium Dark Luxury Black & Gold untuk halaman Tambah & Edit Barang.
class _FormColors {
  _FormColors._();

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

  static const Color inputBorder = Color(0xFF2B271F);
  static const Color emeraldSafe = Color(0xFF22C55E);
  static const Color roseAlert = Color(0xFFEF4444);

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF3CE68), Color(0xFFD4AF37), Color(0xFFA67C1E)],
  );

  static const TextStyle inputTextStyle = TextStyle(
    color: textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );
}

/// Halaman Form Tambah dan Edit Barang bertema **Premium Dark Luxury Black & Gold**
/// yang konsisten dengan Dashboard & Daftar Barang InventoryPro.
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
  bool _isPickingImage = false;
  bool _hasValidationFeedback = false;

  double? _latitude;
  double? _longitude;
  String? _locationAddress;
  String? _locationStreet;
  String? _locationVillage;
  String? _locationDistrict;
  String? _locationCity;
  String? _locationProvince;
  String? _locationCountry;
  String? _locationPostalCode;
  String? _locationWarning;
  bool _clearLocation = false;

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
    _locationPostalCode = _editingItem?.locationPostalCode;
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

  ThemeData _buildLuxuryDarkTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _FormColors.bgPrimary,
      canvasColor: _FormColors.cardBg,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: _FormColors.goldPrimary,
        onPrimary: _FormColors.bgPrimary,
        secondary: _FormColors.goldHighlight,
        surface: _FormColors.cardBg,
        onSurface: _FormColors.textPrimary,
        error: const Color(0xFFFCA5A5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: _FormColors.goldHighlight,
        selectionColor: _FormColors.goldPrimary.withValues(alpha: 0.28),
        selectionHandleColor: _FormColors.goldHighlight,
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPickingImage || _controller.isSubmitting.value) return;
    _isPickingImage = true;
    try {
      final result = await _controller.pickItemPhoto(source, context: context);
      if (result == null || !mounted) return;

      setState(() {
        _pickedImageBytes = result.bytes;
        _pickedImageName = result.fileName;
        _pickedImageMimeType = result.mimeType;
        _removeExistingImage = false;
      });
    } finally {
      _isPickingImage = false;
    }
  }

  void _handleDroppedFile(Uint8List bytes, String fileName) {
    if (_isPickingImage || _controller.isSubmitting.value) return;
    final validated = _controller.validateDroppedPhoto(
      bytes: bytes,
      fileName: fileName,
    );
    if (validated == null || !mounted) return;
    setState(() {
      _pickedImageBytes = validated.bytes;
      _pickedImageName = validated.fileName;
      _pickedImageMimeType = validated.mimeType;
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
      _locationCountry = result.country;
      _locationPostalCode = result.postalCode;
      _locationAddress = result.formattedAddress.isNotEmpty
          ? result.formattedAddress
          : null;
      _locationWarning = result.geocodingWarning;
      _clearLocation = false;
    });
  }

  Future<void> _retryReverseGeocoding() async {
    final lat = _latitude;
    final lon = _longitude;
    if (lat == null || lon == null) {
      await _fetchLocation();
      return;
    }
    final result = await _controller.retryReverseGeocoding(lat, lon);
    if (result == null || !mounted) return;

    setState(() {
      _locationStreet = result.street;
      _locationVillage = result.village;
      _locationDistrict = result.district;
      _locationCity = result.city;
      _locationProvince = result.province;
      _locationCountry = result.country;
      _locationPostalCode = result.postalCode;
      _locationAddress = result.formattedAddress.isNotEmpty
          ? result.formattedAddress
          : null;
      _locationWarning = result.geocodingWarning;
      _clearLocation = false;
    });
  }

  Future<void> _showLocationOnMap() async {
    final lat = _latitude;
    final lon = _longitude;
    if (lat == null || lon == null) return;

    final osmUri = LocationService.buildOpenStreetMapUri(lat, lon);
    final googleMapsUri = LocationService.buildGoogleMapsUri(lat, lon);
    final addressText =
        _locationAddress ??
        '${lat.toStringAsFixed(6)}, ${lon.toStringAsFixed(6)}';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Theme(
        data: _buildLuxuryDarkTheme(dialogContext),
        child: AlertDialog(
          backgroundColor: _FormColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _FormColors.goldPrimary.withValues(alpha: 0.30),
            ),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.map_rounded,
                color: _FormColors.goldHighlight,
                size: 22,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Lihat Lokasi pada Peta',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _FormColors.textPrimary,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _FormColors.cardInner,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _FormColors.goldPrimary.withValues(alpha: 0.22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: _FormColors.goldHighlight,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${lat.toStringAsFixed(6)}, ${lon.toStringAsFixed(6)}',
                          style: const TextStyle(
                            color: _FormColors.goldHighlight,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      addressText,
                      style: const TextStyle(
                        color: _FormColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _FormColors.goldPrimary,
                  foregroundColor: _FormColors.bgPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  await launchUrl(osmUri, mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.public_rounded, size: 18),
                label: const Text(
                  'Buka di OpenStreetMap',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: _goldOutlineButtonStyle(),
                onPressed: () async {
                  await launchUrl(
                    googleMapsUri,
                    mode: LaunchMode.externalApplication,
                  );
                },
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text(
                  'Buka di Google Maps',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: TextButton.styleFrom(
                foregroundColor: _FormColors.textSecondary,
              ),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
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
        builder: (dialogContext) => Theme(
          data: _buildLuxuryDarkTheme(dialogContext),
          child: AlertDialog(
            backgroundColor: _FormColors.cardBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: _FormColors.goldPrimary.withValues(alpha: 0.28),
              ),
            ),
            title: const Text(
              'Ganti Lokasi Penyimpanan?',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: _FormColors.textPrimary,
              ),
            ),
            content: Text(
              'Lokasi penyimpanan saat ini berisi "$existingManual". '
              'Apakah Anda setuju menggantinya dengan alamat GPS "$candidate"?',
              style: const TextStyle(color: _FormColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                style: TextButton.styleFrom(
                  foregroundColor: _FormColors.textSecondary,
                ),
                child: const Text('Pertahankan'),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: _FormColors.goldGradient,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: _FormColors.bgPrimary,
                    shadowColor: Colors.transparent,
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text(
                    'Gunakan Alamat GPS',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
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
      _locationCountry = null;
      _locationPostalCode = null;
      _locationWarning = null;
      _clearLocation = true;
    });
    _controller.locationErrorMessage.value = null;
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = _authController;
    if (auth == null) return;

    final shouldLogout = await Get.dialog<bool>(
      Theme(
        data: _buildLuxuryDarkTheme(context),
        child: AlertDialog(
          backgroundColor: _FormColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _FormColors.goldPrimary.withValues(alpha: 0.28),
            ),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.logout_rounded,
                color: _FormColors.goldHighlight,
                size: 22,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Konfirmasi Logout',
                  style: TextStyle(
                    color: _FormColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari InventoryPro?',
            style: TextStyle(color: _FormColors.textSecondary, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              style: TextButton.styleFrom(
                foregroundColor: _FormColors.textSecondary,
              ),
              child: const Text('Batal'),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: _FormColors.goldGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: _FormColors.bgPrimary,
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

  Future<void> _showPhotoSourceSheet() async {
    await Get.bottomSheet<void>(
      Theme(
        data: _buildLuxuryDarkTheme(context),
        child: SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: _FormColors.cardBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border(
                top: BorderSide(
                  color: _FormColors.goldPrimary.withValues(alpha: 0.35),
                ),
              ),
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
                    color: _FormColors.goldPrimary.withValues(alpha: 0.38),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 8),
                  title: Text(
                    'Pilih Sumber Foto',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _FormColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Format JPG, PNG, atau WEBP (maks. 5 MB)',
                    style: TextStyle(color: _FormColors.textSecondary),
                  ),
                ),
                Divider(
                  height: 8,
                  color: _FormColors.goldPrimary.withValues(alpha: 0.16),
                ),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: _FormColors.cardInner,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _FormColors.goldPrimary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: _FormColors.goldHighlight,
                    ),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _FormColors.textPrimary,
                    ),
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
                      color: _FormColors.cardInner,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _FormColors.goldPrimary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: _FormColors.goldPrimary,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _FormColors.textPrimary,
                    ),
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
      ),
    );
  }

  Future<void> _showAddCategoryDialog() async {
    final categoryNameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final createdName = await Get.dialog<String>(
      Theme(
        data: _buildLuxuryDarkTheme(context),
        child: AlertDialog(
          backgroundColor: _FormColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _FormColors.goldPrimary.withValues(alpha: 0.28),
            ),
          ),
          title: const Text(
            'Tambah Kategori Baru',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: _FormColors.textPrimary,
            ),
          ),
          content: Form(
            key: formKey,
            child: SaasFocusField(
              focusColor: _FormColors.goldPrimary,
              child: TextFormField(
                controller: categoryNameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: _FormColors.inputTextStyle,
                cursorColor: _FormColors.goldHighlight,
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
            TextButton(
              onPressed: () => Get.back(),
              style: TextButton.styleFrom(
                foregroundColor: _FormColors.textSecondary,
              ),
              child: const Text('Batal'),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: _FormColors.goldGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: _FormColors.bgPrimary,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: () {
                  if (formKey.currentState?.validate() ?? false) {
                    Get.back(result: categoryNameController.text.trim());
                  }
                },
                child: const Text(
                  'Simpan',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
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
      locationPostalCode: _locationPostalCode,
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
      Theme(
        data: _buildLuxuryDarkTheme(context),
        child: AlertDialog(
          backgroundColor: _FormColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: _FormColors.goldPrimary.withValues(alpha: 0.30),
            ),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: InventoryPalette.accentEmerald.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: InventoryPalette.accentEmerald.withValues(
                      alpha: 0.45,
                    ),
                  ),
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
                  color: _FormColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                saved.synced
                    ? 'Perubahan pada "${saved.name}" (${saved.sku}) berhasil disimpan & disinkronkan.'
                    : 'Perubahan pada "${saved.name}" (${saved.sku}) berhasil disimpan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _FormColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: _FormColors.goldGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: _FormColors.bgPrimary,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Get.back(),
                    child: const Text(
                      'OK',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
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
        color: _FormColors.textSecondary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: const TextStyle(
        color: _FormColors.goldHighlight,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: Color(0xFF71717A), fontSize: 13.5),
      helperStyle: const TextStyle(
        color: _FormColors.textSecondary,
        fontSize: 11.5,
      ),
      errorStyle: const TextStyle(
        color: Color(0xFFFCA5A5),
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(prefixIcon, size: 20, color: _FormColors.goldPrimary),
      filled: true,
      fillColor: _FormColors.cardInner,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _FormColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _FormColors.inputBorder),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(
          color: _FormColors.inputBorder.withValues(alpha: 0.6),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _FormColors.goldHighlight,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFF87171), width: 1.5),
      ),
    );
  }

  ButtonStyle _goldOutlineButtonStyle() {
    return OutlinedButton.styleFrom(
      backgroundColor: _FormColors.cardInner,
      foregroundColor: _FormColors.goldHighlight,
      disabledForegroundColor: _FormColors.textSecondary,
      side: BorderSide(color: _FormColors.goldPrimary.withValues(alpha: 0.34)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildSidebar({required bool isDrawer}) {
    return Obx(
      () => InventoryNavigationSidebar(
        activeRoute: _isEditMode ? Routes.items : Routes.itemForm,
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
    final existingUrl = _editingItem?.imageUrl;
    final existingLocalPath = _editingItem?.localImagePath;
    final hasExistingImage =
        !_removeExistingImage &&
        ((existingUrl != null && existingUrl.trim().isNotEmpty) ||
            (existingLocalPath != null && existingLocalPath.trim().isNotEmpty));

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
            backgroundColor: _FormColors.bgPrimary,
            drawer: showPermanentSidebar
                ? null
                : Drawer(
                    width: 276,
                    backgroundColor: _FormColors.sidebarBg,
                    surfaceTintColor: Colors.transparent,
                    child: SafeArea(child: _buildSidebar(isDrawer: true)),
                  ),
            appBar: AppBar(
              backgroundColor: _FormColors.sidebarBg,
              foregroundColor: _FormColors.textPrimary,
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
                            key: const ValueKey('item_form_drawer_button'),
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
                  color: _FormColors.goldPrimary.withValues(alpha: 0.16),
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
                          _FormColors.goldHighlight,
                          _FormColors.goldPrimary,
                          _FormColors.goldDeep,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _FormColors.goldHighlight.withValues(
                          alpha: 0.45,
                        ),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(
                      _isEditMode
                          ? Icons.edit_note_rounded
                          : Icons.add_box_rounded,
                      size: 19,
                      color: _FormColors.bgPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditMode ? 'Edit Barang' : 'Tambah Barang',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16.5,
                            color: _FormColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (screenWidth >= 520)
                          const Text(
                            'Formulir Produk & Lokasi Gudang InventoryPro',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _FormColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showPermanentSidebar)
                  Container(
                    key: const ValueKey('item_form_desktop_sidebar'),
                    width: 256,
                    decoration: BoxDecoration(
                      color: _FormColors.sidebarBg,
                      border: Border(
                        right: BorderSide(
                          color: _FormColors.goldPrimary.withValues(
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
                        top: -130,
                        right: -110,
                        child: IgnorePointer(
                          child: Container(
                            width: 300,
                            height: 300,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  _FormColors.goldPrimary.withValues(
                                    alpha: 0.045,
                                  ),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SafeArea(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final w = constraints.maxWidth;
                            final isWide = w >= 860;
                            final isTwoColInputs = w >= 1000;
                            final isNarrowPhone = w < 480;
                            final hPad = w >= 1140
                                ? 28.0
                                : (w >= 640 ? 22.0 : 16.0);

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: SingleChildScrollView(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: hPad,
                                      vertical: 20,
                                    ),
                                    child: Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 1520,
                                        ),
                                        child: Form(
                                          key: _formKey,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              SaasEntrance(
                                                child: _FormIntroBanner(
                                                  isEditMode: _isEditMode,
                                                  onNavigateDashboard: () =>
                                                      Get.offAllNamed(
                                                        Routes.dashboard,
                                                      ),
                                                  onNavigateItems: () =>
                                                      Get.toNamed(Routes.items),
                                                ),
                                              ),
                                              const SizedBox(height: 18),
                                              if (isWide)
                                                Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      flex: 4,
                                                      child: SaasEntrance(
                                                        delay: const Duration(
                                                          milliseconds: 60,
                                                        ),
                                                        child:
                                                            _buildImageSection(
                                                          hasExistingImage:
                                                              hasExistingImage,
                                                          existingUrl:
                                                              existingUrl,
                                                          previewHeight: 230,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 20),
                                                    Expanded(
                                                      flex: 8,
                                                      child: SaasEntrance(
                                                        delay: const Duration(
                                                          milliseconds: 110,
                                                        ),
                                                        child:
                                                            _buildDetailsColumn(
                                                          isTwoColInputs:
                                                              isTwoColInputs,
                                                          isNarrowPhone:
                                                              isNarrowPhone,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              else ...[
                                                SaasEntrance(
                                                  delay: const Duration(
                                                    milliseconds: 60,
                                                  ),
                                                  child: _buildImageSection(
                                                    hasExistingImage:
                                                        hasExistingImage,
                                                    existingUrl: existingUrl,
                                                    previewHeight: 190,
                                                  ),
                                                ),
                                                const SizedBox(height: 16),
                                                SaasEntrance(
                                                  delay: const Duration(
                                                    milliseconds: 110,
                                                  ),
                                                  child: _buildDetailsColumn(
                                                    isTwoColInputs: false,
                                                    isNarrowPhone:
                                                        isNarrowPhone,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _buildPinnedActionBar(
                                  hPad: hPad,
                                  isNarrowPhone: isNarrowPhone,
                                ),
                              ],
                            );
                          },
                        ),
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

  Widget _buildDetailsColumn({
    required bool isTwoColInputs,
    required bool isNarrowPhone,
  }) {
    final nameField = SaasFocusField(
      focusColor: _FormColors.goldPrimary,
      child: TextFormField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        style: _FormColors.inputTextStyle,
        cursorColor: _FormColors.goldHighlight,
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
      focusColor: _FormColors.goldPrimary,
      child: TextFormField(
        controller: _skuController,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.next,
        style: _FormColors.inputTextStyle,
        cursorColor: _FormColors.goldHighlight,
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
                  focusColor: _FormColors.goldPrimary,
                  child: DropdownButtonFormField<String?>(
                    initialValue: validSelectedId,
                    dropdownColor: _FormColors.cardBg,
                    iconEnabledColor: _FormColors.goldHighlight,
                    style: _FormColors.inputTextStyle,
                    decoration: _buildInputDecoration(
                      label: 'Kategori',
                      prefixIcon: Icons.category_outlined,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text(
                          'Tanpa Kategori',
                          style: TextStyle(color: _FormColors.textSecondary),
                        ),
                      ),
                      ...categories.map(
                        (category) => DropdownMenuItem<String?>(
                          value: category.id,
                          child: Text(
                            category.name,
                            style: const TextStyle(
                              color: _FormColors.textPrimary,
                            ),
                          ),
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
                            color: _FormColors.goldPrimary.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _FormColors.goldPrimary.withValues(
                                alpha: 0.32,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 14,
                                color: _FormColors.goldHighlight,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Kategori dipilih: $selectedCatName',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _FormColors.goldHighlight,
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
      focusColor: _FormColors.goldPrimary,
      child: TextFormField(
        controller: _unitController,
        textInputAction: TextInputAction.next,
        style: _FormColors.inputTextStyle,
        cursorColor: _FormColors.goldHighlight,
        decoration: _buildInputDecoration(
          label: 'Satuan *',
          hint: 'Contoh: pcs, box, rim, kg, unit',
          prefixIcon: Icons.straighten_outlined,
        ),
        validator: (value) => _controller.validateRequired(value, 'Satuan'),
      ),
    );

    final stockField = SaasFocusField(
      focusColor: _FormColors.goldPrimary,
      child: TextFormField(
        controller: _stockController,
        readOnly: _isEditMode,
        enabled: !_isEditMode,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        style: _isEditMode
            ? const TextStyle(
                color: _FormColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              )
            : _FormColors.inputTextStyle,
        cursorColor: _FormColors.goldHighlight,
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
      focusColor: _FormColors.goldPrimary,
      child: TextFormField(
        controller: _minStockController,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        style: _FormColors.inputTextStyle,
        cursorColor: _FormColors.goldHighlight,
        decoration: _buildInputDecoration(
          label: 'Stok Minimum *',
          prefixIcon: Icons.warning_amber_outlined,
        ),
        validator: (value) =>
            _controller.validateNonNegativeInt(value, 'Stok minimum'),
      ),
    );

    final rackField = SaasFocusField(
      focusColor: _FormColors.goldPrimary,
      child: TextFormField(
        controller: _rackController,
        textInputAction: TextInputAction.done,
        style: _FormColors.inputTextStyle,
        cursorColor: _FormColors.goldHighlight,
        decoration: _buildInputDecoration(
          label: 'Lokasi Rak / Penyimpanan',
          hint: 'Contoh: Rak A-02 atau Gudang Utama',
          prefixIcon: Icons.shelves,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Card 1: Identitas & Kategori Barang
        _LuxuryFormCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardSectionTitle(
                icon: Icons.inventory_2_outlined,
                color: _FormColors.goldHighlight,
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
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Card 2: Stok, Lokasi Rak, & Panel GPS
        _LuxuryFormCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardSectionTitle(
                icon: Icons.warehouse_outlined,
                color: _FormColors.goldPrimary,
                title: 'Stok & Lokasi Penyimpanan',
                subtitle:
                    'Atur jumlah stok, batas minimum peringatan, lokasi rak, dan GPS',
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
            ],
          ),
        ),

        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: _hasValidationFeedback
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF281316),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _FormColors.roseAlert.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: Color(0xFFFCA5A5),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Periksa kembali kolom wajib yang ditandai merah sebelum menyimpan.',
                            style: TextStyle(
                              color: Color(0xFFFEE2E2),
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
      ],
    );
  }

  Widget _buildPinnedActionBar({
    required double hPad,
    required bool isNarrowPhone,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _FormColors.sidebarBg,
        border: Border(
          top: BorderSide(
            color: _FormColors.goldPrimary.withValues(alpha: 0.18),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1520),
          child: Obx(() {
            final isBusy = _controller.isSubmitting.value;
            final isUploading = _controller.isUploadingPhoto.value;
            final label = isUploading
                ? 'Mengunggah Foto...'
                : isBusy
                ? 'Menyimpan...'
                : _isEditMode
                ? 'Simpan Perubahan'
                : 'Simpan Barang';

            final cancelBtn = OutlinedButton.icon(
              onPressed: isBusy ? null : () => Get.back(),
              style: OutlinedButton.styleFrom(
                foregroundColor: _FormColors.textSecondary,
                backgroundColor: _FormColors.cardInner,
                side: BorderSide(
                  color: _FormColors.goldPrimary.withValues(alpha: 0.22),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              icon: const Icon(Icons.close_rounded, size: 17),
              label: const Text(
                'Batal',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            );

            final saveBtn = SaasActionButton(
              onPressed: _submit,
              isLoading: isBusy,
              backgroundColor: _FormColors.goldPrimary,
              foregroundColor: _FormColors.bgPrimary,
              gradient: _FormColors.goldGradient,
              borderRadius: 13,
              verticalPadding: 14.5,
              icon: Icons.save_outlined,
              label: label,
            );

            if (isNarrowPhone) {
              return Row(
                children: [
                  cancelBtn,
                  const SizedBox(width: 10),
                  Expanded(child: saveBtn),
                ],
              );
            }

            return Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 16,
                  color: _FormColors.goldHighlight,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Pastikan SKU unik & batas stok minimum sesuai kebutuhan gudang.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _FormColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                cancelBtn,
                const SizedBox(width: 10),
                saveBtn,
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildGpsLocationPanel() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _FormColors.cardInner,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _FormColors.goldPrimary.withValues(alpha: 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8.5),
                decoration: BoxDecoration(
                  color: _FormColors.goldPrimary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: _FormColors.goldPrimary.withValues(alpha: 0.28),
                  ),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: _FormColors.goldHighlight,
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
                        color: _FormColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Catat koordinat GPS dan alamat otomatis tanpa menimpa input manual.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _FormColors.textSecondary,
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
                      color: _FormColors.bgSecondary,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _FormColors.goldPrimary.withValues(alpha: 0.26),
                      ),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _FormColors.goldHighlight,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Mengambil koordinat GPS & mengonversi alamat...',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _FormColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_hasLocationData &&
                    (errorText == null || errorText.trim().isEmpty) &&
                    (_locationWarning == null ||
                        _locationWarning!.trim().isEmpty))
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E261A),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _FormColors.emeraldSafe.withValues(alpha: 0.42),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.gps_fixed_rounded,
                          size: 16,
                          color: Color(0xFF4ADE80),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Lokasi GPS Berhasil Ditemukan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF4ADE80),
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
                          ? const Color(0xFF251E0D)
                          : const Color(0xFF281316),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _hasLocationData
                            ? _FormColors.goldPrimary.withValues(alpha: 0.40)
                            : _FormColors.roseAlert.withValues(alpha: 0.42),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          _hasLocationData
                              ? Icons.warning_amber_rounded
                              : Icons.error_outline_rounded,
                          size: 16,
                          color: _hasLocationData
                              ? _FormColors.goldHighlight
                              : const Color(0xFFFCA5A5),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorText,
                            style: TextStyle(
                              fontSize: 12,
                              color: _hasLocationData
                                  ? _FormColors.goldHighlight
                                  : const Color(0xFFFEE2E2),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: disabled
                              ? null
                              : (_hasLocationData
                                    ? _retryReverseGeocoding
                                    : _fetchLocation),
                          style: TextButton.styleFrom(
                            foregroundColor: _FormColors.goldHighlight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 14),
                          label: const Text(
                            'Coba Lagi',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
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
                      color: const Color(0xFF251E0D),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: _FormColors.goldPrimary.withValues(alpha: 0.40),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: _FormColors.goldHighlight,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _locationWarning!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _FormColors.goldHighlight,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: disabled ? null : _retryReverseGeocoding,
                          style: TextButton.styleFrom(
                            foregroundColor: _FormColors.goldHighlight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 14),
                          label: const Text(
                            'Coba Lagi',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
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
                      color: _FormColors.bgSecondary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _FormColors.goldPrimary.withValues(alpha: 0.22),
                      ),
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
                          value:
                              (_locationStreet != null &&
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
                            isLast:
                                (_locationCountry == null ||
                                    _locationCountry!.trim().isEmpty) &&
                                (_locationPostalCode == null ||
                                    _locationPostalCode!.trim().isEmpty) &&
                                (_locationAddress == null ||
                                    _locationAddress!.trim().isEmpty),
                          ),
                        if (_locationCountry != null &&
                            _locationCountry!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Negara',
                            value: _locationCountry!,
                            isLast:
                                (_locationPostalCode == null ||
                                    _locationPostalCode!.trim().isEmpty) &&
                                (_locationAddress == null ||
                                    _locationAddress!.trim().isEmpty),
                          ),
                        if (_locationPostalCode != null &&
                            _locationPostalCode!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Kode Pos',
                            value: _locationPostalCode!,
                            isLast:
                                _locationAddress == null ||
                                _locationAddress!.trim().isEmpty,
                          ),
                        if (_locationAddress != null &&
                            _locationAddress!.trim().isNotEmpty)
                          _LocationInfoRow(
                            label: 'Alamat Lengkap',
                            value: _locationAddress!,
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
                        style: _goldOutlineButtonStyle(),
                        icon: const Icon(Icons.my_location_rounded, size: 18),
                        label: const Text(
                          'Ambil Lokasi Sekarang',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )
                    else ...[
                      OutlinedButton.icon(
                        onPressed: disabled ? null : _fetchLocation,
                        style: _goldOutlineButtonStyle(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(
                          'Ambil Ulang Lokasi',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (_latitude != null && _longitude != null)
                        OutlinedButton.icon(
                          onPressed: disabled ? null : _showLocationOnMap,
                          style: _goldOutlineButtonStyle(),
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: const Text(
                            'Lihat Lokasi pada Peta',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      if (_locationAddress != null &&
                          _locationAddress!.trim().isNotEmpty)
                        OutlinedButton.icon(
                          onPressed: disabled
                              ? null
                              : _applyLocationToRackField,
                          style: _goldOutlineButtonStyle(),
                          icon: const Icon(
                            Icons.content_paste_go_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Salin ke Lokasi Rak',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      TextButton.icon(
                        onPressed: disabled ? null : _clearGpsLocation,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFFCA5A5),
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

    return _LuxuryFormCard(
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
                    color: _FormColors.goldHighlight,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Foto Barang',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _FormColors.textPrimary,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _FormColors.cardInner,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _FormColors.goldPrimary.withValues(alpha: 0.24),
                  ),
                ),
                child: const Text(
                  'JPG, PNG, WEBP • Maks. 5 MB',
                  style: TextStyle(
                    color: _FormColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Obx(() {
            final isBusy = _controller.isSubmitting.value;
            return PhotoDropZone(
              key: const ValueKey('item_photo_drop_zone'),
              enabled: !isBusy,
              onTapPick: _showPhotoSourceSheet,
              onFileDropped: _handleDroppedFile,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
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
                      borderRadius: 12,
                      placeholderIconSize: 42,
                      emptyLabel: 'Belum ada foto',
                      backgroundColor: _FormColors.bgSecondary,
                      borderColor: _FormColors.goldPrimary.withValues(
                        alpha: 0.20,
                      ),
                      placeholderIconColor: _FormColors.goldPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_upload_outlined,
                        size: 15,
                        color: _FormColors.goldHighlight,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Seret & lepas foto ke area ini atau klik untuk pilih',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _FormColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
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
                    style: _goldOutlineButtonStyle(),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text(
                      'Kamera',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    style: _goldOutlineButtonStyle(),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text(
                      'Galeri',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ] else ...[
                  OutlinedButton.icon(
                    onPressed: isBusy ? null : _showPhotoSourceSheet,
                    style: _goldOutlineButtonStyle(),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: const Text(
                      'Ganti Foto',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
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
                      style: TextButton.styleFrom(
                        foregroundColor: _FormColors.goldHighlight,
                      ),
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
                      foregroundColor: const Color(0xFFFCA5A5),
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
              color: _FormColors.cardInner,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _FormColors.goldPrimary.withValues(alpha: 0.16),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: _FormColors.emeraldSafe,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Foto tersimpan aman dan tersinkron ke Supabase Storage.',
                    style: TextStyle(
                      fontSize: 12,
                      color: _FormColors.textSecondary,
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

class _LuxuryFormCard extends StatelessWidget {
  const _LuxuryFormCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_FormColors.cardBg, _FormColors.bgSecondary],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _FormColors.goldPrimary.withValues(alpha: 0.18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LuxuryAppBarIconButton extends StatefulWidget {
  const _LuxuryAppBarIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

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
                ? _FormColors.goldPrimary.withValues(alpha: 0.14)
                : _FormColors.bgSecondary,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _FormColors.goldPrimary.withValues(
                alpha: _hovered ? 0.45 : 0.18,
              ),
            ),
          ),
          child: Icon(
            widget.icon,
            size: 18,
            color: _FormColors.goldHighlight,
          ),
        ),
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
        scale: _hovered ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 140),
        child: Container(
          height: 50,
          width: 50,
          decoration: BoxDecoration(
            color: _hovered
                ? _FormColors.goldPrimary.withValues(alpha: 0.18)
                : _FormColors.cardInner,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: _FormColors.goldPrimary.withValues(
                alpha: _hovered ? 0.58 : 0.30,
              ),
            ),
          ),
          child: IconButton(
            tooltip: 'Tambah Kategori Baru',
            onPressed: widget.onPressed,
            color: _FormColors.goldHighlight,
            icon: const Icon(Icons.add_rounded),
          ),
        ),
      ),
    );
  }
}

class _FormIntroBanner extends StatelessWidget {
  const _FormIntroBanner({
    required this.isEditMode,
    required this.onNavigateDashboard,
    required this.onNavigateItems,
  });

  final bool isEditMode;
  final VoidCallback onNavigateDashboard;
  final VoidCallback onNavigateItems;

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
            _FormColors.bgSecondary,
            Color(0xFF1A160D),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _FormColors.goldPrimary.withValues(alpha: 0.22),
          width: 1.0,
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
                    _FormColors.bgPrimary.withValues(alpha: 0.90),
                    _FormColors.bgSecondary.withValues(alpha: 0.72),
                    const Color(0xFF1B160C).withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _FormColors.goldHighlight,
                        _FormColors.goldPrimary,
                        _FormColors.goldDeep,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _FormColors.goldHighlight.withValues(alpha: 0.45),
                      width: 0.8,
                    ),
                  ),
                  child: Icon(
                    isEditMode
                        ? Icons.edit_document
                        : Icons.add_shopping_cart_rounded,
                    color: _FormColors.bgPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: onNavigateDashboard,
                            child: const Text(
                              'Dashboard',
                              style: TextStyle(
                                color: _FormColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Text(
                            '/',
                            style: TextStyle(
                              color: _FormColors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: onNavigateItems,
                            child: const Text(
                              'Katalog',
                              style: TextStyle(
                                color: _FormColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              text: '/  ',
                              style: const TextStyle(
                                color: _FormColors.textSecondary,
                                fontSize: 11.5,
                              ),
                              children: [
                                TextSpan(
                                  text: isEditMode
                                      ? 'Edit Barang'
                                      : 'Tambah Barang',
                                  style: const TextStyle(
                                    color: _FormColors.goldHighlight,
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
                      Text(
                        isEditMode
                            ? 'Perbarui Informasi Produk'
                            : 'Registrasi Produk Gudang Baru',
                        style: const TextStyle(
                          color: _FormColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 17.5,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isEditMode
                            ? 'Ubah detail barang atau perbarui foto; stok diatur melalui transaksi.'
                            : 'Isi detail produk, tentukan batas stok minimum, catat lokasi GPS, dan unggah foto barang.',
                        style: const TextStyle(
                          color: _FormColors.textSecondary,
                          fontSize: 12.5,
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
          padding: const EdgeInsets.all(8.5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: color.withValues(alpha: 0.28)),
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
                  color: _FormColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _FormColors.textSecondary,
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
                color: _FormColors.textSecondary,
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
                color: _FormColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

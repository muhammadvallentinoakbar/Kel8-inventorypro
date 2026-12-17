import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'permission_service.dart';

/// Hasil pemilihan dan validasi foto barang.
class PickedImageResult {
  const PickedImageResult({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;
}

/// Exception khusus ketika validasi atau akses foto gagal.
class ImageSelectionException implements Exception {
  const ImageSelectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service terpisah untuk mengambil dan memvalidasi foto dari kamera atau galeri.
class ImagePickerService {
  ImagePickerService({
    ImagePicker? picker,
    this.permissionService,
  }) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final PermissionService? permissionService;

  PermissionService? get _resolvedPermissionService {
    if (permissionService != null) return permissionService;
    if (Get.isRegistered<PermissionService>()) {
      return Get.find<PermissionService>();
    }
    return null;
  }

  /// Batas maksimal ukuran file foto (5 MB).
  static const int maxFileSizeBytes = 5 * 1024 * 1024;

  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  /// Mengambil gambar dari [source] (kamera atau galeri), memeriksa izin terlebih
  /// dahulu melalui [PermissionService], lalu memvalidasi format dan ukuran file.
  /// Mengembalikan `null` jika izin ditolak atau pengguna membatalkan.
  Future<PickedImageResult?> pickAndValidateImage(
    ImageSource source, {
    BuildContext? context,
  }) async {
    final permissionService = _resolvedPermissionService;
    if (permissionService != null) {
      final hasPermission = source == ImageSource.camera
          ? await permissionService.ensureCameraPermission(context: context)
          : await permissionService.ensureGalleryPermission(context: context);
      if (!hasPermission) {
        return null;
      }
    }

    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1280,
      );
    } on PlatformException catch (e) {
      throw ImageSelectionException(_mapPlatformError(e, source));
    } catch (e) {
      throw ImageSelectionException(
        'Tidak dapat mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $e',
      );
    }

    // Pengguna membatalkan pemilihan foto.
    if (picked == null) {
      return null;
    }

    final bytes = await picked.readAsBytes();
    final fileName = picked.name.trim().isEmpty
        ? 'item_${DateTime.now().millisecondsSinceEpoch}.jpg'
        : picked.name.trim();

    return validateImageBytes(bytes: bytes, fileName: fileName);
  }

  /// Memvalidasi ukuran dan tipe file gambar berdasarkan ekstensi dan header byte.
  PickedImageResult validateImageBytes({
    required Uint8List bytes,
    required String fileName,
  }) {
    if (bytes.isEmpty) {
      throw const ImageSelectionException(
        'File gambar kosong atau tidak dapat dibaca.',
      );
    }

    if (bytes.length > maxFileSizeBytes) {
      final sizeMb = (bytes.length / (1024 * 1024)).toStringAsFixed(1);
      throw ImageSelectionException(
        'Ukuran foto terlalu besar ($sizeMb MB). Maksimal ukuran foto adalah 5 MB.',
      );
    }

    final detectedMime = _detectMimeFromBytes(bytes);
    final extension = _extractExtension(fileName);

    if (detectedMime != null) {
      final normalizedName = extension != null && allowedExtensions.contains(extension)
          ? fileName
          : '$fileName.${_extensionForMime(detectedMime)}';
      return PickedImageResult(
        bytes: bytes,
        fileName: normalizedName,
        mimeType: detectedMime,
      );
    }

    if (extension == null || !allowedExtensions.contains(extension)) {
      throw const ImageSelectionException(
        'Format file tidak didukung. Gunakan gambar JPG, JPEG, PNG, atau WEBP.',
      );
    }

    throw const ImageSelectionException(
      'File yang dipilih bukan gambar valid (JPG, PNG, atau WEBP).',
    );
  }

  String? _extractExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == fileName.length - 1) {
      return null;
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  String? _detectMimeFromBytes(Uint8List bytes) {
    // JPEG: FF D8 FF
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }
    // WEBP: "RIFF" .... "WEBP"
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  String _extensionForMime(String mimeType) {
    return switch (mimeType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
  }

  String _mapPlatformError(PlatformException e, ImageSource source) {
    final code = e.code.toLowerCase();
    if (code.contains('camera_access_denied')) {
      return 'Izin kamera ditolak. Aktifkan izin kamera di pengaturan perangkat.';
    }
    if (code.contains('photo_access_denied')) {
      return 'Izin akses galeri ditolak. Aktifkan izin foto di pengaturan perangkat.';
    }
    if (code.contains('no_available_camera')) {
      return 'Kamera tidak tersedia pada perangkat atau browser ini.';
    }
    return 'Gagal mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}: ${e.message ?? e.code}';
  }
}

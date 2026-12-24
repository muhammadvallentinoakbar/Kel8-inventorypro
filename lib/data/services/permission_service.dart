import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:permission_handler/permission_handler.dart' show PermissionStatus, PermissionStatusGetters;

import '../../core/theme/inventory_palette.dart';
import '../../widgets/luxury_toast.dart';

/// Jenis izin perangkat yang dikelola oleh [PermissionService].
enum AppPermissionType { camera, gallery, locationWhenInUse }

/// Abstraksi driver izin perangkat agar mudah diuji pada unit test maupun widget test.
abstract class PermissionDriver {
  Future<PermissionStatus> checkStatus(AppPermissionType type);

  Future<PermissionStatus> request(AppPermissionType type);

  Future<bool> openAppSettings();
}

/// Implementasi default [PermissionDriver] menggunakan package `permission_handler`.
class FlutterPermissionDriver implements PermissionDriver {
  const FlutterPermissionDriver();

  ph.Permission _mapPermission(AppPermissionType type) {
    return switch (type) {
      AppPermissionType.camera => ph.Permission.camera,
      AppPermissionType.gallery => ph.Permission.photos,
      AppPermissionType.locationWhenInUse => ph.Permission.locationWhenInUse,
    };
  }

  bool get _isMobilePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Future<PermissionStatus> checkStatus(AppPermissionType type) async {
    if (!_isMobilePlatform) {
      // Pada web/desktop, delegasikan prompt ke API browser atau OS terkait.
      return PermissionStatus.granted;
    }
    if (type == AppPermissionType.gallery &&
        defaultTargetPlatform == TargetPlatform.android) {
      // image_picker memanfaatkan Android System Photo Picker tanpa izin penyimpanan luas.
      return PermissionStatus.granted;
    }
    try {
      return await _mapPermission(type).status;
    } on MissingPluginException {
      return PermissionStatus.granted;
    } on UnimplementedError {
      return PermissionStatus.granted;
    } catch (e) {
      debugPrint('[PermissionDriver] checkStatus fallback ($type): $e');
      return PermissionStatus.denied;
    }
  }

  @override
  Future<PermissionStatus> request(AppPermissionType type) async {
    if (!_isMobilePlatform) {
      return PermissionStatus.granted;
    }
    if (type == AppPermissionType.gallery &&
        defaultTargetPlatform == TargetPlatform.android) {
      return PermissionStatus.granted;
    }
    try {
      return await _mapPermission(type).request();
    } on MissingPluginException {
      return PermissionStatus.granted;
    } on UnimplementedError {
      return PermissionStatus.granted;
    } catch (e) {
      debugPrint('[PermissionDriver] request error ($type): $e');
      return PermissionStatus.denied;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    if (!_isMobilePlatform) return false;
    try {
      return await ph.openAppSettings();
    } on MissingPluginException {
      return false;
    } on UnimplementedError {
      return false;
    } catch (e) {
      debugPrint('[PermissionDriver] openAppSettings error: $e');
      return false;
    }
  }
}

/// Metadata penjelasan izin untuk dialog edukasi ke pengguna.
class PermissionPromptCopy {
  const PermissionPromptCopy({
    required this.title,
    required this.rationaleMessage,
    required this.deniedMessage,
    required this.permanentlyDeniedMessage,
    required this.icon,
  });

  final String title;
  final String rationaleMessage;
  final String deniedMessage;
  final String permanentlyDeniedMessage;
  final IconData icon;
}

typedef PermissionDialogCallback =
    Future<bool> Function(AppPermissionType type, PermissionPromptCopy copy);
typedef PermissionNoticeCallback =
    void Function(String title, String message, bool isError);

/// Service terpisah untuk mengelola seluruh izin perangkat (Kamera, Galeri, dan Lokasi)
/// beserta dialog penjelasan, penanganan ditolak, ditolak permanen, dan buka pengaturan.
class PermissionService extends GetxService {
  PermissionService({
    PermissionDriver? driver,
    this.onShowRationaleDialog,
    this.onShowOpenSettingsDialog,
    this.onNotify,
  }) : _driver = driver ?? const FlutterPermissionDriver();

  final PermissionDriver _driver;
  final PermissionDialogCallback? onShowRationaleDialog;
  final PermissionDialogCallback? onShowOpenSettingsDialog;
  final PermissionNoticeCallback? onNotify;

  static PermissionService get to => Get.find<PermissionService>();

  /// Memeriksa status izin saat ini tanpa memunculkan dialog.
  Future<PermissionStatus> checkStatus(AppPermissionType type) {
    return _driver.checkStatus(type);
  }

  /// Membuka halaman pengaturan aplikasi di perangkat.
  Future<bool> openDeviceAppSettings() {
    return _driver.openAppSettings();
  }

  /// Memastikan izin kamera aktif sebelum mengakses kamera.
  Future<bool> ensureCameraPermission({BuildContext? context}) {
    return ensurePermission(AppPermissionType.camera, context: context);
  }

  /// Memastikan izin galeri/foto aktif sebelum memilih gambar dari galeri.
  Future<bool> ensureGalleryPermission({BuildContext? context}) {
    return ensurePermission(AppPermissionType.gallery, context: context);
  }

  /// Memastikan izin lokasi saat aplikasi digunakan aktif sebelum mengambil GPS.
  Future<bool> ensureLocationPermission({BuildContext? context}) {
    return ensurePermission(
      AppPermissionType.locationWhenInUse,
      context: context,
    );
  }

  /// Alur lengkap pemeriksaan dan permintaan izin untuk [type]:
  /// 1. Cek status izin terlebih dahulu.
  /// 2. Jika belum diberikan, tampilkan dialog penjelasan sebelum meminta izin.
  /// 3. Tangani izin ditolak maupun ditolak permanen dengan tombol buka pengaturan.
  Future<bool> ensurePermission(
    AppPermissionType type, {
    BuildContext? context,
  }) async {
    final copy = copyFor(type);

    try {
      final currentStatus = await _driver.checkStatus(type);
      if (_isGrantedStatus(currentStatus)) {
        return true;
      }

      if (context != null && !context.mounted) {
        return false;
      }

      if (_isPermanentlyBlocked(currentStatus)) {
        await _handlePermanentlyDenied(type, copy, context: context);
        return false;
      }

      // Tampilkan dialog penjelasan sebelum memunculkan prompt izin sistem.
      final shouldRequest = await _showRationaleDialog(
        type,
        copy,
        context: context,
      );
      if (!shouldRequest) {
        _notify(
          title: 'Izin Diperlukan',
          message: copy.deniedMessage,
          isError: false,
        );
        return false;
      }

      final requestedStatus = await _driver.request(type);
      if (_isGrantedStatus(requestedStatus)) {
        return true;
      }

      if (context != null && !context.mounted) {
        return false;
      }

      if (_isPermanentlyBlocked(requestedStatus)) {
        await _handlePermanentlyDenied(type, copy, context: context);
        return false;
      }

      _notify(
        title: 'Izin Ditolak',
        message: copy.deniedMessage,
        isError: true,
      );
      return false;
    } catch (e) {
      debugPrint('[PermissionService] ensurePermission error ($type): $e');
      _notify(
        title: 'Gagal Memeriksa Izin',
        message: 'Terjadi kendala saat memeriksa izin perangkat.',
        isError: true,
      );
      return false;
    }
  }

  bool _isGrantedStatus(PermissionStatus status) {
    return status.isGranted || status.isLimited || status.isProvisional;
  }

  bool _isPermanentlyBlocked(PermissionStatus status) {
    return status.isPermanentlyDenied || status.isRestricted;
  }

  Future<void> _handlePermanentlyDenied(
    AppPermissionType type,
    PermissionPromptCopy copy, {
    BuildContext? context,
  }) async {
    final shouldOpenSettings = await _showOpenSettingsDialog(
      type,
      copy,
      context: context,
    );
    if (shouldOpenSettings) {
      await _driver.openAppSettings();
    }
  }

  Future<bool> _showRationaleDialog(
    AppPermissionType type,
    PermissionPromptCopy copy, {
    BuildContext? context,
  }) async {
    final callback = onShowRationaleDialog;
    if (callback != null) {
      return callback(type, copy);
    }

    final resolvedContext =
        (context != null && context.mounted) ? context : Get.context;
    if (resolvedContext == null || !resolvedContext.mounted) {
      return false;
    }

    final result = await showDialog<bool>(
      context: resolvedContext,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(copy.icon, color: const Color(0xFF0D9488)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                copy.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          copy.rationaleMessage,
          style: const TextStyle(
            color: InventoryPalette.textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti Saja'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0B1F2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<bool> _showOpenSettingsDialog(
    AppPermissionType type,
    PermissionPromptCopy copy, {
    BuildContext? context,
  }) async {
    final callback = onShowOpenSettingsDialog;
    if (callback != null) {
      return callback(type, copy);
    }

    final resolvedContext =
        (context != null && context.mounted) ? context : Get.context;
    if (resolvedContext == null || !resolvedContext.mounted) {
      return false;
    }

    final result = await showDialog<bool>(
      context: resolvedContext,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.settings_outlined, color: Colors.orange.shade800),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Izin Ditolak Permanen',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          copy.permanentlyDeniedMessage,
          style: const TextStyle(
            color: InventoryPalette.textMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0B1F2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _notify({
    required String title,
    required String message,
    required bool isError,
  }) {
    final callback = onNotify;
    if (callback != null) {
      callback(title, message, isError);
      return;
    }
    LuxuryToast.show(
      title: title,
      message: message,
      type: isError ? LuxuryToastType.error : LuxuryToastType.warning,
    );
  }

  /// Teks dialog dan pesan status untuk masing-masing jenis izin.
  static PermissionPromptCopy copyFor(AppPermissionType type) {
    return switch (type) {
      AppPermissionType.camera => const PermissionPromptCopy(
        title: 'Izin Kamera Diperlukan',
        rationaleMessage:
            'InventoryPro memerlukan akses kamera agar Anda dapat memotret kondisi barang secara langsung saat menambah atau memperbarui stok.',
        deniedMessage:
            'Izin kamera ditolak. Fitur pengambilan foto kamera tidak dapat digunakan.',
        permanentlyDeniedMessage:
            'Izin kamera dinonaktifkan secara permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin Kamera agar dapat mengambil foto barang.',
        icon: Icons.camera_alt_outlined,
      ),
      AppPermissionType.gallery => const PermissionPromptCopy(
        title: 'Izin Galeri Foto Diperlukan',
        rationaleMessage:
            'InventoryPro memerlukan akses galeri foto agar Anda dapat memilih gambar produk yang sudah tersimpan di perangkat.',
        deniedMessage:
            'Izin akses galeri ditolak. Fitur pemilihan foto dari galeri tidak dapat digunakan.',
        permanentlyDeniedMessage:
            'Izin galeri dinonaktifkan secara permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin Foto/Galeri.',
        icon: Icons.photo_library_outlined,
      ),
      AppPermissionType.locationWhenInUse => const PermissionPromptCopy(
        title: 'Izin Lokasi Diperlukan',
        rationaleMessage:
            'InventoryPro memerlukan izin lokasi saat aplikasi digunakan untuk mencatat koordinat GPS dan alamat gudang/penyimpanan barang.',
        deniedMessage:
            'Izin lokasi ditolak. Pengambilan koordinat GPS tidak dapat dilanjutkan.',
        permanentlyDeniedMessage:
            'Izin lokasi dinonaktifkan secara permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin Lokasi saat aplikasi digunakan.',
        icon: Icons.location_on_outlined,
      ),
    };
  }
}

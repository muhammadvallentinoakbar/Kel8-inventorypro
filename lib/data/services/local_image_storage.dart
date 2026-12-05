import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'local_image_storage_stub.dart'
    if (dart.library.js_interop) 'local_image_storage_web.dart'
    if (dart.library.io) 'local_image_storage_io.dart'
    as impl;

/// Layanan penyimpanan foto lokal sementara sebelum diunggah ke Supabase Storage.
///
/// Mendukung sistem file perangkat (Android/iOS/Desktop) dan penyimpanan
/// kompatibel browser (Flutter Web) tanpa impor `dart:io` lintas platform.
class LocalImageStorage {
  const LocalImageStorage();

  /// Menyimpan bytes foto secara lokal dan mengembalikan path/referensi lokal.
  Future<String> saveImageBytes({
    required Uint8List bytes,
    required String fileName,
  }) {
    return impl.saveImageBytes(bytes: bytes, fileName: fileName);
  }

  /// Membaca bytes foto dari [localPath], atau `null` jika tidak ditemukan.
  Future<Uint8List?> readImageBytes(String localPath) {
    return impl.readImageBytes(localPath);
  }

  /// Menghapus foto lokal setelah proses upload dan pembaruan cloud berhasil.
  Future<void> deleteImage(String? localPath) {
    return impl.deleteImage(localPath);
  }

  /// Memeriksa apakah foto lokal masih tersedia.
  Future<bool> exists(String? localPath) {
    return impl.exists(localPath);
  }

  /// Membangun widget gambar untuk foto lokal sesuai platform aktif.
  static Widget? buildLocalImageWidget(
    String localPath, {
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
  }) {
    return impl.buildLocalImageWidget(
      localPath,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
}

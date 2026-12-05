import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Exporter PDF untuk Android/Desktop menggunakan `share_plus` agar pengguna
/// dapat membagikan atau menyimpan file PDF ke penyimpanan perangkat.
Future<String> exportPdfBytes({
  required Uint8List bytes,
  required String fileName,
  required String subject,
}) async {
  final file = XFile.fromData(
    bytes,
    mimeType: 'application/pdf',
    name: fileName,
  );

  await SharePlus.instance.share(
    ShareParams(
      files: [file],
      fileNameOverrides: [fileName],
      subject: subject,
      text: subject,
    ),
  );

  return 'Laporan PDF "$fileName" siap dibagikan atau disimpan.';
}

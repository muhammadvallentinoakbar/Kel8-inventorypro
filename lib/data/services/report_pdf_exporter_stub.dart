import 'dart:typed_data';

/// Stub exporter untuk platform yang tidak dikenali.
Future<String> exportPdfBytes({
  required Uint8List bytes,
  required String fileName,
  required String subject,
}) {
  throw UnsupportedError('Ekspor PDF tidak didukung pada platform ini.');
}

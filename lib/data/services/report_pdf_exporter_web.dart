import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

/// Exporter PDF untuk Flutter Web: membuat Blob URL dari bytes PDF dan
/// memicu unduhan otomatis file `.pdf` di browser.
Future<String> exportPdfBytes({
  required Uint8List bytes,
  required String fileName,
  required String subject,
}) async {
  final blobParts = <JSAny>[bytes.toJS].toJS;
  final blobOptions = JSObject()
    ..setProperty('type'.toJS, 'application/pdf'.toJS);
  final blob = _blobConstructor.callAsConstructor<JSObject>(
    blobParts,
    blobOptions,
  );

  final urlApi = globalContext.getProperty<JSObject>('URL'.toJS);
  final objectUrl = urlApi.callMethod<JSString>('createObjectURL'.toJS, blob);

  final document = globalContext.getProperty<JSObject>('document'.toJS);
  final anchor = document.callMethod<JSObject>(
    'createElement'.toJS,
    'a'.toJS,
  );
  anchor.setProperty('href'.toJS, objectUrl);
  anchor.setProperty('download'.toJS, fileName.toJS);
  anchor.callMethod<JSAny?>('click'.toJS);

  urlApi.callMethod<JSAny?>('revokeObjectURL'.toJS, objectUrl);

  return 'Laporan PDF "$fileName" berhasil diunduh.';
}

JSFunction get _blobConstructor =>
    globalContext.getProperty<JSFunction>('Blob'.toJS);

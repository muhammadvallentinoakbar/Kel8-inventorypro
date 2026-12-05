import 'dart:typed_data';

import 'package:flutter/widgets.dart';

Future<String> saveImageBytes({
  required Uint8List bytes,
  required String fileName,
}) {
  throw UnsupportedError('Penyimpanan foto lokal tidak didukung.');
}

Future<Uint8List?> readImageBytes(String localPath) async => null;

Future<void> deleteImage(String? localPath) async {}

Future<bool> exists(String? localPath) async => false;

Widget? buildLocalImageWidget(
  String localPath, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) => null;

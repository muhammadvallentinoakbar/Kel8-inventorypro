import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();

Future<Directory> _resolveImagesDir() async {
  Directory baseDir;
  try {
    baseDir = await getApplicationDocumentsDirectory();
  } on MissingPluginException {
    baseDir = Directory.systemTemp;
  } catch (_) {
    baseDir = Directory.systemTemp;
  }

  final dir = Directory(p.join(baseDir.path, 'inventory_pro_images'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

Future<String> saveImageBytes({
  required Uint8List bytes,
  required String fileName,
}) async {
  final dir = await _resolveImagesDir();
  final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final uniqueName = '${_uuid.v4()}_$sanitized';
  final file = File(p.join(dir.path, uniqueName));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

Future<Uint8List?> readImageBytes(String localPath) async {
  final trimmed = localPath.trim();
  if (trimmed.isEmpty) return null;
  final file = File(trimmed);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}

Future<void> deleteImage(String? localPath) async {
  if (localPath == null || localPath.trim().isEmpty) return;
  try {
    final file = File(localPath.trim());
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {
    // Best-effort cleanup after cloud upload succeeds.
  }
}

Future<bool> exists(String? localPath) async {
  if (localPath == null || localPath.trim().isEmpty) return false;
  return File(localPath.trim()).exists();
}

Widget? buildLocalImageWidget(
  String localPath, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  final trimmed = localPath.trim();
  if (trimmed.isEmpty) return null;
  final file = File(trimmed);
  if (!file.existsSync()) return null;

  return Image.file(
    file,
    fit: fit,
    errorBuilder: errorBuilder,
  );
}

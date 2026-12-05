import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();
const String _prefPrefix = 'inventorypro_local_img_';
final Map<String, Uint8List> _memoryCache = <String, Uint8List>{};

String _keyForPath(String localPath) => '$_prefPrefix${localPath.trim()}';

Future<String> saveImageBytes({
  required Uint8List bytes,
  required String fileName,
}) async {
  final sanitized = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final localPath = 'localimg://${_uuid.v4()}_$sanitized';
  _memoryCache[localPath] = bytes;

  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyForPath(localPath), base64Encode(bytes));
  } catch (_) {
    // Tetap tersimpan di memoryCache jika quota storage browser terbatas.
  }
  return localPath;
}

Future<Uint8List?> readImageBytes(String localPath) async {
  final trimmed = localPath.trim();
  if (trimmed.isEmpty) return null;

  final cached = _memoryCache[trimmed];
  if (cached != null) return cached;

  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyForPath(trimmed));
    if (raw == null || raw.isEmpty) return null;
    final decoded = base64Decode(raw);
    _memoryCache[trimmed] = decoded;
    return decoded;
  } catch (_) {
    return null;
  }
}

Future<void> deleteImage(String? localPath) async {
  if (localPath == null || localPath.trim().isEmpty) return;
  final trimmed = localPath.trim();
  _memoryCache.remove(trimmed);
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyForPath(trimmed));
  } catch (_) {}
}

Future<bool> exists(String? localPath) async {
  if (localPath == null || localPath.trim().isEmpty) return false;
  final bytes = await readImageBytes(localPath);
  return bytes != null && bytes.isNotEmpty;
}

Widget? buildLocalImageWidget(
  String localPath, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  final trimmed = localPath.trim();
  if (trimmed.isEmpty) return null;

  final cached = _memoryCache[trimmed];
  if (cached != null) {
    return Image.memory(cached, fit: fit, errorBuilder: errorBuilder);
  }

  return FutureBuilder<Uint8List?>(
    future: readImageBytes(trimmed),
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data != null) {
        return Image.memory(data, fit: fit, errorBuilder: errorBuilder);
      }
      return const SizedBox.shrink();
    },
  );
}

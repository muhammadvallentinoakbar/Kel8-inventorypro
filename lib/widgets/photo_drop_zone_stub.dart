import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Builder dropzone non-web (Android/iOS/Desktop/VM test): menampilkan child
/// tanpa listener DOM agar kompatibel penuh dengan semua platform & unit test.
Widget buildPlatformFileDropTarget({
  required Widget child,
  required bool enabled,
  required ValueChanged<bool> onDragHoverChanged,
  required void Function(Uint8List bytes, String fileName) onFileDropped,
}) {
  return child;
}

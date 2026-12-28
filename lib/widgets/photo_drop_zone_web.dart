import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

@JS('window')
external _JSWindow get _jsWindow;

extension type _JSWindow(JSObject _) implements JSObject {
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
}

extension type _JSDragEvent(JSObject _) implements JSObject {
  external void preventDefault();
  external double get clientX;
  external double get clientY;
  external _JSDataTransfer? get dataTransfer;
}

extension type _JSDataTransfer(JSObject _) implements JSObject {
  external _JSFileList? get files;
  external set dropEffect(String value);
}

extension type _JSFileList(JSObject _) implements JSObject {
  external int get length;
  external _JSFile? item(int index);
}

extension type _JSFile(JSObject _) implements JSObject {
  external String get name;
  external JSPromise<JSArrayBuffer> arrayBuffer();
}

/// Implementasi drag-and-drop file gambar HTML5 untuk Flutter Web tanpa
/// mengubah struktur DOM atau memblokir klik di CanvasKit.
Widget buildPlatformFileDropTarget({
  required Widget child,
  required bool enabled,
  required ValueChanged<bool> onDragHoverChanged,
  required void Function(Uint8List bytes, String fileName) onFileDropped,
}) {
  return _WebFileDropRegion(
    enabled: enabled,
    onDragHoverChanged: onDragHoverChanged,
    onFileDropped: onFileDropped,
    child: child,
  );
}

class _WebFileDropRegion extends StatefulWidget {
  const _WebFileDropRegion({
    required this.child,
    required this.enabled,
    required this.onDragHoverChanged,
    required this.onFileDropped,
  });

  final Widget child;
  final bool enabled;
  final ValueChanged<bool> onDragHoverChanged;
  final void Function(Uint8List bytes, String fileName) onFileDropped;

  @override
  State<_WebFileDropRegion> createState() => _WebFileDropRegionState();
}

class _WebFileDropRegionState extends State<_WebFileDropRegion> {
  final GlobalKey _regionKey = GlobalKey();
  late final JSFunction _onDragEnterJs;
  late final JSFunction _onDragOverJs;
  late final JSFunction _onDragLeaveJs;
  late final JSFunction _onDropJs;
  bool _isDraggingOver = false;

  @override
  void initState() {
    super.initState();
    _onDragEnterJs = _handleDragOver.toJS;
    _onDragOverJs = _handleDragOver.toJS;
    _onDragLeaveJs = _handleDragLeave.toJS;
    _onDropJs = _handleDrop.toJS;

    _jsWindow.addEventListener('dragenter', _onDragEnterJs);
    _jsWindow.addEventListener('dragover', _onDragOverJs);
    _jsWindow.addEventListener('dragleave', _onDragLeaveJs);
    _jsWindow.addEventListener('drop', _onDropJs);
  }

  @override
  void dispose() {
    _jsWindow.removeEventListener('dragenter', _onDragEnterJs);
    _jsWindow.removeEventListener('dragover', _onDragOverJs);
    _jsWindow.removeEventListener('dragleave', _onDragLeaveJs);
    _jsWindow.removeEventListener('drop', _onDropJs);
    super.dispose();
  }

  bool _containsPoint(double clientX, double clientY) {
    final renderObject = _regionKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return false;
    final topLeft = renderObject.localToGlobal(Offset.zero);
    final rect = topLeft & renderObject.size;
    return rect.contains(Offset(clientX, clientY));
  }

  void _setHover(bool value) {
    if (_isDraggingOver == value) return;
    _isDraggingOver = value;
    widget.onDragHoverChanged(value);
  }

  void _handleDragOver(_JSDragEvent event) {
    if (!widget.enabled) return;
    final inside = _containsPoint(event.clientX, event.clientY);
    if (inside) {
      event.preventDefault();
      event.dataTransfer?.dropEffect = 'copy';
    }
    _setHover(inside);
  }

  void _handleDragLeave(_JSDragEvent event) {
    if (!_isDraggingOver) return;
    final inside = _containsPoint(event.clientX, event.clientY);
    if (!inside) {
      _setHover(false);
    }
  }

  void _handleDrop(_JSDragEvent event) {
    if (!widget.enabled) return;
    final inside = _containsPoint(event.clientX, event.clientY);
    _setHover(false);
    if (!inside) return;

    event.preventDefault();
    final files = event.dataTransfer?.files;
    if (files == null || files.length == 0) return;
    final file = files.item(0);
    if (file == null) return;
    unawaited(_readAndForwardFile(file));
  }

  Future<void> _readAndForwardFile(_JSFile file) async {
    try {
      final buffer = await file.arrayBuffer().toDart;
      if (!mounted) return;
      final bytes = buffer.toDart.asUint8List();
      widget.onFileDropped(bytes, file.name);
    } catch (_) {
      // Abaikan jika browser gagal membaca file drag-drop.
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(key: _regionKey, child: widget.child);
  }
}

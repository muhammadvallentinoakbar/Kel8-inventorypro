import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/inventory_palette.dart';
import 'photo_drop_zone_stub.dart'
    if (dart.library.js_interop) 'photo_drop_zone_web.dart';

/// Area upload foto bergaya **Dark Luxury Gold** dengan garis putus-putus emas,
/// dukungan klik untuk memilih foto, dan drag-and-drop file gambar di Flutter Web.
class PhotoDropZone extends StatefulWidget {
  const PhotoDropZone({
    super.key,
    required this.child,
    required this.enabled,
    required this.onTapPick,
    required this.onFileDropped,
    this.borderRadius = 15,
  });

  final Widget child;
  final bool enabled;
  final VoidCallback onTapPick;
  final void Function(Uint8List bytes, String fileName) onFileDropped;
  final double borderRadius;

  @override
  State<PhotoDropZone> createState() => _PhotoDropZoneState();
}

class _PhotoDropZoneState extends State<PhotoDropZone> {
  Color get _goldPrimary => AppThemeTokens.of(context).accentPrimary;
  Color get _goldHighlight => AppThemeTokens.of(context).accentHighlight;
  Color get _bgInner => AppThemeTokens.of(context).cardInner;

  bool _isPointerHovered = false;
  bool _isDragHovered = false;

  @override
  Widget build(BuildContext context) {
    final active = _isDragHovered || _isPointerHovered;

    return buildPlatformFileDropTarget(
      enabled: widget.enabled,
      onDragHoverChanged: (hovering) {
        if (mounted) {
          setState(() => _isDragHovered = hovering);
        }
      },
      onFileDropped: widget.onFileDropped,
      child: MouseRegion(
        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _isPointerHovered = true),
        onExit: (_) => setState(() => _isPointerHovered = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.enabled ? widget.onTapPick : null,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            splashColor: _goldPrimary.withValues(alpha: 0.14),
            highlightColor: _goldPrimary.withValues(alpha: 0.06),
            child: CustomPaint(
              painter: _DashedGoldBorderPainter(
                color: _isDragHovered
                    ? _goldHighlight
                    : _goldPrimary.withValues(alpha: active ? 0.58 : 0.30),
                strokeWidth: _isDragHovered ? 1.6 : 1.2,
                radius: widget.borderRadius,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isDragHovered
                      ? _goldPrimary.withValues(alpha: 0.10)
                      : (_isPointerHovered
                            ? _goldPrimary.withValues(alpha: 0.04)
                            : _bgInner),
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedGoldBorderPainter extends CustomPainter {
  const _DashedGoldBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    const dashLength = 7.0;
    const gapLength = 5.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedGoldBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}

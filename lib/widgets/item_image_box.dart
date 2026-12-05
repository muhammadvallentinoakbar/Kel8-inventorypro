import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/inventory_palette.dart';

/// Widget reusable untuk menampilkan foto barang (memory preview, network URL,
/// atau placeholder saat foto kosong / gagal dimuat).
class ItemImageBox extends StatelessWidget {
  const ItemImageBox({
    super.key,
    this.imageUrl,
    this.memoryBytes,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.placeholderIconSize = 28,
    this.emptyLabel,
  });

  final String? imageUrl;
  final Uint8List? memoryBytes;
  final double? width;
  final double? height;
  final double borderRadius;
  final double placeholderIconSize;
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;

    Widget content;
    if (memoryBytes != null) {
      content = Image.memory(memoryBytes!, fit: BoxFit.cover);
    } else if (hasUrl) {
      content = Image.network(
        imageUrl!.trim(),
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _PlaceholderContent(
          icon: Icons.broken_image_outlined,
          iconSize: placeholderIconSize,
          label: emptyLabel == null ? null : 'Gagal memuat foto',
        ),
      );
    } else {
      content = _PlaceholderContent(
        icon: Icons.inventory_2_outlined,
        iconSize: placeholderIconSize,
        label: emptyLabel,
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: InventoryPalette.inputFill,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class _PlaceholderContent extends StatelessWidget {
  const _PlaceholderContent({
    required this.icon,
    required this.iconSize,
    this.label,
  });

  final IconData icon;
  final double iconSize;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: InventoryPalette.textMuted),
          if (label != null) ...[
            const SizedBox(height: 6),
            Text(
              label!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: InventoryPalette.textMuted,
                fontSize: 12.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

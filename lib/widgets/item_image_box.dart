import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/inventory_palette.dart';
import '../data/services/local_image_storage.dart';

/// Widget reusable untuk menampilkan foto barang (memory preview, file lokal,
/// network URL, atau placeholder saat foto kosong / gagal dimuat).
class ItemImageBox extends StatelessWidget {
  const ItemImageBox({
    super.key,
    this.imageUrl,
    this.localImagePath,
    this.memoryBytes,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.placeholderIconSize = 28,
    this.emptyLabel,
    this.backgroundColor,
    this.borderColor,
    this.placeholderIconColor,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final String? localImagePath;
  final Uint8List? memoryBytes;
  final double? width;
  final double? height;
  final double borderRadius;
  final double placeholderIconSize;
  final String? emptyLabel;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? placeholderIconColor;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final effectiveBg = backgroundColor ?? tokens.cardInner;
    final effectiveBorder = borderColor ?? tokens.borderSubtle;
    final effectivePlaceholderColor =
        placeholderIconColor ?? tokens.textSecondary;
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;
    final hasLocalPath =
        localImagePath != null && localImagePath!.trim().isNotEmpty;

    Widget? localWidget;
    if (memoryBytes == null && hasLocalPath) {
      localWidget = LocalImageStorage.buildLocalImageWidget(
        localImagePath!.trim(),
        fit: fit,
        errorBuilder: (_, _, _) => _PlaceholderContent(
          icon: Icons.broken_image_outlined,
          iconSize: placeholderIconSize,
          iconColor: effectivePlaceholderColor,
          label: emptyLabel == null ? null : 'Gagal memuat foto lokal',
        ),
      );
    }

    Widget content;
    if (memoryBytes != null) {
      content = Image.memory(
        memoryBytes!,
        fit: fit,
        errorBuilder: (_, _, _) => _PlaceholderContent(
          icon: Icons.broken_image_outlined,
          iconSize: placeholderIconSize,
          iconColor: effectivePlaceholderColor,
          label: emptyLabel == null ? null : 'Gagal memuat foto',
        ),
      );
    } else if (localWidget != null) {
      content = localWidget;
    } else if (hasUrl) {
      content = Image.network(
        imageUrl!.trim(),
        fit: fit,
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
          iconColor: effectivePlaceholderColor,
          label: emptyLabel == null ? null : 'Gagal memuat foto',
        ),
      );
    } else {
      content = _PlaceholderContent(
        icon: Icons.inventory_2_outlined,
        iconSize: placeholderIconSize,
        iconColor: effectivePlaceholderColor,
        label: emptyLabel,
      );
    }

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: effectiveBorder),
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
    required this.iconColor,
    this.label,
  });

  final IconData icon;
  final double iconSize;
  final Color iconColor;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: iconColor),
          if (label != null) ...[
            const SizedBox(height: 6),
            Text(
              label!,
              textAlign: TextAlign.center,
              style: TextStyle(color: iconColor, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }
}

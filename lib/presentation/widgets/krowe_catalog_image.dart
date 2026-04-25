import 'package:flutter/material.dart';

/// Фото карточки без подложки и без blend-режимов — PNG с альфой показывает градиент родителя.
///
/// Если задан [localAssetPath], сначала берётся локальный PNG из assets; при ошибке —
/// загрузка по [imageUrl] (сеть).
class KroweCatalogImage extends StatelessWidget {
  const KroweCatalogImage({
    super.key,
    this.imageUrl,
    this.localAssetPath,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.errorBuilder,
  });

  /// URL для сетевой картинки (fallback).
  final String? imageUrl;

  /// Например `fashion-subset-test/images/9255.png` — PNG с прозрачностью из датасета.
  final String? localAssetPath;

  final BoxFit fit;
  final Alignment alignment;

  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    Widget networkImage() {
      final url = imageUrl?.trim() ?? '';
      if (url.isEmpty) {
        if (errorBuilder != null) {
          return errorBuilder!(
            context,
            Exception('empty_image_url'),
            StackTrace.current,
          );
        }
        return const SizedBox.shrink();
      }
      return Image.network(
        url,
        fit: fit,
        alignment: alignment,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: errorBuilder,
        // Не задаём color / colorBlendMode — сохраняем альфу PNG.
      );
    }

    final path = localAssetPath?.trim();
    if (path != null && path.isNotEmpty) {
      return Image.asset(
        path,
        fit: fit,
        alignment: alignment,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => networkImage(),
      );
    }

    return networkImage();
  }
}

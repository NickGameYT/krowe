import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/krowe_theme.dart';

/// Общий каркас для экранов авторизации: фон + размытые цветные “blobs”.
class KroweAuthFrame extends StatelessWidget {
  final Color backgroundColor;
  final Widget child;
  final double borderRadius;

  const KroweAuthFrame({
    super.key,
    required this.backgroundColor,
    required this.child,
    this.borderRadius = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: backgroundColor,
        child: Stack(
          children: [
            // 3 цветных размытия (аппроксимация фильтра blur из Figma).
            _blob(
              color: KroweTheme.krowePrimaryBlob,
              width: 185,
              height: 211,
              left: 204,
              top: -80,
              sigma: 60,
            ),
            _blob(
              color: const Color(0xFFD9DAFF),
              width: 292,
              height: 298,
              left: -144,
              top: 221,
              sigma: 100,
            ),
            _blob(
              color: KroweTheme.krowePrimaryBlob,
              width: 296,
              height: 334,
              left: -116,
              top: 370,
              sigma: 60,
            ),
            Positioned.fill(child: child),
          ],
        ),
      ),
    );
  }

  Widget _blob({
    required Color color,
    required double width,
    required double height,
    required double left,
    required double top,
    required double sigma,
  }) {
    return Positioned(
      left: left,
      top: top,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          width: width,
          height: height,
          color: color,
        ),
      ),
    );
  }
}


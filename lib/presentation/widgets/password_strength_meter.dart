import 'package:flutter/material.dart';

import '../theme/krowe_theme.dart';

/// Полоса безопасности пароля из макета:
/// 1 критерий -> 30% красным
/// 2 критериев -> 70% жёлтым
/// 3 критериев -> 100% зелёным
class PasswordStrengthMeter extends StatelessWidget {
  final int score; // 0..3

  const PasswordStrengthMeter({
    super.key,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0, 3);
    final percent = clamped == 1 ? 0.3 : clamped == 2 ? 0.7 : clamped == 3 ? 1.0 : 0.0;
    final fillColor = clamped == 1
        ? KroweTheme.meterRed
        : clamped == 2
            ? KroweTheme.meterYellow
            : clamped == 3
                ? KroweTheme.meterGreen
                : Colors.transparent;

    return SizedBox(
      height: 6,
      child: Stack(
        children: [
          // База (серый “трек”).
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF3A3A3A),
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          // Заполнение.
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: percent,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


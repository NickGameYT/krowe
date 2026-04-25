import 'package:flutter/material.dart';

import '../theme/krowe_theme.dart';

class KrowePrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool enabled;
  final Color disabledBackgroundColor;
  final Color disabledTextColor;

  const KrowePrimaryButton({
    super.key,
    required this.text,
    this.onPressed,
    this.enabled = true,
    this.disabledBackgroundColor = const Color(0xFF3B3B3B),
    this.disabledTextColor = const Color(0xB3FFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor:
              enabled ? KroweTheme.kroweButtonBg : disabledBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15.8),
          ),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: enabled ? KroweTheme.krowePrimaryText : disabledTextColor,
                fontFamily: KroweTheme.fontInder,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
        ),
      ),
    );
  }
}


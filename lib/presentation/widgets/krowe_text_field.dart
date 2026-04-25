import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/krowe_theme.dart';

/// Поле ввода как в макетах Krowe (без жёсткой «рамки»: мягкая тень + заливка).
class KroweTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextStyle? textStyle;
  final Color? fillColor;
  final Color? textColor;
  final Color? hintColor;
  final Color? labelColor;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final bool autofocus;

  const KroweTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textStyle,
    this.fillColor,
    this.textColor,
    this.hintColor,
    this.labelColor,
    this.inputFormatters,
    this.maxLength,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = textStyle ??
        Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: textColor ?? Colors.white,
              fontFamily: KroweTheme.fontInder,
              fontSize: 14,
            );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: labelColor ?? const Color(0xFF111827),
                fontFamily: KroweTheme.fontGotham,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
        ),
        const SizedBox(height: 10),
        Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: fillColor ?? const Color(0xE6FFFFFF),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            style: style,
            autofocus: autofocus,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            buildCounter: maxLength != null
                ? (
                    _, {
                    required currentLength,
                    required isFocused,
                    maxLength,
                  }) =>
                    const SizedBox.shrink()
                : null,
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: hintColor ?? const Color(0x99000000),
                    fontFamily: KroweTheme.fontInder,
                    fontSize: 14,
                  ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              hintText: hintText,
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

/// Централизованные цвета/шрифты под макеты Krowe.
class KroweTheme {
  static const Color kroweBgDark = Color(0xFF211F1F);
  static const Color kroweBgWelcome = Color(0xFF272525);
  static const Color kroweBgAuth = Color(0xFF282626);

  static const Color krowePrimaryBlob = Color(0xFF9B9CF4);
  static const Color krowePrimaryText = Color(0xFFFFFFFF);
  static const Color kroweMutedText = Color(0xFF767676);
  static const Color kroweFieldBorder = Color(0xFF696969);
  // Примерно rgba(165,165,165,0.70) как в макетах.
  static const Color kroweFieldFill = Color.fromARGB(179, 165, 165, 165);

  static const Color kroweButtonBg = Color(0xFF222222);

  static const Color meterRed = Color(0xFFBC3D3D);
  static const Color meterYellow = Color(0xFFFFD815);
  static const Color meterGreen = Color(0xFF2ECC71);

  static const String fontGotham = 'GothamPro';
  static const String fontInder = 'Inder';

  static ThemeData themeData(BuildContext context) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: krowePrimaryBlob),
      scaffoldBackgroundColor: kroweBgDark,
      textTheme: Theme.of(context).textTheme.apply(
            fontFamily: fontGotham,
          ),
    );
  }
}


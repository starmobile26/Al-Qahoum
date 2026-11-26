import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StarTheme {
  StarTheme._();

  static const Color primaryBerry = Color(0xFFB20443);
  static const Color primaryBlue = Color(
      0xFFB20443); // alias to preserve compatibility across existing screens
  static const Color primaryLight = Color.fromARGB(255, 238, 238, 238);
  static const Color primaryLighter = Color.fromARGB(255, 244, 244, 244);
  static const Color primaryDark = Color(0xFF7A002C);
  static const Color primaryDeep = Color(0xFF52001D);
  static const Color accentRose = Color(0xFFFF4D88);
  static const Color accentCyan = Color(0xFFFF4D88);
  static const Color scaffoldLightBg = Color.fromARGB(255, 249, 246, 255);
  static const Color scaffoldEndBg = Color.fromARGB(255, 252, 252, 255);
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color cardBg = Colors.white;
  static const SystemUiOverlayStyle lightSystemUiOverlayStyle =
      SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarDividerColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  );
  static const SystemUiOverlayStyle darkSystemUiOverlayStyle =
      SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );

  static const LinearGradient meshGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFD4145A), // lighter vibrant berry
      Color(0xFFB20443), // exact requested color
      Color(0xFF8A0033), // deep rich crimson
      Color(0xFF52001D), // luxury deep wine
    ],
    stops: [0.0, 0.3, 0.7, 1.0],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFD4145A),
      Color(0xFFB20443),
      Color(0xFF7A002C),
    ],
  );

  static const LinearGradient dashboardBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [scaffoldLightBg, scaffoldEndBg],
  );

  static TextStyle font({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    Color? decorationColor,
  }) {
    return TextStyle(
      fontFamily: 'Almarai',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
      decorationColor: decorationColor,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Almarai',
      primaryColor: primaryBlue,
      scaffoldBackgroundColor: scaffoldLightBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryBlue,
        primary: primaryBlue,
        secondary: accentRose,
        brightness: Brightness.light,
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: textDark,
        systemOverlayStyle: lightSystemUiOverlayStyle,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: Colors.white,
        contentTextStyle: font(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: textDark,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
        ),
        elevation: 6,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Almarai',
      brightness: Brightness.dark,
      primaryColor: primaryBlue,
      scaffoldBackgroundColor: const Color(0xFF12070D),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryBlue,
        primary: primaryBlue,
        secondary: accentRose,
        brightness: Brightness.dark,
        surface: const Color(0xFF1A0E16),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.white,
        systemOverlayStyle: darkSystemUiOverlayStyle,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: Colors.white,
        contentTextStyle: font(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: textDark,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
        ),
        elevation: 6,
      ),
    );
  }
}

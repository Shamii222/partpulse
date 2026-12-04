import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central color palette — lifted from the PartPulse design system.
/// Light theme colors
class AppColorsLight {
  AppColorsLight._();

  static const bg = Color(0xFFFFFFFF);
  static const bg2 = Color(0xFFF7F8FA);
  static const surface = Color(0xFFF2F3F6);
  static const surface2 = Color(0xFFEAECF0);
  static const surface3 = Color(0xFFE0E3E9);
  static const border = Color(0xFFD4D8E0);
  static const border2 = Color(0xFFBCC1CC);

  static const text = Color(0xFF0D0F12);
  static const text2 = Color(0xFF3C4250);
  static const text3 = Color(0xFF6B7280);

  static const accent = Color(0xFFF07328);
  static const accentLite = Color(0xFFFF8C47);
  static const accentDim = Color(0xFFC45D1A);
  static const accentTint = Color(0x14F07328);
  static const accentGlow = Color(0x2EF07328);

  static const green = Color(0xFF29A259);
  static const greenBg = Color(0x1A29A259);
  static const red = Color(0xFFE04545);
  static const redBg = Color(0x1AE04545);
  static const yellow = Color(0xFFE8A820);
  static const yellowBg = Color(0x1AE8A820);
  static const blue = Color(0xFF4B9EFF);
  static const blueBg = Color(0x1A4B9EFF);
  static const purple = Color(0xFFA374F9);
  static const purpleBg = Color(0x1AA374F9);

  static const whatsapp = Color(0xFF25D366);
}

/// Dark theme colors
class AppColorsDark {
  AppColorsDark._();

  // Dark mode backgrounds
  static const bg = Color(0xFF121212);
  static const bg2 = Color(0xFF1E1E1E);
  static const surface = Color(0xFF2A2A2A);
  static const surface2 = Color(0xFF333333);
  static const surface3 = Color(0xFF3D3D3D);
  static const border = Color(0xFF424242);
  static const border2 = Color(0xFF525252);

  // Dark mode text
  static const text = Color(0xFFF5F5F5);
  static const text2 = Color(0xFFE0E0E0);
  static const text3 = Color(0xFFA0A0A0);

  // Accent colors (same in dark mode for consistency)
  static const accent = Color(0xFFF07328);
  static const accentLite = Color(0xFFFF8C47);
  static const accentDim = Color(0xFFC45D1A);
  static const accentTint = Color(0x14F07328);
  static const accentGlow = Color(0x2EF07328);

  // Status colors (adjusted for dark mode visibility)
  static const green = Color(0xFF66BB6A);
  static const greenBg = Color(0x1A66BB6A);
  static const red = Color(0xFFEF5350);
  static const redBg = Color(0x1AEF5350);
  static const yellow = Color(0xFFFFA726);
  static const yellowBg = Color(0x1AFFA726);
  static const blue = Color(0xFF64B5F6);
  static const blueBg = Color(0x1A64B5F6);
  static const purple = Color(0xFFBA68C8);
  static const purpleBg = Color(0x1ABA68C8);

  static const whatsapp = Color(0xFF25D366);
}

/// Colours used by every screen. They follow the active theme:
/// [isDark] is switched by [ThemeController] when the phone (or the
/// in-app Appearance setting) changes between light and dark, and the
/// whole widget tree is rebuilt so every screen picks up the new values.
class AppColors {
  AppColors._();

  static bool isDark = false;

  static Color get bg => isDark ? AppColorsDark.bg : AppColorsLight.bg;
  static Color get bg2 => isDark ? AppColorsDark.bg2 : AppColorsLight.bg2;
  static Color get surface => isDark ? AppColorsDark.surface : AppColorsLight.surface;
  static Color get surface2 => isDark ? AppColorsDark.surface2 : AppColorsLight.surface2;
  static Color get surface3 => isDark ? AppColorsDark.surface3 : AppColorsLight.surface3;
  static Color get border => isDark ? AppColorsDark.border : AppColorsLight.border;
  static Color get border2 => isDark ? AppColorsDark.border2 : AppColorsLight.border2;
  static Color get text => isDark ? AppColorsDark.text : AppColorsLight.text;
  static Color get text2 => isDark ? AppColorsDark.text2 : AppColorsLight.text2;
  static Color get text3 => isDark ? AppColorsDark.text3 : AppColorsLight.text3;
  static Color get accent => isDark ? AppColorsDark.accent : AppColorsLight.accent;
  static Color get accentLite => isDark ? AppColorsDark.accentLite : AppColorsLight.accentLite;
  static Color get accentDim => isDark ? AppColorsDark.accentDim : AppColorsLight.accentDim;
  static Color get accentTint => isDark ? AppColorsDark.accentTint : AppColorsLight.accentTint;
  static Color get accentGlow => isDark ? AppColorsDark.accentGlow : AppColorsLight.accentGlow;
  static Color get green => isDark ? AppColorsDark.green : AppColorsLight.green;
  static Color get greenBg => isDark ? AppColorsDark.greenBg : AppColorsLight.greenBg;
  static Color get red => isDark ? AppColorsDark.red : AppColorsLight.red;
  static Color get redBg => isDark ? AppColorsDark.redBg : AppColorsLight.redBg;
  static Color get yellow => isDark ? AppColorsDark.yellow : AppColorsLight.yellow;
  static Color get yellowBg => isDark ? AppColorsDark.yellowBg : AppColorsLight.yellowBg;
  static Color get blue => isDark ? AppColorsDark.blue : AppColorsLight.blue;
  static Color get blueBg => isDark ? AppColorsDark.blueBg : AppColorsLight.blueBg;
  static Color get purple => isDark ? AppColorsDark.purple : AppColorsLight.purple;
  static Color get purpleBg => isDark ? AppColorsDark.purpleBg : AppColorsLight.purpleBg;
  static Color get whatsapp => isDark ? AppColorsDark.whatsapp : AppColorsLight.whatsapp;
}

class AppTheme {
  AppTheme._();

  /// Light theme - default theme
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColorsLight.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColorsLight.accent,
        brightness: Brightness.light,
        primary: AppColorsLight.accent,
        surface: AppColorsLight.bg,
      ),
      fontFamily: GoogleFonts.roboto().fontFamily,
      textTheme: GoogleFonts.robotoTextTheme(),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColorsLight.bg,
        foregroundColor: AppColorsLight.text,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColorsLight.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColorsLight.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColorsLight.text,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColorsLight.border2),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColorsLight.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColorsLight.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColorsLight.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColorsLight.accent, width: 1.6),
        ),
        hintStyle: const TextStyle(color: AppColorsLight.text3),
      ),
      dividerTheme: const DividerThemeData(color: AppColorsLight.border, thickness: 1),
    );
  }

  /// Dark theme - for system dark mode preference
  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColorsDark.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColorsDark.accent,
        brightness: Brightness.dark,
        primary: AppColorsDark.accent,
        surface: AppColorsDark.surface,
      ),
      fontFamily: GoogleFonts.roboto().fontFamily,
      textTheme: GoogleFonts.robotoTextTheme(
        TextTheme(
          bodyLarge: const TextStyle(color: AppColorsDark.text),
          bodyMedium: const TextStyle(color: AppColorsDark.text),
          bodySmall: const TextStyle(color: AppColorsDark.text),
          labelLarge: const TextStyle(color: AppColorsDark.text),
          labelMedium: const TextStyle(color: AppColorsDark.text),
          labelSmall: const TextStyle(color: AppColorsDark.text),
          headlineSmall: const TextStyle(color: AppColorsDark.text),
          headlineMedium: const TextStyle(color: AppColorsDark.text),
          headlineLarge: const TextStyle(color: AppColorsDark.text),
          titleLarge: const TextStyle(color: AppColorsDark.text),
          titleMedium: const TextStyle(color: AppColorsDark.text),
          titleSmall: const TextStyle(color: AppColorsDark.text),
          displayLarge: const TextStyle(color: AppColorsDark.text),
          displayMedium: const TextStyle(color: AppColorsDark.text),
          displaySmall: const TextStyle(color: AppColorsDark.text),
        ),
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColorsDark.bg,
        foregroundColor: AppColorsDark.text,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColorsDark.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColorsDark.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColorsDark.text,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColorsDark.border2),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColorsDark.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColorsDark.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColorsDark.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColorsDark.accent, width: 1.6),
        ),
        hintStyle: const TextStyle(color: AppColorsDark.text3),
      ),
      dividerTheme: const DividerThemeData(color: AppColorsDark.border, thickness: 1),
    );
  }
}

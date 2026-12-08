import 'package:flutter/material.dart';

class AppColors {
  // Brand
  static const primary = Color(0xFF00C46A); // vivid Zamtel green
  static const primaryDeep = Color(0xFF00965A);
  static const teal = Color(0xFF00A8A8);
  static const appBar = primaryDeep;

  // Surfaces (dark theme)
  static const background = Color(0xFF08140F);
  static const surface = Color(0xFF10231A);
  static const surfaceHigh = Color(0xFF163024);
  static const field = Color(0xFF14291F);
  static const border = Color(0xFF214A36);
  static const text = Color(0xFFF4FFF9);
  static const muted = Color(0xFF93B5A5);

  // Accents
  static const blue = Color(0xFF3B9EFF);
  static const cyan = Color(0xFF22D3EE);
  static const amber = Color(0xFFFFB020);
  static const red = Color(0xFFFF4D5E);
  static const purple = Color(0xFFA779FF);
  static const pink = Color(0xFFF472B6);
  static const warnBg = Color(0xFF2E250C);

  static Color tint(Color c, double opacity) =>
      c.withAlpha((opacity * 255).round());
}

class AppGradients {
  /// App bars, hero headers and primary buttons.
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00B860), Color(0xFF00A3A3)],
  );

  /// Soft tinted card fill for an accent colour.
  static LinearGradient soft(Color c) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.tint(c, .22), AppColors.tint(c, .06)],
      );
}

/// Gradient background for AppBar.flexibleSpace.
class AppBarGradient extends StatelessWidget {
  const AppBarGradient({super.key});
  @override
  Widget build(BuildContext context) =>
      const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.brand));
}

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: Colors.black,
      secondary: AppColors.blue,
      tertiary: AppColors.purple,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.red,
    ),
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.appBar,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: .2),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.muted,
      type: BottomNavigationBarType.fixed,
      elevation: 12,
      selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      unselectedLabelStyle: TextStyle(fontSize: 11),
    ),
    snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating, backgroundColor: AppColors.surfaceHigh),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary, foregroundColor: Colors.black),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface),
    dividerColor: AppColors.border,
  );
}

import 'package:flutter/material.dart';

/// Jalees visual identity fonts.
class AppFonts {
  const AppFonts._();

  /// Readex Pro — logo and titles.
  static const String display = 'ReadexPro';

  /// IBM Plex Sans Arabic — app interface and buttons.
  static const String body = 'IBMPlexSansArabic';

  /// Noto Naskh Arabic — reading and excerpt texts.
  static const String reading = 'NotoNaskhArabic';
}

/// Jalees brand palette (from the visual identity board).
class AppColors {
  const AppColors._();

  /// Jalees turquoise — primary colour and buttons.
  static const Color primary = Color(0xFF1F7A68);

  /// Dark forest green — dark backgrounds and texts.
  static const Color primaryDark = Color(0xFF13463B);

  /// Amber — notifications and ratings.
  static const Color secondary = Color(0xFFE3A33B);

  /// Mint — accent and highlights.
  static const Color mint = Color(0xFF7FE0C8);

  /// Cream — app background.
  static const Color paper = Color(0xFFF7F2EA);

  /// Dark forest green used for text on light backgrounds.
  static const Color ink = Color(0xFF13463B);

  static const Color muted = Color(0xFF5F7570);
  static const Color line = Color(0xFFDDD5C6);

  static const Color success = Color(0xFF1F7A68);
  static const Color info = Color(0xFF2F6FB3);
  static const Color warning = Color(0xFFE3A33B);
  static const Color danger = Color(0xFFB3423A);

  /// Book cover gradients built from the Jalees palette.
  static const List<List<Color>> coverGradients = [
    [Color(0xFF13463B), Color(0xFF1F7A68)],
    [Color(0xFF1F7A68), Color(0xFF3FA892)],
    [Color(0xFFB7791F), Color(0xFFE3A33B)],
    [Color(0xFF0F5E52), Color(0xFF35A78F)],
    [Color(0xFF7A2E3A), Color(0xFFB05060)],
    [Color(0xFF23395B), Color(0xFF456990)],
    [Color(0xFF5B3A6E), Color(0xFF8A5FA0)],
    [Color(0xFF6D3B2E), Color(0xFFA96B4A)],
  ];
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.secondary,
      onSecondary: AppColors.primaryDark,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outlineVariant: AppColors.line,
      error: AppColors.danger,
    );

    return _base(scheme).copyWith(
      scaffoldBackgroundColor: AppColors.paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.mint,
      onPrimary: AppColors.primaryDark,
      secondary: AppColors.secondary,
      onSecondary: AppColors.primaryDark,
      surface: const Color(0xFF10302A),
      onSurface: AppColors.paper,
      outlineVariant: const Color(0xFF275049),
      error: const Color(0xFFFF8A80),
    );

    return _base(scheme).copyWith(
      scaffoldBackgroundColor: AppColors.primaryDark,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    final color = scheme.onSurface;
    final secondaryColor = scheme.onSurfaceVariant;

    TextStyle display(double size, FontWeight weight) => TextStyle(
      fontFamily: AppFonts.display,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.3,
    );

    TextStyle body(double size, [FontWeight weight = FontWeight.w400]) => TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.5,
    );

    return TextTheme(
      displayLarge: display(42, FontWeight.w700),
      displayMedium: display(34, FontWeight.w700),
      displaySmall: display(28, FontWeight.w700),
      headlineLarge: display(26, FontWeight.w600),
      headlineMedium: display(22, FontWeight.w600),
      headlineSmall: display(20, FontWeight.w600),
      titleLarge: display(18, FontWeight.w600),
      titleMedium: display(16, FontWeight.w600),
      titleSmall: body(14, FontWeight.w600),
      bodyLarge: body(15),
      bodyMedium: body(14),
      bodySmall: body(12).copyWith(color: secondaryColor),
      labelLarge: body(14, FontWeight.w600),
      labelMedium: body(12, FontWeight.w600),
      labelSmall: body(11).copyWith(color: secondaryColor),
    );
  }

  static ThemeData _base(ColorScheme scheme) {
    final isDark = scheme.brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF163B34) : Colors.white;
    final fieldColor = isDark ? const Color(0xFF12332D) : Colors.white;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppFonts.body,
      fontFamilyFallback: const [AppFonts.display, 'Segoe UI', 'Tahoma', 'Arial'],
      textTheme: _textTheme(scheme),
      visualDensity: VisualDensity.standard,
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fieldColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.error),
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: isDark ? const Color(0xFF163B34) : Colors.white,
        selectedColor: scheme.primary,
        labelStyle: TextStyle(
          fontFamily: AppFonts.body,
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: AppFonts.body,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF12332D) : Colors.white,
        indicatorColor: AppColors.mint.withValues(alpha: isDark ? 0.22 : 0.45),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.7), space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: const TextStyle(fontFamily: AppFonts.body, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
    );
  }
}

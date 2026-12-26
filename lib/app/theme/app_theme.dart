import 'package:akari/app/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTheme {
  static const _fontFallbacks = <String>[
    'Noto Sans CJK JP',
    'Noto Sans JP',
    'Hiragino Sans',
    'Yu Gothic',
    'sans-serif',
  ];

  static TextStyle _outfit({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    FontStyle? fontStyle,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontStyle: fontStyle,
    ).copyWith(fontFamilyFallback: _fontFallbacks);
  }

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.jade,
        onPrimary: AppColors.nightDeep,
        secondary: AppColors.coral,
        onSecondary: AppColors.mist,
        tertiary: AppColors.gold,
        surface: AppColors.nightMid,
        onSurface: AppColors.mist,
        error: AppColors.coral,
      ),
      scaffoldBackgroundColor: AppColors.nightDeep,
      fontFamilyFallback: _fontFallbacks,
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displayLarge: _outfit(
          fontSize: 56,
          fontWeight: FontWeight.w600,
          height: 1.1,
          letterSpacing: -0.5,
          color: AppColors.jade,
        ),
        headlineMedium: _outfit(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: AppColors.mist,
        ),
        titleLarge: _outfit(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: AppColors.mist,
        ),
        titleMedium: _outfit(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.mist,
        ),
        bodyLarge: _outfit(fontSize: 17, height: 1.45, color: AppColors.mist),
        bodyMedium: _outfit(
          fontSize: 15,
          height: 1.45,
          color: AppColors.mistMuted,
        ),
        labelLarge: _outfit(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: AppColors.jade,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.mist,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: _outfit(
          color: AppColors.mist,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.jade,
          foregroundColor: AppColors.nightDeep,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: _outfit(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.mist,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: AppColors.glassStroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.nightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.glassStroke),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.glassStroke,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.nightDeep;
          }
          return AppColors.mistMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.jade;
          return AppColors.nightCard;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.nightCard,
        contentTextStyle: _outfit(color: AppColors.mist),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

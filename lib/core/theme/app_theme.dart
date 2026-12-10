import 'package:flutter/material.dart';
import 'package:notes/core/theme/app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final background = isDark
        ? AppColors.darkBackground
        : AppColors.lightBackground;

    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF8A7FB8),
          brightness: brightness,
        ).copyWith(
          surface: background,
          onSurface: isDark ? AppColors.cream : AppColors.ink,
          surfaceContainerHighest: isDark
              ? AppColors.darkSurface
              : Colors.white,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF2A2A30) : AppColors.ink,
        contentTextStyle: const TextStyle(color: AppColors.cream),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.cream,
        selectionColor: AppColors.cream.withValues(alpha: 0.3),
        selectionHandleColor: AppColors.cream,
      ),
      textTheme: Typography.material2021(platform: TargetPlatform.android)
          .englishLike
          .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
    );
  }
}

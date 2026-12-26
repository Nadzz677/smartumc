import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';

/// Material theme for the shared SmartUMC Android and web application.
abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.brandCyan,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.actionBlue,
          secondary: AppColors.brandCyan,
          surface: AppColors.white,
          onSurface: AppColors.ink,
        );

    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: const BorderSide(color: AppColors.paleBlueBorder),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      colorScheme: colorScheme,
      extensions: const <ThemeExtension<dynamic>>[SmartUmcColors.light],
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: AppColors.navy,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
        headlineSmall: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
        titleLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
        titleMedium: TextStyle(
          color: AppColors.navy,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
        bodyLarge: TextStyle(
          color: AppColors.body,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: AppColors.body,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          color: AppColors.navy,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 2,
        shadowColor: AppColors.ink.withValues(alpha: 0.08),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paleBlue,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        hintStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        errorStyle: TextStyle(
          color: colorScheme.error,
          fontSize: 12,
          height: 1.25,
        ),
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.actionBlue, width: 1.5),
        ),
        errorBorder: outline.copyWith(
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          ),
          foregroundColor: const WidgetStatePropertyAll(AppColors.white),
          backgroundColor: const WidgetStatePropertyAll(AppColors.actionBlue),
          elevation: const WidgetStatePropertyAll(2),
          shadowColor: WidgetStatePropertyAll(
            AppColors.brandCyan.withValues(alpha: 0.25),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.actionBlue,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        ),
      ),
      dividerColor: AppColors.divider,
    );
  }

  static ThemeData get dark {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.darkCyan,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.darkCyan,
          secondary: AppColors.brandCyan,
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkInk,
        );

    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.input),
      borderSide: const BorderSide(color: AppColors.darkBorder),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      colorScheme: colorScheme,
      extensions: const <ThemeExtension<dynamic>>[SmartUmcColors.dark],
      scaffoldBackgroundColor: AppColors.darkBackground,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: AppColors.darkInk,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
        headlineSmall: TextStyle(
          color: AppColors.darkInk,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
        titleLarge: TextStyle(
          color: AppColors.darkInk,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
        titleMedium: TextStyle(
          color: AppColors.darkInk,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
        bodyLarge: TextStyle(
          color: AppColors.darkBody,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: AppColors.darkBody,
          fontSize: 13,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: AppColors.darkMuted,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          color: AppColors.darkInk,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        hintStyle: const TextStyle(
          color: AppColors.darkMuted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        errorStyle: TextStyle(
          color: colorScheme.error,
          fontSize: 12,
          height: 1.25,
        ),
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(color: AppColors.darkCyan, width: 1.5),
        ),
        errorBorder: outline.copyWith(
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: outline.copyWith(
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          ),
          foregroundColor: const WidgetStatePropertyAll(AppColors.white),
          backgroundColor: const WidgetStatePropertyAll(AppColors.brandCyan),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.input),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkCyan,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        ),
      ),
      dividerColor: AppColors.darkBorder,
    );
  }

  /// SmartUMC light [ShadThemeData] mapped to [SmartUmcColors.light] tokens.
  static ShadThemeData get shadLight => ShadThemeData(
    brightness: Brightness.light,
    colorScheme: const ShadSlateColorScheme.light(
      background: AppColors.background,
      foreground: AppColors.ink,
      card: AppColors.white,
      cardForeground: AppColors.ink,
      popover: AppColors.white,
      popoverForeground: AppColors.ink,
      primary: AppColors.actionBlue,
      primaryForeground: AppColors.white,
      secondary: AppColors.paleBlue,
      secondaryForeground: AppColors.navy,
      muted: Color(0xFFF1F5F9),
      mutedForeground: AppColors.slate,
      accent: AppColors.paleBlue,
      accentForeground: AppColors.brandCyan,
      destructive: Color(0xFFDC2626),
      destructiveForeground: AppColors.white,
      border: AppColors.progressTrack,
      input: AppColors.paleBlueBorder,
      ring: AppColors.brandCyan,
    ),
    radius: BorderRadius.circular(14),
    textTheme: ShadTextTheme(family: 'PlusJakartaSans'),
  );

  /// SmartUMC dark [ShadThemeData] mapped to [SmartUmcColors.dark] tokens.
  static ShadThemeData get shadDark => ShadThemeData(
    brightness: Brightness.dark,
    colorScheme: const ShadSlateColorScheme.dark(
      background: AppColors.darkBackground,
      foreground: AppColors.darkInk,
      card: AppColors.darkSurface,
      cardForeground: AppColors.darkInk,
      popover: AppColors.darkSurface,
      popoverForeground: AppColors.darkInk,
      primary: AppColors.darkCyan,
      primaryForeground: AppColors.darkBackground,
      secondary: AppColors.darkSurfaceElevated,
      secondaryForeground: AppColors.darkInk,
      muted: AppColors.darkSurfaceElevated,
      mutedForeground: AppColors.darkMuted,
      accent: AppColors.darkSurfaceElevated,
      accentForeground: AppColors.darkCyan,
      destructive: Color(0xFFEF4444),
      destructiveForeground: AppColors.white,
      border: AppColors.darkBorder,
      input: AppColors.darkBorder,
      ring: AppColors.darkCyan,
    ),
    radius: BorderRadius.circular(14),
    textTheme: ShadTextTheme(family: 'PlusJakartaSans'),
  );

  /// Bridges [MaterialApp] light/dark/system brightness into [ShadAnimatedTheme]
  /// so Material and `shadcn_ui` widgets transition in unison at 60 fps.
  static Widget shadBuilder(BuildContext context, Widget? child) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ShadAnimatedTheme(
      data: isDark ? shadDark : shadLight,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
      child: child ?? const SizedBox.shrink(),
    );
  }
}

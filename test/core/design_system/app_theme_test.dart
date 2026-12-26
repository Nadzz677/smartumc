import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:smartumc/core/design_system/app_colors.dart';
import 'package:smartumc/core/design_system/app_theme.dart';

void main() {
  test('light theme uses the approved SmartUMC palette and PlusJakartaSans', () {
    final theme = AppTheme.light;

    expect(theme.textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
    expect(theme.colorScheme.secondary, AppColors.brandCyan);
    expect(theme.colorScheme.primary, AppColors.actionBlue);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.inputDecorationTheme.fillColor, AppColors.paleBlue);
  });

  test('dark theme uses the low-glare SmartUMC slate-navy palette', () {
    final theme = AppTheme.dark;

    expect(theme.colorScheme.brightness.name, 'dark');
    expect(theme.scaffoldBackgroundColor, AppColors.darkBackground);
    expect(theme.colorScheme.surface, AppColors.darkSurface);
  });

  test('ShadThemeData tokens match SmartUMC light and dark palettes', () {
    expect(AppTheme.shadLight.brightness, Brightness.light);
    expect(AppTheme.shadLight.colorScheme.background, AppColors.background);
    expect(AppTheme.shadLight.colorScheme.card, AppColors.white);
    expect(AppTheme.shadLight.colorScheme.primary, AppColors.actionBlue);

    expect(AppTheme.shadDark.brightness, Brightness.dark);
    expect(AppTheme.shadDark.colorScheme.background, AppColors.darkBackground);
    expect(AppTheme.shadDark.colorScheme.card, AppColors.darkSurface);
    expect(AppTheme.shadDark.colorScheme.primary, AppColors.darkCyan);
  });

  testWidgets('AppTheme.shadBuilder syncs ShadTheme with MaterialApp themeMode', (
    tester,
  ) async {
    Brightness? resolved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        builder: AppTheme.shadBuilder,
        home: Builder(
          builder: (context) {
            resolved = ShadTheme.of(context).brightness;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(resolved, Brightness.dark);
  });
}

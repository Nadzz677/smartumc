import 'package:flutter/material.dart';

/// Frame-interpolated palette attached to [ThemeData.extensions] so toggling
/// between light and dark themes smoothly cross-fades every surface, border,
/// and text color in unison at 60 fps rather than snapping at 50%.
@immutable
class SmartUmcColors extends ThemeExtension<SmartUmcColors> {
  const SmartUmcColors({
    required this.background,
    required this.surface,
    required this.paleSurface,
    required this.ink,
    required this.body,
    required this.muted,
    required this.border,
    required this.divider,
    required this.accent,
  });

  final Color background;
  final Color surface;
  final Color paleSurface;
  final Color ink;
  final Color body;
  final Color muted;
  final Color border;
  final Color divider;
  final Color accent;

  static const light = SmartUmcColors(
    background: AppColors.background,
    surface: AppColors.white,
    paleSurface: AppColors.paleBlue,
    ink: AppColors.ink,
    body: AppColors.body,
    muted: AppColors.slate,
    border: AppColors.progressTrack,
    divider: Color(0xFFF1F5F9),
    accent: AppColors.brandCyan,
  );

  static const dark = SmartUmcColors(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    paleSurface: AppColors.darkSurfaceElevated,
    ink: AppColors.darkInk,
    body: AppColors.darkBody,
    muted: AppColors.darkMuted,
    border: AppColors.darkBorder,
    divider: AppColors.darkBorder,
    accent: AppColors.darkCyan,
  );

  @override
  SmartUmcColors copyWith({
    Color? background,
    Color? surface,
    Color? paleSurface,
    Color? ink,
    Color? body,
    Color? muted,
    Color? border,
    Color? divider,
    Color? accent,
  }) {
    return SmartUmcColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      paleSurface: paleSurface ?? this.paleSurface,
      ink: ink ?? this.ink,
      body: body ?? this.body,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      accent: accent ?? this.accent,
    );
  }

  @override
  SmartUmcColors lerp(ThemeExtension<SmartUmcColors>? other, double t) {
    if (other is! SmartUmcColors) return this;
    return SmartUmcColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      paleSurface: Color.lerp(paleSurface, other.paleSurface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      body: Color.lerp(body, other.body, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
    );
  }
}

/// Color tokens sampled from the approved SmartUMC Figma login design,
/// paired with a low-glare slate-navy dark palette.
abstract final class AppColors {
  static const brandCyan = Color(0xFF0085B0);
  static const actionBlue = Color(0xFF1A6EBF);
  static const brandNavy = Color(0xFF163653);
  static const navy = Color(0xFF1A3A5C);
  static const ink = Color(0xFF0F172A);
  static const body = Color(0xFF22252A);
  static const slate = Color(0xFF64748B);
  static const muted = Color(0xFF50647A);
  static const background = Color(0xFFF8FAFC);
  static const paleBlue = Color(0xFFF0F6FF);
  static const paleBlueBorder = Color(0xFFC8D8EC);
  static const divider = Color(0xFFE0E8F0);
  static const progressTrack = Color(0xFFE2E8F0);
  static const white = Color(0xFFFFFFFF);

  // Dark theme palette (soft slate-navy, low glare).
  static const darkBackground = Color(0xFF0F172A);
  static const darkSurface = Color(0xFF1E293B);
  static const darkSurfaceElevated = Color(0xFF263348);
  static const darkBorder = Color(0xFF334155);
  static const darkInk = Color(0xFFF1F5F9);
  static const darkBody = Color(0xFFCBD5E1);
  static const darkMuted = Color(0xFF94A3B8);
  static const darkCyan = Color(0xFF38BDF8);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static SmartUmcColors _tokens(BuildContext context) =>
      Theme.of(context).extension<SmartUmcColors>() ??
      (isDark(context) ? SmartUmcColors.dark : SmartUmcColors.light);

  static Color backgroundOf(BuildContext context) => _tokens(context).background;

  static Color surfaceOf(BuildContext context) => _tokens(context).surface;

  static Color paleSurfaceOf(BuildContext context) =>
      _tokens(context).paleSurface;

  static Color inkOf(BuildContext context) => _tokens(context).ink;

  static Color bodyOf(BuildContext context) => _tokens(context).body;

  static Color mutedOf(BuildContext context) => _tokens(context).muted;

  static Color borderOf(BuildContext context) => _tokens(context).border;

  static Color dividerOf(BuildContext context) => _tokens(context).divider;

  static Color accentOf(BuildContext context) => _tokens(context).accent;
}

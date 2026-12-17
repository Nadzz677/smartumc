import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_spacing.dart';
import '../../core/design_system/widgets/login_background.dart';
import '../../core/design_system/widgets/smart_umc_app_icon.dart';

/// Initial loading screen matching the SmartUMC Figma Splash Screen (237:182).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _loopController;

  late final Animation<double> _brandFade;
  late final Animation<double> _brandScale;
  late final Animation<double> _quoteFade;
  late final Animation<Offset> _quoteSlide;
  late final Animation<double> _loaderFade;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..forward();

    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();

    _brandFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    _brandScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.60, curve: Curves.easeOutCubic),
      ),
    );
    _quoteFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.20, 0.80, curve: Curves.easeOutCubic),
    );
    _quoteSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.20, 0.80, curve: Curves.easeOutCubic),
      ),
    );
    _loaderFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _loopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LoginBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final topInset = MediaQuery.paddingOf(context).top;
              final headerTop = (120 - topInset).clamp(28.0, 120.0);
              final contentWidth = math.min(constraints.maxWidth, 393.0);

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: SizedBox(
                      width: contentWidth,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          FadeTransition(
                            opacity: _brandFade,
                            child: ScaleTransition(
                              scale: _brandScale,
                              child: Column(
                                children: [
                                  SizedBox(height: headerTop),
                                  Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.brandCyan.withValues(
                                            alpha: 0.12,
                                          ),
                                          blurRadius: 18,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: SmartUmcAppIcon(
                                        size: 108,
                                        borderRadius: 24,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 23),
                                  const Text(
                                    'SmartUMC',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.brandNavy,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w700,
                                      height: 1.18,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  const Text(
                                    'Your campus, connected.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.brandCyan,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          FadeTransition(
                            opacity: _quoteFade,
                            child: SlideTransition(
                              position: _quoteSlide,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 40,
                                ),
                                child: Column(
                                  children: [
                                    SizedBox(
                                      width: 56,
                                      height: 56,
                                      child: Center(
                                        child: SvgPicture.asset(
                                          'assets/design/login/book_open.svg',
                                          width: 32,
                                          height: 32,
                                          fit: BoxFit.contain,
                                          excludeFromSemantics: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    const Text(
                                      '“The beautiful thing about learning is that no one can take it away from you.”',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.brandNavy,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w500,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    const Text(
                                      'B.B. King',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.slate,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          FadeTransition(
                            opacity: _loaderFade,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 44),
                              child: Column(
                                children: [
                                  const Text(
                                    'Preparing your campus experience...',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.slate,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  RepaintBoundary(
                                    child: _SmoothProgressBar(
                                      animation: _loopController,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  RepaintBoundary(
                                    child: _PulsingDots(
                                      animation: _loopController,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SmoothProgressBar extends StatelessWidget {
  const _SmoothProgressBar({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 4,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.progressTrack,
        borderRadius: BorderRadius.circular(999),
      ),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(animation.value);
          // Smoothly glides from off-left (-0.45) to off-right (1.05) with
          // natural stretch in the middle for a fluid 60fps feel.
          final barWidth = 76.0 + 48.0 * math.sin(t * math.pi);
          final left = -barWidth + (220.0 + barWidth) * t;
          return Stack(
            children: [
              Positioned(
                left: left,
                top: 0,
                bottom: 0,
                width: barWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF38BDF8),
                        AppColors.brandCyan,
                        Color(0xFF0284C7),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PulsingDots extends StatelessWidget {
  const _PulsingDots({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final phase = animation.value * 2 * math.pi;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final wave = math.sin(phase - index * 0.85);
            final normalized = (wave + 1) / 2; // 0..1
            final scale = 0.8 + 0.35 * normalized;
            final opacity = 0.35 + 0.65 * normalized;
            final lift = -2.0 * normalized;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Transform.translate(
                offset: Offset(0, lift),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: const SizedBox(
                      width: 6,
                      height: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.brandCyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/design_system/app_colors.dart';
import '../widgets/student_page_scaffold.dart';

/// Figma-aligned top bar for Settings and its sub-pages.
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    required this.screenKey,
    required this.title,
    required this.body,
    super.key,
  });

  final Key screenKey;
  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final backAction = StudentNavigationScope.maybeOf(context);
    return Scaffold(
      key: screenKey,
      backgroundColor: AppColors.backgroundOf(context),
      body: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              boxShadow: AppColors.isDark(context)
                  ? null
                  : const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 4,
                        offset: Offset.zero,
                      ),
                    ],
              border: AppColors.isDark(context)
                  ? const Border(
                      bottom: BorderSide(color: AppColors.darkBorder),
                    )
                  : null,
            ),
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Row(
                      children: [
                        if (backAction != null)
                          Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              key: const ValueKey('student-back'),
                              onTap: backAction,
                              borderRadius: BorderRadius.circular(12),
                              child: Semantics(
                                button: true,
                                label: 'Back',
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Center(
                                    child: SvgPicture.asset(
                                      'assets/design/settings/arrow_left.svg',
                                      width: 20,
                                      height: 20,
                                      fit: BoxFit.contain,
                                      colorFilter: ColorFilter.mode(
                                        AppColors.inkOf(context),
                                        BlendMode.srcIn,
                                      ),
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 40, height: 40),
                        Expanded(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkOf(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40, height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: body,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: Color(0xFF94A3B8),
      ),
    );
  }
}

class SettingsSurfaceCard extends StatelessWidget {
  const SettingsSurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : AppColors.divider.withValues(alpha: 0.55),
        ),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 4,
                  offset: Offset(4, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

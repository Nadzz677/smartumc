import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_spacing.dart';

class StudentBottomNavigation extends StatelessWidget {
  const StudentBottomNavigation({
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = <({String label, String asset})>[
    (label: 'Home', asset: 'assets/design/home/nav_home.svg'),
    (label: 'Activities', asset: 'assets/design/home/nav_activities.svg'),
    (label: 'QR', asset: 'assets/design/home/nav_qr.svg'),
    (label: 'Events', asset: 'assets/design/home/nav_events.svg'),
    (label: 'Profile', asset: 'assets/design/home/nav_profile.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: SizedBox(
        height: 78,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOutCubic,
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(32),
                border: isDark ? Border.all(color: AppColors.darkBorder) : null,
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.10),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              child: Row(
                children: List.generate(_items.length, (index) {
                  if (index == 2) return _qrButton();
                  return Expanded(child: _tab(index));
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(int index) {
    final item = _items[index];
    final selected = selectedIndex == index;
    return Builder(
      builder: (context) {
        final color = selected
            ? AppColors.accentOf(context)
            : (AppColors.isDark(context)
                  ? AppColors.darkMuted
                  : const Color(0xFF9C9C9C));
        return Semantics(
          button: true,
          selected: selected,
          label: item.label,
          child: InkWell(
            key: ValueKey('student-tab-${item.label.toLowerCase()}'),
            borderRadius: BorderRadius.circular(32),
            onTap: () => onSelected(index),
            child: SizedBox.expand(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.12 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutBack,
                    child: SvgPicture.asset(
                      item.asset,
                      width: 22,
                      height: 22,
                      fit: BoxFit.contain,
                      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      color: color,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                    child: Text(item.label),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _qrButton() => SizedBox(
    width: 66,
    child: Align(
      alignment: Alignment.topCenter,
      child: Transform.translate(
        offset: const Offset(0, -12),
        child: Semantics(
          button: true,
          label: 'QR scanner',
          selected: selectedIndex == 2,
          child: InkWell(
            key: const ValueKey('student-tab-qr'),
            onTap: () => onSelected(2),
            customBorder: const CircleBorder(),
            child: Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.brandCyan,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x30000000),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    'assets/design/home/nav_qr.svg',
                    width: 22,
                    height: 22,
                    fit: BoxFit.contain,
                    colorFilter: const ColorFilter.mode(
                      AppColors.white,
                      BlendMode.srcIn,
                    ),
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'QR',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

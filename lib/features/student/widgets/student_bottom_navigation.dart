import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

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

  static const _items = <({String label, IconData icon})>[
    (label: 'Home', icon: LucideIcons.house),
    (label: 'Activities', icon: LucideIcons.bookOpen),
    (label: 'QR', icon: LucideIcons.qrCode),
    (label: 'Events', icon: LucideIcons.megaphone),
    (label: 'Profile', icon: LucideIcons.userRound),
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
            child: Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: isDark
                      ? AppColors.borderOf(context)
                      : Colors.transparent,
                ),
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
                  : const Color(0xFF94A3B8));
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
                    child: Icon(item.icon, size: 21, color: color),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.qrCode, size: 21, color: AppColors.white),
                  SizedBox(height: 2),
                  Text(
                    'QR',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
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

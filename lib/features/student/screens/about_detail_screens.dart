import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/widgets/smart_umc_app_icon.dart';
import '../settings/student_settings_widgets.dart';

/// Dedicated Privacy & Policy page for the SmartUMC Student app.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-privacy-policy'),
      title: 'Privacy & Policy',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AboutHeroCard(
            icon: LucideIcons.shieldCheck,
            iconBg: isDark
                ? const Color(0xFF172B44)
                : const Color(0xFFEFF6FF),
            iconColor: accent,
            badgeLabel: 'UPDATED · SESSION 2026/2027',
            title: 'Your Campus Data, Protected',
            description:
                'SmartUMC collects only the academic and attendance information needed to support your classes, timetable, and QR check-ins.',
          ),
          const SizedBox(height: 18),
          const SettingsSectionLabel('What we collect'),
          const SizedBox(height: 10),
          _PolicySectionCard(
            icon: LucideIcons.database,
            iconBg: isDark
                ? const Color(0xFF172B44)
                : const Color(0xFFEFF6FF),
            iconColor: accent,
            title: 'Academic & Profile Records',
            items: const [
              'Basic student identity such as full name, matric number, programme, and enrolled courses.',
              'Attendance scan timestamps and lecturer verification outcomes for your scheduled classes.',
              'Support requests you voluntarily submit through Help & Support.',
            ],
          ),
          const SizedBox(height: 12),
          _PolicySectionCard(
            icon: LucideIcons.camera,
            iconBg: isDark
                ? const Color(0xFF123328)
                : const Color(0xFFECFDF5),
            iconColor: isDark
                ? const Color(0xFF34D399)
                : const Color(0xFF059669),
            title: 'Camera & Location Access',
            items: const [
              'Your camera is only active while you are scanning an attendance QR code in class.',
              'Location is checked only at the moment of a physical-class QR scan, never in the background.',
              'If GPS is turned off or unavailable indoors, your scan still goes through for your lecturer to review.',
            ],
          ),
          const SizedBox(height: 12),
          _PolicySectionCard(
            icon: LucideIcons.lock,
            iconBg: isDark
                ? const Color(0xFF23254A)
                : const Color(0xFFEEF2FF),
            iconColor: isDark
                ? const Color(0xFF818CF8)
                : const Color(0xFF4F46E5),
            title: 'Security & Confidentiality',
            items: const [
              'Passwords are stored securely for sign-in and are never visible in student records.',
              'Only authorized lecturers and university administrators can view class attendance rosters.',
              'For account recovery or data enquiries, contact the university administrator via Settings > Security & Password.',
            ],
          ),
        ],
      ),
    );
  }
}

/// Dedicated Terms of Use page for the SmartUMC Student app.
class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-terms-of-use'),
      title: 'Terms of Use',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AboutHeroCard(
            icon: LucideIcons.fileCheck,
            iconBg: isDark
                ? const Color(0xFF172B44)
                : const Color(0xFFEFF6FF),
            iconColor: accent,
            badgeLabel: 'ACADEMIC PORTAL TERMS',
            title: 'SmartUMC Usage Guidelines',
            description:
                'By signing in and using SmartUMC, you agree to use campus tools responsibly and uphold academic integrity across all attendance sessions.',
          ),
          const SizedBox(height: 18),
          const SettingsSectionLabel('Key terms'),
          const SizedBox(height: 10),
          _PolicySectionCard(
            icon: LucideIcons.shield,
            iconBg: isDark
                ? const Color(0xFF172B44)
                : const Color(0xFFEFF6FF),
            iconColor: accent,
            title: 'Authorized Campus Accounts',
            items: const [
              'SmartUMC is intended solely for registered students and authorized university staff.',
              'Keep your matric credentials confidential and do not share your account with another person.',
              'University administration may deactivate accounts that violate campus policies.',
            ],
          ),
          const SizedBox(height: 12),
          _PolicySectionCard(
            icon: LucideIcons.qrCode,
            iconBg: isDark
                ? const Color(0xFF2B2224)
                : const Color(0xFFFFF7ED),
            iconColor: isDark
                ? const Color(0xFFFB923C)
                : const Color(0xFFEA580C),
            title: 'Attendance Integrity',
            items: const [
              'QR attendance scans must be submitted personally while attending your scheduled class.',
              'Attempting to forge, replay, or share time-limited attendance QR codes is prohibited.',
              'Lecturers retain final review authority over attendance records and manual adjustments.',
            ],
          ),
          const SizedBox(height: 12),
          _PolicySectionCard(
            icon: LucideIcons.scale,
            iconBg: isDark
                ? const Color(0xFF123328)
                : const Color(0xFFECFDF5),
            iconColor: isDark
                ? const Color(0xFF34D399)
                : const Color(0xFF059669),
            title: 'Academic Project Notice',
            items: const [
              'SmartUMC was developed as a Diploma in Information Technology (DIT) Final Year Project.',
              'Schedules, bulletins, and profiles shown in this demonstration use representative 2026/2027 academic session data.',
            ],
          ),
        ],
      ),
    );
  }
}

/// Dedicated Development Team & Credits page for the SmartUMC Student app.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);
    final accent = AppColors.accentOf(context);
    final border = AppColors.borderOf(context);
    final divider = AppColors.dividerOf(context);

    return SettingsScaffold(
      screenKey: const ValueKey('student-screen-credits'),
      title: 'Development Team & Credits',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShadCard(
            width: double.infinity,
            columnCrossAxisAlignment: CrossAxisAlignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            radius: BorderRadius.circular(20),
            backgroundColor: AppColors.surfaceOf(context),
            border: ShadBorder.all(
              color: isDark
                  ? AppColors.darkBorder
                  : border.withValues(alpha: 0.8),
              width: 1,
            ),
            shadows: isDark
                ? const []
                : [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SmartUmcAppIcon(size: 72, borderRadius: 18),
                  const SizedBox(height: 14),
                  Text(
                    'SmartUMC',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ShadBadge.secondary(
                    backgroundColor: isDark
                        ? const Color(0xFF172B44)
                        : const Color(0xFFEFF6FF),
                    hoverBackgroundColor: isDark
                        ? const Color(0xFF172B44)
                        : const Color(0xFFEFF6FF),
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    child: Text(
                      'VERSION 1.0.0 · FYP EDITION',
                      style: TextStyle(
                        color: accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Diploma in Information Technology (DIT)\nAcademic Session 2026/2027',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 13, height: 1.45),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const SettingsSectionLabel('Project team'),
          const SizedBox(height: 10),
          ShadCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            radius: BorderRadius.circular(20),
            backgroundColor: AppColors.surfaceOf(context),
            border: ShadBorder.all(
              color: isDark
                  ? AppColors.darkBorder
                  : border.withValues(alpha: 0.8),
              width: 1,
            ),
            shadows: isDark
                ? const []
                : [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
            child: Column(
              children: [
                _CreditRow(
                  icon: LucideIcons.sparkles,
                  iconBg: isDark
                      ? const Color(0xFF172B44)
                      : const Color(0xFFEFF6FF),
                  iconColor: accent,
                  title: 'Mobile & UI/UX Engineering',
                  subtitle: 'Student Android application, design system & animations',
                ),
                Divider(height: 1, color: divider),
                _CreditRow(
                  icon: LucideIcons.shieldCheck,
                  iconBg: isDark
                      ? const Color(0xFF123328)
                      : const Color(0xFFECFDF5),
                  iconColor: isDark
                      ? const Color(0xFF34D399)
                      : const Color(0xFF059669),
                  title: 'Backend & Attendance Security',
                  subtitle: 'Role verification, QR validation & attendance integrity',
                ),
                Divider(height: 1, color: divider),
                _CreditRow(
                  icon: LucideIcons.award,
                  iconBg: isDark
                      ? const Color(0xFF2B2224)
                      : const Color(0xFFFFF7ED),
                  iconColor: isDark
                      ? const Color(0xFFFB923C)
                      : const Color(0xFFEA580C),
                  title: 'Academic Portals & Quality Assurance',
                  subtitle: 'Lecturer & Administration web dashboards and testing',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SettingsSectionLabel('Design & open-source credits'),
          const SizedBox(height: 10),
          ShadCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            radius: BorderRadius.circular(20),
            backgroundColor: AppColors.surfaceOf(context),
            border: ShadBorder.all(
              color: isDark
                  ? AppColors.darkBorder
                  : border.withValues(alpha: 0.8),
              width: 1,
            ),
            shadows: isDark
                ? const []
                : [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
            child: Column(
              children: [
                _CreditRow(
                  icon: LucideIcons.code,
                  iconBg: isDark
                      ? const Color(0xFF172B44)
                      : const Color(0xFFEFF6FF),
                  iconColor: accent,
                  title: 'Flutter Framework',
                  subtitle: 'Cross-platform UI toolkit for mobile and web',
                ),
                Divider(height: 1, color: divider),
                _CreditRow(
                  icon: LucideIcons.layers,
                  iconBg: isDark
                      ? const Color(0xFF23254A)
                      : const Color(0xFFEEF2FF),
                  iconColor: isDark
                      ? const Color(0xFF818CF8)
                      : const Color(0xFF4F46E5),
                  title: 'shadcn_ui & Lucide Icons',
                  subtitle: 'Accessible UI primitives and crisp vector iconography',
                ),
                Divider(height: 1, color: divider),
                _CreditRow(
                  icon: LucideIcons.heart,
                  iconBg: isDark
                      ? const Color(0xFF3B1818)
                      : const Color(0xFFFEF2F2),
                  iconColor: isDark
                      ? const Color(0xFFF87171)
                      : const Color(0xFFDC2626),
                  title: 'Plus Jakarta Sans',
                  subtitle: 'Open-source geometric typeface by Tokotype',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutHeroCard extends StatelessWidget {
  const _AboutHeroCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.badgeLabel,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String badgeLabel;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final border = AppColors.borderOf(context);
    return ShadCard(
      padding: const EdgeInsets.all(18),
      radius: BorderRadius.circular(20),
      backgroundColor: AppColors.surfaceOf(context),
      border: ShadBorder.all(
        color: isDark ? AppColors.darkBorder : border.withValues(alpha: 0.8),
        width: 1,
      ),
      shadows: isDark
          ? const []
          : [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: ShadBadge.secondary(
                  backgroundColor: iconBg,
                  hoverBackgroundColor: iconBg,
                  foregroundColor: iconColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  child: Text(
                    badgeLabel,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              color: AppColors.inkOf(context),
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              color: AppColors.mutedOf(context),
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySectionCard extends StatelessWidget {
  const _PolicySectionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.items,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final border = AppColors.borderOf(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);

    return ShadCard(
      padding: const EdgeInsets.all(18),
      radius: BorderRadius.circular(20),
      backgroundColor: AppColors.surfaceOf(context),
      border: ShadBorder.all(
        color: isDark ? AppColors.darkBorder : border.withValues(alpha: 0.8),
        width: 1,
      ),
      shadows: isDark
          ? const []
          : [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: iconColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    items[i],
                    style: TextStyle(
                      color: muted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CreditRow extends StatelessWidget {
  const _CreditRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.inkOf(context),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.mutedOf(context),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

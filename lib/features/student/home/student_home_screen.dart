import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/academics/academic_models.dart';
import '../../../core/academics/academic_repository.dart';
import '../../../core/authentication/auth_user.dart';
import '../../../core/design_system/app_colors.dart';
import 'home_schedule_summary.dart';

typedef PortalUrlLauncher = Future<bool> Function(Uri uri);

Future<bool> _defaultPortalLauncher(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({
    required this.user,
    required this.repository,
    required this.onOpenTimetable,
    this.onOpenActivities,
    this.onOpenEvents,
    this.nowProvider = DateTime.now,
    this.portalLauncher = _defaultPortalLauncher,
    super.key,
  });

  final AuthUser user;
  final AcademicRepository repository;
  final VoidCallback onOpenTimetable;
  final VoidCallback? onOpenActivities;
  final VoidCallback? onOpenEvents;
  final DateTime Function() nowProvider;
  final PortalUrlLauncher portalLauncher;

  static const _studentPortalUrl = 'https://vcampus.usas.edu.my/';
  static const _learningPortalUrl = 'https://lms.usas.edu.my/v2/index.php';

  @override
  Widget build(BuildContext context) {
    final now = nowProvider();
    final studentName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!
        : user.matricNumber ?? 'Student';

    return Scaffold(
      key: const ValueKey('student-screen-home'),
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _HomeHeader(
            greeting: greetingForTime(now),
            studentName: studentName,
          ),
          Expanded(
            child: FutureBuilder<AcademicLoadState<List<TimetableEntry>>>(
              future: repository.getStudentTimetable(),
              builder: (context, snapshot) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ClassOverviewCard(
                            timestampText: formatHomeTimestamp(now),
                            snapshot: snapshot,
                            now: now,
                            onOpenTimetable: onOpenTimetable,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Quick Links',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _QuickLinkCard(
                            key: const ValueKey('quick-link-student-portal'),
                            title: 'Student Portal',
                            subtitle: 'Access your virtual campus',
                            icon: Image.asset(
                              'assets/design/home/student_portal_icon.png',
                              width: 37,
                              height: 30,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                            onTap: () => _openPortal(
                              context,
                              label: 'Student Portal',
                              url: _studentPortalUrl,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _QuickLinkCard(
                            key: const ValueKey('quick-link-learning-portal'),
                            title: 'Learning Portal',
                            subtitle: 'Access learning materials and courses',
                            icon: Image.asset(
                              'assets/design/home/learning_portal_icon.png',
                              width: 32,
                              height: 12,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                            onTap: () => _openPortal(
                              context,
                              label: 'Learning Portal',
                              url: _learningPortalUrl,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _QuickLinkCard(
                            key: const ValueKey('quick-link-payment-portal'),
                            title: 'Payment Portal',
                            subtitle: 'Access student payment services',
                            icon: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: Image.asset(
                                'assets/design/home/payment_portal_icon.png',
                                width: 30,
                                height: 30,
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                              ),
                            ),
                            onTap: () => _showMessage(
                              context,
                              'Payment Portal link is not configured yet.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPortal(
    BuildContext context, {
    required String label,
    required String url,
  }) async {
    final uri = Uri.parse(url);
    var launched = false;
    try {
      launched = await portalLauncher(uri);
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      _showMessage(context, 'Unable to open $label right now.');
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
      );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.greeting, required this.studentName});

  final String greeting;
  final String studentName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 2,
            offset: Offset.zero,
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.asset(
                      'assets/design/home/crest_header.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      semanticLabel: 'SmartUMC crest',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          greeting,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: AppColors.slate,
                          ),
                        ),
                        Text(
                          studentName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassOverviewCard extends StatelessWidget {
  const _ClassOverviewCard({
    required this.timestampText,
    required this.snapshot,
    required this.now,
    required this.onOpenTimetable,
  });

  final String timestampText;
  final AsyncSnapshot<AcademicLoadState<List<TimetableEntry>>> snapshot;
  final DateTime now;
  final VoidCallback onOpenTimetable;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider.withValues(alpha: 0.5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6,
            offset: Offset(4, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            timestampText,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w400,
              color: AppColors.slate,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'My Class Schedule',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: InkWell(
                  key: const ValueKey('home-view-full-schedule'),
                  onTap: onOpenTimetable,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Flexible(
                          child: Text(
                            'View full schedule',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandCyan,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        SvgPicture.asset(
                          'assets/design/home/link_next.svg',
                          width: 16.08,
                          height: 16,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!snapshot.hasData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            _ScheduleContent(
              summary: HomeScheduleSummary.fromState(snapshot.data!, now),
            ),
        ],
      ),
    );
  }
}

class _ScheduleContent extends StatelessWidget {
  const _ScheduleContent({required this.summary});

  final HomeScheduleSummary summary;

  @override
  Widget build(BuildContext context) {
    if (summary.items.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < summary.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _ClassStatusCard(item: summary.items[i]),
          ],
        ],
      );
    }

    final (badge, title, subtitle) = switch (summary.status) {
      HomeScheduleStatus.allDoneToday => (
        'ALL DONE',
        "You're all caught up!",
        'No more classes today. View your full schedule.',
      ),
      HomeScheduleStatus.noClassesScheduled => (
        'NO CLASSES',
        'A little breathing room',
        'No classes scheduled. Check your full timetable.',
      ),
      _ => (
        'UNAVAILABLE',
        'Schedule unavailable',
        'Your timetable is unavailable. Please try again later.',
      ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatusChip(
            label: badge,
            background: const Color(0xFFE0F2FE),
            textColor: AppColors.brandCyan,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.slate,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassStatusCard extends StatelessWidget {
  const _ClassStatusCard({required this.item});

  final HomeScheduleItem item;

  @override
  Widget build(BuildContext context) {
    final background = item.isPrimary
        ? const Color(0xFFEFF6FF)
        : AppColors.white;
    final chipBackground = item.isPrimary
        ? const Color(0xFFE0F2FE)
        : const Color(0xFFF1F5F9);
    final chipTextColor = item.isPrimary
        ? AppColors.brandCyan
        : AppColors.slate;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isPrimary
              ? Colors.black.withValues(alpha: 0.06)
              : AppColors.divider.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatusChip(
                label: item.statusBadge,
                background: chipBackground,
                textColor: chipTextColor,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  item.trailingStatus,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandCyan,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.entry.courseName,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${item.entry.courseCode ?? 'Course code unavailable'} · Group ${item.entry.groupId}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.slate,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.entry.venue,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.slate,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  format12HourRange(item.entry.startTime, item.entry.endTime),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.slate,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.background,
    required this.textColor,
  });

  final String label;
  final Color background;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _QuickLinkCard extends StatelessWidget {
  const _QuickLinkCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider.withValues(alpha: 0.5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6,
            offset: Offset(4, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(child: icon),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: AppColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SvgPicture.asset(
                    'assets/design/home/external_link.svg',
                    width: 18,
                    height: 18,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

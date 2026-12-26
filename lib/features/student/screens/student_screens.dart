import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/authentication/auth_user.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_spacing.dart';
import '../../../core/design_system/widgets/smart_umc_app_icon.dart';
import '../../../core/media/web_file_picker.dart';
import '../portal/student_portal_models.dart';
import '../portal/student_portal_repository.dart';
import '../student_routes.dart';
import '../widgets/student_page_scaffold.dart';
import 'about_detail_screens.dart';
import 'document_preview_screen.dart';

export '../attendance/qr_scanner_screen.dart';
export '../home/student_home_screen.dart';
export '../settings/student_settings_screens.dart';
export 'about_detail_screens.dart';
export 'student_academic_screens.dart';

class ActivitiesScreen extends StatelessWidget {
  const ActivitiesScreen({required this.onOpen, super.key});
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return StudentPageScaffold(
      title: 'Activities',
      body: _scroll([
        Text(
          'Your academic life, organised in one place.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.mutedOf(context), fontSize: 14),
        ),
        _LinkCard(
          icon: LucideIcons.calendarDays,
          iconBackground: isDark
              ? const Color(0xFF172B44)
              : const Color(0xFFEFF6FF),
          iconColor: isDark ? AppColors.darkCyan : AppColors.brandCyan,
          title: 'My Class Schedule',
          subtitle: 'View your daily and weekly timetable',
          onTap: () => onOpen(StudentRoutes.timetable),
        )
            .animate()
            .fadeIn(duration: 180.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.03, end: 0, duration: 180.ms),
        _LinkCard(
          icon: LucideIcons.chartBar,
          iconBackground: isDark
              ? const Color(0xFF23254A)
              : const Color(0xFFEEF2FF),
          iconColor: isDark
              ? const Color(0xFF818CF8)
              : const Color(0xFF4F46E5),
          title: 'Academic Progress',
          subtitle: 'Review GPA, CGPA and academic results',
          onTap: () => onOpen(StudentRoutes.academicProgress),
        )
            .animate(delay: 40.ms)
            .fadeIn(duration: 180.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.03, end: 0, duration: 180.ms),
        _LinkCard(
          icon: LucideIcons.calendarRange,
          iconBackground: isDark
              ? const Color(0xFF2B2224)
              : const Color(0xFFFFF7ED),
          iconColor: isDark
              ? const Color(0xFFFB923C)
              : const Color(0xFFEA580C),
          title: 'Academic Calendar',
          subtitle: 'Important academic dates and deadlines',
          onTap: () => onOpen(StudentRoutes.academicCalendar),
        )
            .animate(delay: 80.ms)
            .fadeIn(duration: 180.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.03, end: 0, duration: 180.ms),
        _LinkCard(
          icon: LucideIcons.clipboardCheck,
          iconBackground: isDark
              ? const Color(0xFF123328)
              : const Color(0xFFECFDF5),
          iconColor: isDark
              ? const Color(0xFF34D399)
              : const Color(0xFF059669),
          title: 'Attendance History',
          subtitle: 'Review your personal attendance records',
          onTap: () => onOpen(StudentRoutes.attendanceHistory),
        )
            .animate(delay: 120.ms)
            .fadeIn(duration: 180.ms, curve: Curves.easeOutCubic)
            .slideY(begin: 0.03, end: 0, duration: 180.ms),
      ]),
    );
  }
}

class StudentProfileScreen extends StatelessWidget {
  const StudentProfileScreen({
    required this.user,
    required this.onOpenSettings,
    this.repository,
    super.key,
  });
  final AuthUser user;
  final VoidCallback onOpenSettings;
  final StudentPortalRepository? repository;

  @override
  Widget build(BuildContext context) {
    final stream = repository?.watchStudentProfile(user.uid);
    return StudentPageScaffold(
      title: 'Profile',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.md),
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: onOpenSettings,
                tooltip: 'Settings',
                icon: Icon(
                  LucideIcons.settings,
                  color: AppColors.inkOf(context),
                  size: 19,
                ),
              ),
            ),
          ),
        ),
      ],
      body: stream == null
          ? _buildProfileContent(context, null)
          : StreamBuilder<StudentProfileDetails?>(
              stream: stream,
              builder: (context, snapshot) =>
                  _buildProfileContent(context, snapshot.data),
            ),
    );
  }

  Widget _buildProfileContent(
    BuildContext context,
    StudentProfileDetails? details,
  ) {
    final displayName =
        details?.displayName ??
        (user.displayName?.trim().isNotEmpty == true ? user.displayName! : null) ??
        'Name unavailable';
    final matric = details?.matricNumber ?? user.matricNumber ?? 'Unavailable';
    final email = details?.contactEmail ?? details?.email ?? user.email ?? 'Unavailable';
    final phone = details?.phone ?? 'Not provided';
    final icNumber = details?.icNumber ?? 'Not provided';
    final programme = details?.programme ?? 'Not available';
    final sponsor = details?.sponsor ?? 'Not provided';
    final guardianRows = <(String, String)>[
      if (details?.guardianName != null) ('Name', details!.guardianName!),
      if (details?.guardianPhone != null) ('Phone No', details!.guardianPhone!),
      if (details?.guardianName == null && details?.guardianPhone == null)
        ('Information', 'Not provided'),
    ];

    final avatarBytes = decodeBase64OrDataUrl(details?.avatarDataUrl);
    final isDark = AppColors.isDark(context);

    return _scroll([
      ShadCard(
        width: double.infinity,
        columnCrossAxisAlignment: CrossAxisAlignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        radius: BorderRadius.circular(20),
        backgroundColor: AppColors.surfaceOf(context),
        border: ShadBorder.all(
          color: isDark
              ? AppColors.darkBorder
              : AppColors.borderOf(context).withValues(alpha: 0.8),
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
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.paleSurfaceOf(context),
                  border: Border.all(
                    color: AppColors.borderOf(context),
                    width: 2.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: avatarBytes != null
                    ? Image.memory(
                        avatarBytes,
                        key: const ValueKey('student-profile-avatar-image'),
                        fit: BoxFit.cover,
                        width: 96,
                        height: 96,
                        errorBuilder: (_, _, _) => Icon(
                          LucideIcons.user,
                          size: 40,
                          color: AppColors.accentOf(context),
                        ),
                      )
                    : Icon(
                        LucideIcons.user,
                        size: 40,
                        color: AppColors.accentOf(context),
                      ),
              ),
              const SizedBox(height: 14),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.inkOf(context),
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                details?.programme ?? 'Student',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.mutedOf(context),
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
      _ProfileSection(
        icon: LucideIcons.user,
        title: 'Student Information',
        rows: [
          ('Matric No', matric),
          ('Phone No', phone),
          ('IC No', icNumber),
          ('Email', email),
        ],
      ),
      _ProfileSection(
        icon: LucideIcons.graduationCap,
        title: 'Academic Information',
        rows: [
          ('Programme', programme),
          ('Sponsor', sponsor),
        ],
      ),
      _ProfileSection(
        icon: LucideIcons.users,
        title: 'Parents & Guardians',
        rows: guardianRows,
      ),
    ]);
  }
}

class EventsScreen extends StatefulWidget {
  const EventsScreen({this.repository, super.key});

  final StudentPortalRepository? repository;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String _selectedTab = 'university';
  Stream<List<StudentBulletin>>? _bulletinsStream;

  bool get _isClubTab => _selectedTab == 'club';

  @override
  void initState() {
    super.initState();
    _bulletinsStream = widget.repository?.watchPublishedBulletins();
  }

  @override
  void didUpdateWidget(covariant EventsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _bulletinsStream = widget.repository?.watchPublishedBulletins();
    }
  }

  void _openDocumentPreview(StudentBulletin bulletin) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, _, _) => DocumentPreviewScreen(
          bulletin: bulletin,
          repository: widget.repository,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.05, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = _bulletinsStream;
    final isDark = AppColors.isDark(context);
    final tabTextStyle = const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
    );

    return StudentPageScaffold(
      title: 'Events',
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          0,
          AppSpacing.md,
          0,
          studentBottomScrollPadding(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShadTabs<String>(
              value: _selectedTab,
              onChanged: (value) => setState(() => _selectedTab = value),
              tabsGap: 6,
              padding: const EdgeInsets.all(4),
              decoration: ShadDecoration(
                color: isDark
                    ? AppColors.darkSurface
                    : const Color(0xFFE2E8F0).withValues(alpha: 0.6),
                border: ShadBorder.all(
                  color: AppColors.borderOf(context),
                  width: 1,
                  radius: BorderRadius.circular(16),
                ),
              ),
              tabs: [
                ShadTab<String>(
                  value: 'university',
                  height: 44,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  backgroundColor: Colors.transparent,
                  hoverBackgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.white.withValues(alpha: 0.5),
                  selectedBackgroundColor: AppColors.brandCyan,
                  selectedHoverBackgroundColor: AppColors.brandCyan,
                  foregroundColor: AppColors.inkOf(context),
                  selectedForegroundColor: AppColors.white,
                  textStyle: tabTextStyle,
                  decoration: ShadDecoration(
                    border: ShadBorder.all(
                      color: Colors.transparent,
                      width: 0,
                      radius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Flexible(
                    child: Text(
                      'University Bulletin',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ShadTab<String>(
                  value: 'club',
                  height: 44,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  backgroundColor: Colors.transparent,
                  hoverBackgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : Colors.white.withValues(alpha: 0.5),
                  selectedBackgroundColor: AppColors.brandCyan,
                  selectedHoverBackgroundColor: AppColors.brandCyan,
                  foregroundColor: AppColors.inkOf(context),
                  selectedForegroundColor: AppColors.white,
                  textStyle: tabTextStyle,
                  decoration: ShadDecoration(
                    border: ShadBorder.all(
                      color: Colors.transparent,
                      width: 0,
                      radius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Flexible(
                    child: Text(
                      'Club Bulletins',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (stream == null)
              _buildEmptyState()
            else
              StreamBuilder<List<StudentBulletin>>(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const StudentLoadingState();
                  }
                  if (snapshot.hasError) {
                    return const StudentErrorState(
                      message: 'Unable to load announcements right now.',
                    );
                  }
                  final all = snapshot.data ?? const <StudentBulletin>[];
                  final filtered = all
                      .where((b) => _isClubTab ? b.isClub : !b.isClub)
                      .toList();
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        alignment: Alignment.topCenter,
                        children: <Widget>[
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      );
                    },
                    child: filtered.isEmpty
                        ? KeyedSubtree(
                            key: ValueKey('empty-$_selectedTab'),
                            child: _buildEmptyState(),
                          )
                        : Column(
                            key: ValueKey(
                              'list-$_selectedTab-${filtered.length}',
                            ),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < filtered.length; i++) ...[
                                if (i > 0)
                                  const SizedBox(height: AppSpacing.md),
                                _BulletinCard(
                                  bulletin: filtered[i],
                                  onOpenAttachment: filtered[i].hasAttachment
                                      ? () => _openDocumentPreview(filtered[i])
                                      : null,
                                ),
                              ],
                            ],
                          ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return StudentEmptyState(
      title: _isClubTab ? 'No club bulletins' : 'No university bulletins',
      message: 'No announcements yet. Check back soon.',
      icon: LucideIcons.megaphone,
    );
  }
}

class _BulletinCard extends StatelessWidget {
  const _BulletinCard({
    required this.bulletin,
    this.onOpenAttachment,
  });

  final StudentBulletin bulletin;
  final VoidCallback? onOpenAttachment;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final isClub = bulletin.isClub;
    final accent = isClub
        ? (isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C))
        : AppColors.accentOf(context);
    final accentTint = isClub
        ? (isDark ? const Color(0xFF2E1E14) : const Color(0xFFFFF7ED))
        : (isDark ? const Color(0xFF142A3E) : const Color(0xFFEFF8FC));
    final accentBorder = isClub
        ? (isDark ? const Color(0xFF5A341C) : const Color(0xFFFED7AA))
        : (isDark ? const Color(0xFF214A6B) : const Color(0xFFBAE6FD));
    final infoBoxBg = isDark
        ? const Color(0xFF172231)
        : const Color(0xFFF8FAFC);

    final detailRows = <(IconData, String, String)>[
      if (bulletin.eventDate != null)
        (LucideIcons.calendar, 'Date', bulletin.eventDate!),
      if (bulletin.eventTime != null)
        (LucideIcons.clock, 'Time', bulletin.eventTime!),
      if (bulletin.eventVenue != null)
        (LucideIcons.mapPin, 'Venue', bulletin.eventVenue!),
      if (bulletin.eventDeadline != null)
        (LucideIcons.hourglass, 'Deadline', bulletin.eventDeadline!),
    ];

    return ShadCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      radius: BorderRadius.circular(20),
      backgroundColor: AppColors.surfaceOf(context),
      border: ShadBorder.all(
        color: isDark
            ? AppColors.darkBorder
            : AppColors.borderOf(context).withValues(alpha: 0.8),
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
          // Header: circular org icon + ShadBadge organizer label + publish date
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isClub ? LucideIcons.users : LucideIcons.graduationCap,
                  color: accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShadBadge.secondary(
                      backgroundColor: accentTint,
                      hoverBackgroundColor: accentTint,
                      foregroundColor: accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Text(
                        bulletin.authorLabel.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    if (bulletin.publishDate != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        bulletin.publishDate!,
                        style: TextStyle(
                          color: AppColors.mutedOf(context),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            bulletin.title,
            style: TextStyle(
              color: AppColors.inkOf(context),
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),

          // Full readable body
          if (bulletin.body.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              bulletin.body,
              style: TextStyle(
                color: AppColors.mutedOf(context),
                fontSize: 13.5,
                height: 1.55,
              ),
            ),
          ],

          // Optional structured event detail box with Lucide icons
          if (detailRows.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: infoBoxBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < detailRows.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            detailRows[i].$1,
                            size: 14,
                            color: AppColors.mutedOf(context),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 68,
                          child: Text(
                            detailRows[i].$2,
                            style: TextStyle(
                              color: AppColors.mutedOf(context),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            detailRows[i].$3,
                            style: TextStyle(
                              color: AppColors.inkOf(context),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Optional Attachment tile -> Document Preview
          if (bulletin.hasAttachment) ...[
            const SizedBox(height: 14),
            Text(
              'ATTACHMENT',
              style: TextStyle(
                color: AppColors.mutedOf(context),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('bulletin-attachment-${bulletin.id}'),
                borderRadius: BorderRadius.circular(14),
                onTap: onOpenAttachment,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: accentTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accentBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          bulletin.isPdfAttachment
                              ? LucideIcons.fileText
                              : LucideIcons.image,
                          color: accent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bulletin.attachmentName!.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: accent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              bulletin.isPdfAttachment
                                  ? 'PDF Document · Tap to preview'
                                  : 'Image Attachment · Tap to preview',
                              style: TextStyle(
                                color: AppColors.mutedOf(context),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        LucideIcons.chevronRight,
                        color: accent,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SecurityPasswordScreen extends StatelessWidget {
  const SecurityPasswordScreen({
    required this.onContactAdministrator,
    super.key,
  });
  final VoidCallback onContactAdministrator;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = AppColors.accentOf(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);

    return StudentPageScaffold(
      title: 'Security & Password',
      body: _scroll([
        StudentCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF172B44)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.verified_user_outlined,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Keep your account secure',
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Having trouble signing in? Contact the university administrator to reset your password.',
                      style: TextStyle(color: muted, fontSize: 13, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        StudentCard(
          borderColor: accent.withValues(alpha: isDark ? 0.35 : 0.25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.paleSurfaceOf(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.lock_reset_outlined,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Password Reset Assistance',
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'For account security, password resets are handled by the university administrator. Reach out to support if you need a reset.',
                style: TextStyle(color: muted, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandCyan,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onContactAdministrator,
                icon: const Icon(Icons.phone_outlined, size: 18),
                label: const Text('Contact Administrator'),
              ),
            ],
          ),
        ),
        StudentCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF3A2416)
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.privacy_tip_outlined,
                  color: isDark
                      ? const Color(0xFFFB923C)
                      : const Color(0xFFEA580C),
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Protect your account',
                      style: TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Never share your password with anyone. Follow the university's official account recovery instructions.",
                      style: TextStyle(color: muted, fontSize: 13, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ])
          .animate()
          .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
          .slideY(
            begin: 0.03,
            end: 0,
            duration: 200.ms,
            curve: Curves.easeOutCubic,
          ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({
    this.onOpenPrivacyPolicy,
    this.onOpenTermsOfUse,
    this.onOpenCredits,
    super.key,
  });

  final VoidCallback? onOpenPrivacyPolicy;
  final VoidCallback? onOpenTermsOfUse;
  final VoidCallback? onOpenCredits;

  void _openPage(BuildContext context, VoidCallback? callback, Widget page) {
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (routeContext, _, _) => StudentNavigationScope(
          onBack: () => Navigator.of(routeContext).pop(),
          child: page,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final ink = AppColors.inkOf(context);
    final muted = AppColors.mutedOf(context);
    final divider = AppColors.dividerOf(context);
    final border = AppColors.borderOf(context);

    return StudentPageScaffold(
      title: 'About SmartUMC',
      body: _scroll([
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
                const SmartUmcAppIcon(size: 84, borderRadius: 20),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'SmartUMC',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 1.0.0',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentOf(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your student companion for class schedules, campus events, and QR attendance.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 13, height: 1.45),
                ),
              ],
            ),
          ),
        ),
        Text(
          'INFORMATION & CREDITS',
          style: TextStyle(
            color: muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        ShadCard(
          padding: EdgeInsets.zero,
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              children: [
                _AboutLinkRow(
                  key: const ValueKey('about-privacy-policy'),
                  icon: LucideIcons.shieldCheck,
                  title: 'Privacy & Policy',
                  onTap: () => _openPage(
                    context,
                    onOpenPrivacyPolicy,
                    const PrivacyPolicyScreen(),
                  ),
                ),
                Divider(height: 1, indent: 68, color: divider),
                _AboutLinkRow(
                  key: const ValueKey('about-terms-of-use'),
                  icon: LucideIcons.fileText,
                  title: 'Terms of Use',
                  onTap: () => _openPage(
                    context,
                    onOpenTermsOfUse,
                    const TermsOfUseScreen(),
                  ),
                ),
                Divider(height: 1, indent: 68, color: divider),
                _AboutLinkRow(
                  key: const ValueKey('about-credits'),
                  icon: LucideIcons.users,
                  title: 'Development Team & Credits',
                  onTap: () => _openPage(
                    context,
                    onOpenCredits,
                    const CreditsScreen(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ])
          .animate()
          .fadeIn(duration: 200.ms, curve: Curves.easeOutCubic)
          .slideY(
            begin: 0.03,
            end: 0,
            duration: 200.ms,
            curve: Curves.easeOutCubic,
          ),
    );
  }
}

class UnknownStudentScreen extends StatelessWidget {
  const UnknownStudentScreen({super.key});
  @override
  Widget build(BuildContext context) => const StudentPageScaffold(
    title: 'Unavailable',
    body: Center(child: Text('This screen is unavailable.')),
  );
}

Widget _scroll(List<Widget> children) => Builder(
  builder: (context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      0,
      AppSpacing.md,
      0,
      studentBottomScrollPadding(context),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          children[i],
        ],
      ],
    ),
  ),
);

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ShadCard(
      padding: EdgeInsets.zero,
      radius: BorderRadius.circular(20),
      backgroundColor: AppColors.surfaceOf(context),
      border: ShadBorder.all(
        color: isDark
            ? AppColors.darkBorder
            : AppColors.borderOf(context).withValues(alpha: 0.8),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: AppColors.inkOf(context),
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: AppColors.mutedOf(context),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.mutedOf(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutLinkRow extends StatelessWidget {
  const _AboutLinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF172B44)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppColors.accentOf(context),
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.inkOf(context),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.mutedOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({
    required this.icon,
    required this.title,
    required this.rows,
  });
  final IconData icon;
  final String title;
  final List<(String, String)> rows;
  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final divider = AppColors.dividerOf(context);
    return ShadCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      radius: BorderRadius.circular(20),
      backgroundColor: AppColors.surfaceOf(context),
      border: ShadBorder.all(
        color: isDark
            ? AppColors.darkBorder
            : AppColors.borderOf(context).withValues(alpha: 0.8),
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
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.paleSurfaceOf(context),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: AppColors.accentOf(context), size: 15),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.inkOf(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rows[i].$1,
                    style: TextStyle(
                      color: AppColors.mutedOf(context),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rows[i].$2,
                    style: TextStyle(
                      color: AppColors.inkOf(context),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

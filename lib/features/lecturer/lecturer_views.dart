import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/academics/academic_models.dart';
import '../../core/authentication/auth_user.dart';
import '../../core/design_system/app_colors.dart';
import 'lecturer_attendance_models.dart';
import 'lecturer_widgets.dart';

String _offeringCode(CourseOffering offering) {
  if (offering.schedule.isNotEmpty &&
      offering.schedule.first.courseCode != null &&
      offering.schedule.first.courseCode!.trim().isNotEmpty) {
    return offering.schedule.first.courseCode!;
  }
  return offering.courseId;
}

String _offeringName(CourseOffering offering) {
  if (offering.schedule.isNotEmpty &&
      offering.schedule.first.courseName.trim().isNotEmpty) {
    return offering.schedule.first.courseName;
  }
  return offering.courseId;
}

String _weekdayName(int weekday) {
  return switch (weekday) {
    DateTime.monday => 'Monday',
    DateTime.tuesday => 'Tuesday',
    DateTime.wednesday => 'Wednesday',
    DateTime.thursday => 'Thursday',
    DateTime.friday => 'Friday',
    DateTime.saturday => 'Saturday',
    DateTime.sunday => 'Sunday',
    _ => 'Monday',
  };
}

String _formatCoords(Map<String, dynamic>? loc) {
  if (loc == null) return '-';
  final lat = loc['latitude'];
  final lng = loc['longitude'];
  if (lat is num && lng is num) {
    final ns = lat >= 0 ? 'N' : 'S';
    final ew = lng >= 0 ? 'E' : 'W';
    return '${lat.abs().toStringAsFixed(4)}°$ns, ${lng.abs().toStringAsFixed(4)}°$ew';
  }
  final status = loc['status'];
  if (status is String && status.trim().isNotEmpty) return status;
  return '-';
}

String _formatScanTime(String? isoOrTime) {
  if (isoOrTime == null || isoOrTime.trim().isEmpty) return '-';
  final parsed = DateTime.tryParse(isoOrTime);
  if (parsed == null) return isoOrTime;
  final local = parsed.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final min = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$min $period';
}

/// Page 1: Lecturer Dashboard Overview matching the Figma layout.
class LecturerOverviewView extends StatelessWidget {
  const LecturerOverviewView({
    required this.user,
    required this.offerings,
    required this.sessions,
    required this.rosterCache,
    required this.onOpenProfile,
    required this.onViewAllCourses,
    required this.onOpenAttendance,
    required this.onStartQrSession,
    required this.onOpenSessionReport,
    super.key,
  });

  final AuthUser user;
  final List<CourseOffering> offerings;
  final List<LecturerSessionSummary> sessions;
  final Map<String, LecturerSessionAttendanceDetail> rosterCache;
  final VoidCallback onOpenProfile;
  final VoidCallback onViewAllCourses;
  final ValueChanged<CourseOffering> onOpenAttendance;
  final ValueChanged<CourseOffering> onStartQrSession;
  final ValueChanged<LecturerSessionSummary> onOpenSessionReport;

  @override
  Widget build(BuildContext context) {
    final name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!
        : 'Lecturer';
    final todayName = _weekdayName(DateTime.now().weekday);
    final todaySlots = <(CourseOffering, TimetableEntry)>[];
    for (final offering in offerings) {
      for (final slot in offering.schedule) {
        if (slot.scheduleDay.toLowerCase() == todayName.toLowerCase()) {
          todaySlots.add((offering, slot));
        }
      }
    }
    todaySlots.sort((a, b) => a.$2.startTime.compareTo(b.$2.startTime));

    final semesterLabel = offerings.isNotEmpty
        ? offerings.first.semesterId
        : 'No active semester';

    // Real aggregate attendance metrics derived strictly from loaded rosters.
    var totalPresentAcrossRosters = 0;
    var totalStudentsAcrossRosters = 0;
    var maxEnrolledFromRoster = 0;
    for (final detail in rosterCache.values) {
      final total = detail.students.length;
      if (total > 0) {
        totalPresentAcrossRosters +=
            detail.verifiedCount + detail.unverifiedCount;
        totalStudentsAcrossRosters += total;
        if (total > maxEnrolledFromRoster) {
          maxEnrolledFromRoster = total;
        }
      }
    }
    final avgRateText = totalStudentsAcrossRosters > 0
        ? '${((totalPresentAcrossRosters / totalStudentsAcrossRosters) * 100).round()}%'
        : '-';

    final offeringById = {for (final o in offerings) o.id: o};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Welcome banner card
        lecturerCard(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 680;
              final info = Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      lecturerInitials(name),
                      style: const TextStyle(
                        color: kLecturerPrimaryBlue,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Welcome back,',
                          style: TextStyle(
                            color: AppColors.slate,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            const Text(
                              'Lecturer',
                              style: TextStyle(
                                color: AppColors.slate,
                                fontSize: 13,
                              ),
                            ),
                            if (user.email != null &&
                                user.email!.trim().isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.mail_outline,
                                    size: 14,
                                    color: AppColors.slate,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    user.email!,
                                    style: const TextStyle(
                                      color: AppColors.slate,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _InfoChip(
                              icon: Icons.calendar_today_outlined,
                              label: 'Semester: $semesterLabel',
                              bg: const Color(0xFFEFF6FF),
                              fg: kLecturerPrimaryBlue,
                            ),
                            _InfoChip(
                              icon: Icons.menu_book_outlined,
                              label: '${offerings.length} Assigned Courses',
                              bg: const Color(0xFFF1F5F9),
                              fg: const Color(0xFF334155),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final profileBtn = OutlinedButton.icon(
                style: lecturerOutlinedButtonStyle(),
                onPressed: onOpenProfile,
                icon: const Icon(Icons.person_outline, size: 17),
                label: const Text('View Full Profile'),
              );

              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [info, const SizedBox(height: 16), profileBtn],
                );
              }
              return Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 16),
                  profileBtn,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 20),

        // 3 KPI summary cards
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _OverviewKpiCard(
                icon: Icons.calendar_today_outlined,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: kLecturerPrimaryBlue,
                label: "Today's Classes",
                value: '${todaySlots.length}',
                unit: todaySlots.length == 1 ? 'Session' : 'Sessions',
                footer: todaySlots.isNotEmpty
                    ? 'Next: ${todaySlots.first.$2.startTime} · ${todaySlots.first.$2.venue}'
                    : 'No classes scheduled for $todayName',
                footerColor: todaySlots.isNotEmpty
                    ? kLecturerPrimaryBlue
                    : AppColors.slate,
              ),
              _OverviewKpiCard(
                icon: Icons.trending_up_rounded,
                iconBg: kLecturerGreenBg,
                iconColor: kLecturerGreen,
                label: 'Average Attendance Rate',
                value: avgRateText,
                unit: totalStudentsAcrossRosters > 0 ? 'loaded sessions' : '',
                footer: totalStudentsAcrossRosters > 0
                    ? '$totalPresentAcrossRosters of $totalStudentsAcrossRosters scans recorded'
                    : 'Open a session to compute attendance rate',
                footerColor: totalStudentsAcrossRosters > 0
                    ? const Color(0xFF15803D)
                    : AppColors.slate,
              ),
              _OverviewKpiCard(
                icon: Icons.people_outline,
                iconBg: const Color(0xFFFFF7ED),
                iconColor: const Color(0xFFEA580C),
                label: 'Enrolled Students (Latest)',
                value: maxEnrolledFromRoster > 0
                    ? '$maxEnrolledFromRoster'
                    : '-',
                unit: maxEnrolledFromRoster > 0 ? 'Students' : '',
                footer:
                    'Across ${offerings.length} assigned course ${offerings.length == 1 ? 'offering' : 'offerings'}',
                footerColor: AppColors.slate,
              ),
            ];

            if (constraints.maxWidth < 860) {
              return Column(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    cards[i],
                    if (i < cards.length - 1) const SizedBox(height: 14),
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  Expanded(child: cards[i]),
                  if (i < cards.length - 1) const SizedBox(width: 16),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        // My Courses & Classes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My Courses & Classes',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$semesterLabel · ${offerings.length} assigned ${offerings.length == 1 ? 'course' : 'courses'}',
                    style: const TextStyle(color: AppColors.slate, fontSize: 12),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onViewAllCourses,
              icon: const Text(
                'View all courses',
                style: TextStyle(
                  color: kLecturerPrimaryBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              label: const Icon(
                Icons.arrow_forward,
                size: 16,
                color: kLecturerPrimaryBlue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (offerings.isEmpty)
          lecturerCard(
            child: const Text(
              'No course offerings are assigned to your account yet. Contact Administration to schedule your classes.',
              style: TextStyle(color: AppColors.slate),
            ),
          )
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: offerings.map((offering) {
              final matchingSessions = sessions
                  .where((s) => s.courseOfferingId == offering.id)
                  .toList();
              final latestWithRoster = matchingSessions
                  .map((s) => rosterCache[s.sessionId])
                  .whereType<LecturerSessionAttendanceDetail>()
                  .firstOrNull;
              final enrolledCount = latestWithRoster?.students.length;
              final attendancePct =
                  latestWithRoster != null && latestWithRoster.students.isNotEmpty
                  ? (((latestWithRoster.verifiedCount +
                                latestWithRoster.unverifiedCount) /
                            latestWithRoster.students.length) *
                        100)
                      .round()
                  : null;

              return SizedBox(
                width: 370,
                child: _CourseOfferingCard(
                  offering: offering,
                  enrolledCount: enrolledCount,
                  attendancePct: attendancePct,
                  sessionCount: matchingSessions.length,
                  onOpenAttendance: () => onOpenAttendance(offering),
                  onStartQrSession: () => onStartQrSession(offering),
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 24),

        // Recent Attendance Sessions table
        lecturerCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent Attendance Sessions',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: lecturerOutlinedButtonStyle(),
                      onPressed: offerings.isEmpty
                          ? null
                          : () => onOpenAttendance(offerings.first),
                      icon: const Icon(Icons.description_outlined, size: 16),
                      label: const Text('View All Reports'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: kLecturerBorder),
              if (sessions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No attendance sessions created yet. Click "Start QR Session" on any course above to create one.',
                    style: TextStyle(color: AppColors.slate),
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingTextStyle: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    columns: const [
                      DataColumn(label: Text('Course Code')),
                      DataColumn(label: Text('Group')),
                      DataColumn(label: Text('Date & Time')),
                      DataColumn(label: Text('Present / Total')),
                      DataColumn(label: Text('Verified Location Rate')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: sessions.take(6).map((s) {
                      final off = offeringById[s.courseOfferingId];
                      final code = off != null
                          ? _offeringCode(off)
                          : s.courseOfferingId;
                      final nameLabel = off != null ? _offeringName(off) : '';
                      final detail = rosterCache[s.sessionId];
                      final total = detail?.students.length ?? 0;
                      final present = detail != null
                          ? detail.verifiedCount + detail.unverifiedCount
                          : 0;
                      final verifiedPct = detail != null && total > 0
                          ? ((detail.verifiedCount / total) * 100).round()
                          : null;

                      return DataRow(
                        cells: [
                          DataCell(
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  code,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                if (nameLabel.isNotEmpty)
                                  Text(
                                    nameLabel,
                                    style: const TextStyle(
                                      color: AppColors.slate,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          DataCell(Text(s.groupId)),
                          DataCell(Text('${s.classDate} · ${s.startTime}')),
                          DataCell(
                            Text(
                              detail != null && total > 0
                                  ? '$present / $total (${((present / total) * 100).round()}%)'
                                  : 'Open to load',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          DataCell(
                            verifiedPct != null
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 80,
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: verifiedPct / 100.0,
                                            minHeight: 6,
                                            backgroundColor: const Color(
                                              0xFFE2E8F0,
                                            ),
                                            color: kLecturerPrimaryBlue,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$verifiedPct% verified',
                                        style: const TextStyle(
                                          color: Color(0xFF15803D),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  )
                                : const Text(
                                    '-',
                                    style: TextStyle(color: AppColors.slate),
                                  ),
                          ),
                          DataCell(lecturerStatusPill(s.status)),
                          DataCell(
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: kLecturerPrimaryBlue,
                                side: const BorderSide(
                                  color: Color(0xFFBFDBFE),
                                ),
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => onOpenSessionReport(s),
                              icon: const Icon(
                                Icons.description_outlined,
                                size: 14,
                              ),
                              label: const Text(
                                'View Report',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Page 2: Lecturer Attendance Dashboard matching the Figma layout.
class LecturerAttendanceView extends StatefulWidget {
  const LecturerAttendanceView({
    required this.offerings,
    required this.selectedOffering,
    required this.sessions,
    required this.selectedSession,
    required this.attendanceDetail,
    required this.busy,
    required this.onSelectOffering,
    required this.onSelectSession,
    required this.onCreateSession,
    required this.onOpenSession,
    required this.onCloseSession,
    required this.onOpenQrDetails,
    this.onSetAttendance,
    this.updatingStudentUids = const {},
    super.key,
  });

  final List<CourseOffering> offerings;
  final CourseOffering? selectedOffering;
  final List<LecturerSessionSummary> sessions;
  final LecturerSessionSummary? selectedSession;
  final LecturerSessionAttendanceDetail? attendanceDetail;
  final bool busy;
  final ValueChanged<CourseOffering> onSelectOffering;
  final ValueChanged<LecturerSessionSummary> onSelectSession;
  final VoidCallback onCreateSession;
  final VoidCallback onOpenSession;
  final VoidCallback onCloseSession;
  final VoidCallback onOpenQrDetails;
  final Future<void> Function(String studentUid, bool attended)?
  onSetAttendance;
  final Set<String> updatingStudentUids;

  @override
  State<LecturerAttendanceView> createState() => _LecturerAttendanceViewState();
}

class _LecturerAttendanceViewState extends State<LecturerAttendanceView> {
  final _searchCtrl = TextEditingController();
  String _statusFilter = 'all';
  int _rowsPerPage = 10;
  int _pageIndex = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _exportCsv(List<LecturerRosterStudent> rows) {
    final buffer = StringBuffer(
      'No,Student ID,Name,Scan Time,Indicator,Coordinates\n',
    );
    for (var i = 0; i < rows.length; i++) {
      final s = rows[i];
      final label = switch (s.displayIndicator) {
        'green' => 'Location verified',
        'yellow' => 'Location not shared',
        'red' => 'No scan recorded',
        _ => s.attendanceSubmissionStatus,
      };
      buffer.writeln(
        '${i + 1},"${s.matricNumber.toUpperCase()}","${s.displayName}","${_formatScanTime(s.scanAt)}","$label","${_formatCoords(s.locationEvidence)}"',
      );
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied ${rows.length} attendance rows as CSV.'),
      ),
    );
  }

  void _showStudentLocationDialog(LecturerRosterStudent student) {
    final loc = student.locationEvidence;
    final indicatorLabel = switch (student.displayIndicator) {
      'green' => 'Green · Location verified',
      'yellow' => 'Yellow · Scanned (location not shared)',
      'red' => 'Red · No scan recorded',
      _ => student.attendanceSubmissionStatus,
    };

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(student.displayName),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Matric No: ${student.matricNumber.toUpperCase()}',
                style: const TextStyle(color: AppColors.slate, fontSize: 13),
              ),
              const SizedBox(height: 12),
              _DialogDetailRow('Display Indicator', indicatorLabel),
              _DialogDetailRow(
                'Submission Status',
                student.attendanceSubmissionStatus,
              ),
              _DialogDetailRow('Scan Time', _formatScanTime(student.scanAt)),
              const Divider(height: 24, color: kLecturerBorder),
              const Text(
                'Location Verification Evidence',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              _DialogDetailRow('Coordinates', _formatCoords(loc)),
              _DialogDetailRow(
                'Evidence Status',
                (loc?['status'] as String?) ?? 'Not available',
              ),
              if (loc?['accuracyMeters'] != null)
                _DialogDetailRow(
                  'GPS Accuracy',
                  '${loc!['accuracyMeters']} m',
                ),
              if (loc?['distanceMeters'] != null)
                _DialogDetailRow(
                  'Distance from Venue',
                  '${loc!['distanceMeters']} m',
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            style: lecturerPrimaryButtonStyle(),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offering = widget.selectedOffering;
    final session = widget.selectedSession;
    final detail = widget.attendanceDetail;

    if (widget.offerings.isEmpty) {
      return lecturerCard(
        child: const Text(
          'No course offerings are assigned to your account yet. Contact Administration to schedule your classes.',
          style: TextStyle(color: AppColors.slate),
        ),
      );
    }

    final total = detail?.students.length ?? 0;
    final verified = detail?.verifiedCount ?? 0;
    final unverified = detail?.unverifiedCount ?? 0;
    final noScan = detail?.noScanCount ?? 0;
    final verifiedPct = total > 0 ? ((verified / total) * 100).round() : 0;
    final unverifiedPct = total > 0 ? ((unverified / total) * 100).round() : 0;
    final noScanPct = total > 0 ? ((noScan / total) * 100).round() : 0;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = (detail?.students ?? const <LecturerRosterStudent>[])
        .where((s) {
          if (_statusFilter == 'green' && s.displayIndicator != 'green') {
            return false;
          }
          if (_statusFilter == 'yellow' && s.displayIndicator != 'yellow') {
            return false;
          }
          if (_statusFilter == 'red' &&
              s.displayIndicator != 'red' &&
              s.attendanceSubmissionStatus == 'submitted') {
            return false;
          }
          if (query.isEmpty) return true;
          return s.displayName.toLowerCase().contains(query) ||
              s.matricNumber.toLowerCase().contains(query);
        })
        .toList();

    final pageCount = (filtered.length / _rowsPerPage).ceil().clamp(1, 999);
    final safePage = _pageIndex.clamp(0, pageCount - 1);
    final startIdx = safePage * _rowsPerPage;
    final endIdx = (startIdx + _rowsPerPage).clamp(0, filtered.length);
    final pageRows = filtered.isEmpty
        ? const <LecturerRosterStudent>[]
        : filtered.sublist(startIdx, endIdx);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Offering & Session selector toolbar
        lecturerCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 310,
                child: DropdownButtonFormField<String>(
                  initialValue: offering?.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Assigned Course Offering',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                  items: widget.offerings
                      .map(
                        (o) => DropdownMenuItem(
                          value: o.id,
                          child: Text(
                            '${_offeringCode(o)} · ${_offeringName(o)} (${o.groupId})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final next = widget.offerings.firstWhere((o) => o.id == id);
                    setState(() => _pageIndex = 0);
                    widget.onSelectOffering(next);
                  },
                ),
              ),
              if (widget.sessions.isNotEmpty)
                SizedBox(
                  width: 280,
                  child: DropdownButtonFormField<String>(
                    initialValue: session?.sessionId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Attendance Session',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      isDense: true,
                    ),
                    items: widget.sessions
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.sessionId,
                            child: Text(
                              '${s.classDate} · ${s.startTime}-${s.endTime} (${s.status.toUpperCase()})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (sid) {
                      if (sid == null) return;
                      final next = widget.sessions.firstWhere(
                        (s) => s.sessionId == sid,
                      );
                      setState(() => _pageIndex = 0);
                      widget.onSelectSession(next);
                    },
                  ),
                ),
              FilledButton.icon(
                key: const ValueKey('lecturer-create-session-cta'),
                style: lecturerPrimaryButtonStyle(),
                onPressed: widget.busy ? null : widget.onCreateSession,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Create Session'),
              ),
              if (session?.status == 'created')
                FilledButton.icon(
                  style: lecturerPrimaryButtonStyle(),
                  onPressed: widget.busy ? null : widget.onOpenSession,
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Open Session'),
                ),
              if (session?.status == 'open')
                TextButton.icon(
                  key: const ValueKey('attendance-close-session-btn'),
                  style: TextButton.styleFrom(
                    backgroundColor: kLecturerRedBg,
                    foregroundColor: kLecturerRed,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: kLecturerRedBorder),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: widget.busy ? null : widget.onCloseSession,
                  icon: const Icon(Icons.stop_circle_outlined, size: 17),
                  label: const Text('Close Session'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        if (session == null)
          lecturerCard(
            child: const Text(
              'No attendance sessions created for this offering yet. Click "Create Session" above to start one.',
              style: TextStyle(color: AppColors.slate),
            ),
          )
        else ...[
          // Top split: QR Code Card + Session Info & 3 Indicator Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 920;

              final qrCard = lecturerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Row(
                            children: [
                              Icon(
                                Icons.qr_code_2_outlined,
                                size: 18,
                                color: AppColors.slate,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Attendance QR Code',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        lecturerStatusPill(session.status),
                      ],
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: widget.onOpenQrDetails,
                      child: LecturerQrPreviewFrame(
                        size: 215,
                        isActive: session.status == 'open',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      session.qrMode == 'dynamic'
                          ? 'Dynamic QR refreshes every 60s (Stage 4C)'
                          : 'Static QR valid while session is open',
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: session.status == 'open' ? 1.0 : 0.0,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE2E8F0),
                        color: kLecturerPrimaryBlue,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: widget.onOpenQrDetails,
                      icon: const Icon(
                        Icons.open_in_full,
                        size: 15,
                        color: kLecturerPrimaryBlue,
                      ),
                      label: const Text(
                        'Open Full QR View',
                        style: TextStyle(
                          color: kLecturerPrimaryBlue,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final infoAndKpis = Column(
                children: [
                  lecturerCard(
                    child: LayoutBuilder(
                      builder: (context, infoConstraints) {
                        final stackInfo = infoConstraints.maxWidth < 520;
                        final leftMeta = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Session Information',
                              style: TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  offering != null
                                      ? _offeringName(offering)
                                      : session.courseOfferingId,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    offering != null
                                        ? _offeringCode(offering)
                                        : '',
                                    style: const TextStyle(
                                      color: kLecturerPrimaryBlue,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _MetaIconLine(
                              Icons.groups_outlined,
                              'Group',
                              session.groupId,
                            ),
                            _MetaIconLine(
                              Icons.calendar_today_outlined,
                              'Date',
                              '${session.classDate} (${session.scheduleDay})',
                            ),
                            _MetaIconLine(
                              Icons.schedule_outlined,
                              'Time',
                              '${session.startTime} - ${session.endTime}',
                            ),
                            _MetaIconLine(
                              Icons.location_on_outlined,
                              'Location',
                              session.venue.isNotEmpty ? session.venue : '-',
                            ),
                          ],
                        );

                        final isOpen = session.status == 'open';
                        final statusBox = Container(
                          width: stackInfo ? double.infinity : 220,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isOpen
                                ? const Color(0xFFF0F9FF)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isOpen
                                  ? const Color(0xFFBAE6FD)
                                  : kLecturerBorder,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: isOpen
                                          ? kLecturerGreen
                                          : AppColors.slate,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isOpen
                                          ? 'Live Attendance'
                                          : 'Session ${session.status.toUpperCase()}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.ink,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isOpen
                                    ? 'Session is running. Students can scan once Stage 4C live QR is enabled.'
                                    : session.status == 'created'
                                    ? 'Open the session when class begins to accept student scans.'
                                    : 'This attendance session is closed.',
                                style: const TextStyle(
                                  color: AppColors.slate,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        );

                        if (stackInfo) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              leftMeta,
                              const SizedBox(height: 14),
                              statusBox,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: leftMeta),
                            const SizedBox(width: 16),
                            statusBox,
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, kpiConstraints) {
                      final kpis = [
                        _IndicatorKpiCard(
                          label: 'Location Verified',
                          count: verified,
                          percentage: verifiedPct,
                          icon: Icons.check_circle_outline,
                          fgColor: kLecturerGreen,
                          bgColor: kLecturerGreenBg,
                          borderColor: kLecturerGreenBorder,
                        ),
                        _IndicatorKpiCard(
                          label: 'Scanned (Location Not Shared)',
                          count: unverified,
                          percentage: unverifiedPct,
                          icon: Icons.warning_amber_rounded,
                          fgColor: kLecturerYellow,
                          bgColor: kLecturerYellowBg,
                          borderColor: kLecturerYellowBorder,
                        ),
                        _IndicatorKpiCard(
                          label: 'No Scan Recorded',
                          count: noScan,
                          percentage: noScanPct,
                          icon: Icons.cancel_outlined,
                          fgColor: kLecturerRed,
                          bgColor: kLecturerRedBg,
                          borderColor: kLecturerRedBorder,
                        ),
                      ];

                      if (kpiConstraints.maxWidth < 560) {
                        return Column(
                          children: [
                            for (var i = 0; i < kpis.length; i++) ...[
                              kpis[i],
                              if (i < kpis.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                        );
                      }
                      return Row(
                        children: [
                          for (var i = 0; i < kpis.length; i++) ...[
                            Expanded(child: kpis[i]),
                            if (i < kpis.length - 1) const SizedBox(width: 12),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              );

              if (!isWide) {
                return Column(
                  children: [
                    qrCard,
                    const SizedBox(height: 16),
                    infoAndKpis,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 310, child: qrCard),
                  const SizedBox(width: 18),
                  Expanded(child: infoAndKpis),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Student Attendance List card
          lecturerCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Student Attendance List ($total students)',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 240,
                            child: TextField(
                              controller: _searchCtrl,
                              decoration: InputDecoration(
                                hintText: 'Search by name or student ID...',
                                prefixIcon: const Icon(Icons.search, size: 18),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                isDense: true,
                              ),
                              onChanged: (_) => setState(() => _pageIndex = 0),
                            ),
                          ),
                          SizedBox(
                            width: 165,
                            child: DropdownButtonFormField<String>(
                              initialValue: _statusFilter,
                              isExpanded: true,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text('All Status'),
                                ),
                                DropdownMenuItem(
                                  value: 'green',
                                  child: Text('Location Verified'),
                                ),
                                DropdownMenuItem(
                                  value: 'yellow',
                                  child: Text('Location Not Shared'),
                                ),
                                DropdownMenuItem(
                                  value: 'red',
                                  child: Text('No Scan Recorded'),
                                ),
                              ],
                              onChanged: (v) => setState(() {
                                _statusFilter = v ?? 'all';
                                _pageIndex = 0;
                              }),
                            ),
                          ),
                          OutlinedButton.icon(
                            style: lecturerOutlinedButtonStyle(),
                            onPressed: filtered.isEmpty
                                ? null
                                : () => _exportCsv(filtered),
                            icon: const Icon(Icons.download_outlined, size: 16),
                            label: const Text('Export'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: kLecturerBorder),
                if (widget.busy && detail == null)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(36),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No students enrolled or matching your filter for this session.',
                      style: TextStyle(color: AppColors.slate),
                    ),
                  )
                else ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingTextStyle: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      columns: const [
                        DataColumn(label: Text('No.')),
                        DataColumn(label: Text('Student ID')),
                        DataColumn(label: Text('Name')),
                        DataColumn(label: Text('Scan Time')),
                        DataColumn(label: Text('Location Status')),
                        DataColumn(label: Text('Status')),
                        DataColumn(label: Text('Location / Coordinates')),
                        DataColumn(label: Text('Actions')),
                      ],
                      rows: [
                        for (var i = 0; i < pageRows.length; i++)
                          _rosterRow(startIdx + i + 1, pageRows[i]),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: kLecturerBorder),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Rows per page:',
                              style: TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<int>(
                              value: _rowsPerPage,
                              underline: const SizedBox.shrink(),
                              items: const [10, 25, 50]
                                  .map(
                                    (n) => DropdownMenuItem(
                                      value: n,
                                      child: Text('$n'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) => setState(() {
                                _rowsPerPage = v ?? 10;
                                _pageIndex = 0;
                              }),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Showing ${startIdx + 1}-$endIdx of ${filtered.length} students',
                              style: const TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: safePage > 0
                                  ? () => setState(() => _pageIndex--)
                                  : null,
                              icon: const Icon(Icons.chevron_left, size: 18),
                            ),
                            for (var p = 0; p < pageCount; p++)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: SizedBox(
                                  width: 30,
                                  height: 30,
                                  child: TextButton(
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      backgroundColor: p == safePage
                                          ? kLecturerPrimaryBlue
                                          : Colors.transparent,
                                      foregroundColor: p == safePage
                                          ? AppColors.white
                                          : AppColors.ink,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    onPressed: () =>
                                        setState(() => _pageIndex = p),
                                    child: Text(
                                      '${p + 1}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            IconButton(
                              onPressed: safePage < pageCount - 1
                                  ? () => setState(() => _pageIndex++)
                                  : null,
                              icon: const Icon(Icons.chevron_right, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  DataRow _rosterRow(int index, LecturerRosterStudent student) {
    final (locColor, locIcon, locLabel, statusBg, statusFg, statusLabel) =
        switch (student.displayIndicator) {
          'green' => (
            kLecturerGreen,
            Icons.location_on_outlined,
            'Location Verified',
            kLecturerGreenBg,
            const Color(0xFF15803D),
            'Present',
          ),
          'yellow' => (
            kLecturerYellow,
            Icons.warning_amber_rounded,
            'Location not shared',
            kLecturerYellowBg,
            const Color(0xFFB45309),
            'Present (Unverified)',
          ),
          'red' => (
            kLecturerRed,
            Icons.cancel_outlined,
            'No scan recorded',
            kLecturerRedBg,
            const Color(0xFFB91C1C),
            'Absent / No Scan',
          ),
          _ => (
            AppColors.slate,
            Icons.help_outline,
            'No scan recorded',
            const Color(0xFFF1F5F9),
            const Color(0xFF475569),
            student.attendanceSubmissionStatus,
          ),
        };

    return DataRow(
      cells: [
        DataCell(Text('$index')),
        DataCell(
          Text(
            student.matricNumber.toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        DataCell(
          Text(
            student.displayName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        DataCell(Text(_formatScanTime(student.scanAt))),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(locIcon, size: 15, color: locColor),
              const SizedBox(width: 5),
              Text(
                locLabel,
                style: TextStyle(
                  color: locColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: statusFg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        DataCell(
          Text(
            _formatCoords(student.locationEvidence),
            style: const TextStyle(color: AppColors.slate, fontSize: 12),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.onSetAttendance != null)
                widget.updatingStudentUids.contains(student.studentUid)
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : TextButton(
                        onPressed: () => widget.onSetAttendance!(
                          student.studentUid,
                          !student.isAttended,
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: student.isAttended
                              ? kLecturerRed
                              : kLecturerGreen,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 32),
                        ),
                        child: Text(
                          student.isAttended ? 'Mark Absent' : 'Mark Present',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
              IconButton(
                tooltip: 'View location evidence',
                onPressed: () => _showStudentLocationDialog(student),
                icon: const Icon(
                  Icons.map_outlined,
                  size: 18,
                  color: kLecturerPrimaryBlue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Page 3: QR Session Details matching the Figma full-focus layout.
class LecturerQrSessionDetailsView extends StatelessWidget {
  const LecturerQrSessionDetailsView({
    required this.offerings,
    required this.selectedOffering,
    required this.sessions,
    required this.selectedSession,
    required this.busy,
    required this.onBackToDashboard,
    required this.onSelectSession,
    required this.onOpenSession,
    required this.onCloseSession,
    required this.onCreateSession,
    this.onSelectOffering,
    this.onViewAttendance,
    super.key,
  });

  final List<CourseOffering> offerings;
  final CourseOffering? selectedOffering;
  final List<LecturerSessionSummary> sessions;
  final LecturerSessionSummary? selectedSession;
  final bool busy;
  final VoidCallback onBackToDashboard;
  final ValueChanged<CourseOffering>? onSelectOffering;
  final ValueChanged<LecturerSessionSummary> onSelectSession;
  final VoidCallback onOpenSession;
  final VoidCallback onCloseSession;
  final VoidCallback onCreateSession;
  final VoidCallback? onViewAttendance;

  @override
  Widget build(BuildContext context) {
    final session = selectedSession;
    final offering = selectedOffering;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              style: lecturerOutlinedButtonStyle(),
              onPressed: onBackToDashboard,
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to Dashboard'),
            ),
            if (offerings.isNotEmpty && onSelectOffering != null)
              SizedBox(
                width: 290,
                child: DropdownButtonFormField<String>(
                  initialValue: offering?.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Subject / Course',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                  items: offerings
                      .map(
                        (o) => DropdownMenuItem(
                          value: o.id,
                          child: Text(
                            '${_offeringCode(o)} · ${_offeringName(o)} (${o.groupId})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final next = offerings.firstWhere((o) => o.id == id);
                    onSelectOffering!(next);
                  },
                ),
              ),
            if (sessions.isNotEmpty)
              SizedBox(
                width: 300,
                child: DropdownButtonFormField<String>(
                  initialValue: session?.sessionId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Session',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                  items: sessions
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.sessionId,
                          child: Text(
                            '${s.classDate} · ${s.startTime}-${s.endTime} (${s.status.toUpperCase()})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (sid) {
                    if (sid == null) return;
                    final next = sessions.firstWhere((s) => s.sessionId == sid);
                    onSelectSession(next);
                  },
                ),
              ),
            if (session?.status == 'created')
              FilledButton.icon(
                style: lecturerPrimaryButtonStyle(),
                onPressed: busy ? null : onOpenSession,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Open Session'),
              ),
            if (session?.status == 'open')
              TextButton.icon(
                key: const ValueKey('qr-top-close-session-btn'),
                style: TextButton.styleFrom(
                  backgroundColor: kLecturerRedBg,
                  foregroundColor: kLecturerRed,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: kLecturerRedBorder),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: busy ? null : onCloseSession,
                icon: const Icon(Icons.stop_circle_outlined, size: 17),
                label: const Text('Close Session'),
              ),
          ],
        ),
        const SizedBox(height: 18),
        lecturerCard(
          padding: const EdgeInsets.all(28),
          child: session == null || session.status == 'closed'
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    key: const ValueKey('qr-session-empty-state'),
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: session?.status == 'closed'
                              ? kLecturerRedBg
                              : const Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: session?.status == 'closed'
                                ? kLecturerRedBorder
                                : kLecturerBorder,
                          ),
                        ),
                        child: Icon(
                          session?.status == 'closed'
                              ? Icons.lock_outline_rounded
                              : Icons.qr_code_2_outlined,
                          size: 32,
                          color: session?.status == 'closed'
                              ? kLecturerRed
                              : AppColors.slate,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        session?.status == 'closed'
                            ? 'Attendance Session Closed'
                            : 'No Active QR Session',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        session?.status == 'closed'
                            ? 'The QR code has been cleared for ${offering != null ? _offeringCode(offering) : session!.courseOfferingId} (${session!.classDate}, ${session.startTime}-${session.endTime}). Students can no longer scan.'
                            : 'Start a new attendance session to display a scannable QR code for your class.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.slate,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          if (session?.status == 'closed' &&
                              onViewAttendance != null)
                            OutlinedButton.icon(
                              style: lecturerOutlinedButtonStyle(),
                              onPressed: onViewAttendance,
                              icon: const Icon(
                                Icons.people_outline,
                                size: 17,
                              ),
                              label: const Text('Review Student Roster'),
                            ),
                          FilledButton.icon(
                            style: lecturerPrimaryButtonStyle(),
                            onPressed: offerings.isEmpty
                                ? null
                                : onCreateSession,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Start New QR Session'),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.qr_code_2_outlined,
                              size: 20,
                              color: AppColors.slate,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'QR Attendance Code',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            lecturerStatusPill(session.status),
                            if (session.status == 'created') ...[
                              const SizedBox(width: 10),
                              FilledButton.icon(
                                style: lecturerPrimaryButtonStyle(),
                                onPressed: busy ? null : onOpenSession,
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                ),
                                label: const Text('Open Session'),
                              ),
                            ],
                            if (session.status == 'open') ...[
                              const SizedBox(width: 10),
                              FilledButton.icon(
                                key: const ValueKey(
                                  'qr-card-close-session-btn',
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: kLecturerRed,
                                  foregroundColor: AppColors.white,
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: busy ? null : onCloseSession,
                                icon: const Icon(
                                  Icons.stop_circle_outlined,
                                  size: 17,
                                ),
                                label: const Text('Close Session Early'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F6FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Column(
                        children: [
                          _BannerMetaRow(
                            'COURSE:',
                            offering != null
                                ? '${_offeringCode(offering)} - ${_offeringName(offering)}'
                                : session.courseOfferingId,
                          ),
                          _BannerMetaRow(
                            'DATE:',
                            '${session.classDate} (${session.scheduleDay.toUpperCase()})',
                          ),
                          _BannerMetaRow(
                            'TIME:',
                            '${session.startTime} - ${session.endTime}',
                          ),
                          _BannerMetaRow('GROUP:', session.groupId),
                          _BannerMetaRow(
                            'LOCATION:',
                            session.venue.isNotEmpty ? session.venue : '-',
                          ),
                        ],
                      ),
                    ),
                    if (session.status == 'closed') ...[
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: kLecturerRedBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: kLecturerRedBorder),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.lock_outline,
                              color: kLecturerRed,
                              size: 18,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'This session is closed. Students can no longer scan QR codes for this class.',
                                style: TextStyle(
                                  color: Color(0xFF991B1B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    const Text(
                      'Next refresh in',
                      style: TextStyle(color: AppColors.slate, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.status == 'closed'
                          ? 'CLOSED'
                          : session.qrMode == 'dynamic'
                          ? '01:00'
                          : session.status.toUpperCase(),
                      style: TextStyle(
                        color: session.status == 'closed'
                            ? kLecturerRed
                            : kLecturerPrimaryBlue,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Static preview · Live dynamic 60s QR rotation connects in Stage 4C',
                      style: TextStyle(color: AppColors.slate, fontSize: 12),
                    ),
                    const SizedBox(height: 28),
                    LayoutBuilder(
                      builder: (context, qrConstraints) {
                        final qrSize = qrConstraints.maxWidth.clamp(
                          280.0,
                          460.0,
                        );
                        return LecturerQrPreviewFrame(
                          key: const ValueKey('qr-details-large-frame'),
                          size: qrSize,
                          isActive: session.status == 'open',
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    if (session.status == 'open')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kLecturerBorder),
                        ),
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 10,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  size: 18,
                                  color: AppColors.slate,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Ending class early? Close this session to prevent further student scans.',
                                  style: TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: kLecturerRed,
                                foregroundColor: AppColors.white,
                                minimumSize: const Size(0, 42),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: busy ? null : onCloseSession,
                              icon: const Icon(
                                Icons.stop_circle_outlined,
                                size: 17,
                              ),
                              label: const Text('End Class & Close Session'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

/// My Courses view built from real assigned offerings.
class LecturerCoursesView extends StatelessWidget {
  const LecturerCoursesView({
    required this.offerings,
    required this.sessions,
    required this.rosterCache,
    required this.onOpenAttendance,
    required this.onStartQrSession,
    super.key,
  });

  final List<CourseOffering> offerings;
  final List<LecturerSessionSummary> sessions;
  final Map<String, LecturerSessionAttendanceDetail> rosterCache;
  final ValueChanged<CourseOffering> onOpenAttendance;
  final ValueChanged<CourseOffering> onStartQrSession;

  @override
  Widget build(BuildContext context) {
    if (offerings.isEmpty) {
      return lecturerCard(
        child: const Text(
          'No course offerings are assigned to your account yet.',
          style: TextStyle(color: AppColors.slate),
        ),
      );
    }

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: offerings.map((offering) {
        final matching = sessions
            .where((s) => s.courseOfferingId == offering.id)
            .toList();
        final latest = matching
            .map((s) => rosterCache[s.sessionId])
            .whereType<LecturerSessionAttendanceDetail>()
            .firstOrNull;
        final pct = latest != null && latest.students.isNotEmpty
            ? (((latest.verifiedCount + latest.unverifiedCount) /
                      latest.students.length) *
                  100)
                .round()
            : null;
        return SizedBox(
          width: 370,
          child: _CourseOfferingCard(
            offering: offering,
            enrolledCount: latest?.students.length,
            attendancePct: pct,
            sessionCount: matching.length,
            onOpenAttendance: () => onOpenAttendance(offering),
            onStartQrSession: () => onStartQrSession(offering),
          ),
        );
      }).toList(),
    );
  }
}

/// Class Schedule weekly timetable view built from real offering schedules.
class LecturerScheduleView extends StatelessWidget {
  const LecturerScheduleView({required this.offerings, super.key});

  final List<CourseOffering> offerings;

  @override
  Widget build(BuildContext context) {
    const dayOrder = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final grouped = <String, List<(CourseOffering, TimetableEntry)>>{};
    for (final offering in offerings) {
      for (final slot in offering.schedule) {
        grouped.putIfAbsent(slot.scheduleDay, () => []).add((offering, slot));
      }
    }

    if (grouped.isEmpty) {
      return lecturerCard(
        child: const Text(
          'No class slots scheduled yet.',
          style: TextStyle(color: AppColors.slate),
        ),
      );
    }

    return Column(
      children: dayOrder
          .where((day) => grouped.containsKey(day))
          .map((day) {
            final entries = grouped[day]!
              ..sort((a, b) => a.$2.startTime.compareTo(b.$2.startTime));
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: lecturerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            day,
                            style: const TextStyle(
                              color: kLecturerPrimaryBlue,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${entries.length} ${entries.length == 1 ? 'class' : 'classes'}',
                          style: const TextStyle(
                            color: AppColors.slate,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < entries.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 18, color: kLecturerBorder),
                      Row(
                        children: [
                          SizedBox(
                            width: 130,
                            child: Text(
                              '${entries[i].$2.startTime} - ${entries[i].$2.endTime}',
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_offeringCode(entries[i].$1)} · ${_offeringName(entries[i].$1)}',
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Group ${entries[i].$1.groupId} · ${entries[i].$2.venue}',
                                  style: const TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          })
          .toList(),
    );
  }
}

/// Page 4: Lecturer My Profile matching the Figma two-column layout.
class LecturerProfileView extends StatelessWidget {
  const LecturerProfileView({
    required this.user,
    required this.offerings,
    required this.sessions,
    required this.defaultDynamicQr,
    required this.defaultRequireLocation,
    required this.onToggleDynamicQr,
    required this.onToggleRequireLocation,
    super.key,
  });

  final AuthUser user;
  final List<CourseOffering> offerings;
  final List<LecturerSessionSummary> sessions;
  final bool defaultDynamicQr;
  final bool defaultRequireLocation;
  final ValueChanged<bool> onToggleDynamicQr;
  final ValueChanged<bool> onToggleRequireLocation;

  @override
  Widget build(BuildContext context) {
    final name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!
        : 'Lecturer';
    final totalSlots = offerings.fold<int>(
      0,
      (sum, o) => sum + o.schedule.length,
    );
    final semesterLabel = offerings.isNotEmpty
        ? offerings.first.semesterId
        : 'No active semester';

    final leftCard = lecturerCard(
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              lecturerInitials(name),
              style: const TextStyle(
                color: kLecturerPrimaryBlue,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Lecturer',
            style: TextStyle(color: AppColors.slate, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: kLecturerGreenBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Active',
                  style: TextStyle(
                    color: Color(0xFF15803D),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  semesterLabel,
                  style: const TextStyle(
                    color: kLecturerPrimaryBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _ProfileMiniStat('${offerings.length}', 'Courses')),
              const SizedBox(width: 8),
              Expanded(child: _ProfileMiniStat('$totalSlots', 'Slots')),
              const SizedBox(width: 8),
              Expanded(child: _ProfileMiniStat('${sessions.length}', 'Sessions')),
            ],
          ),
          const Divider(height: 28, color: kLecturerBorder),
          _ProfileInfoItem(Icons.badge_outlined, 'Role', 'Lecturer'),
          _ProfileInfoItem(
            Icons.perm_identity_outlined,
            'Staff ID',
            user.staffId ?? 'Assigned Faculty',
          ),
          _ProfileInfoItem(
            Icons.apartment_outlined,
            'Department',
            user.department ?? 'Information Technology',
          ),
          _ProfileInfoItem(
            Icons.mail_outline,
            'University Email',
            user.email ?? 'Not set',
          ),
          _ProfileInfoItem(
            Icons.calendar_today_outlined,
            'Active Semester',
            semesterLabel,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: kLecturerBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.slate),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Faculty profile records are maintained by University Administration.',
                    style: TextStyle(
                      color: AppColors.slate,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final rightColumn = Column(
      children: [
        lecturerCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.menu_book_outlined,
                            color: kLecturerPrimaryBlue,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Teaching Load & Subjects',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '$semesterLabel · Assigned courses',
                              style: const TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: kLecturerBorder),
              if (offerings.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No assigned courses yet.',
                    style: TextStyle(color: AppColors.slate),
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingTextStyle: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    columns: const [
                      DataColumn(label: Text('Course')),
                      DataColumn(label: Text('Group')),
                      DataColumn(label: Text('Weekly Schedule')),
                      DataColumn(label: Text('Venue')),
                      DataColumn(label: Text('Sessions')),
                    ],
                    rows: offerings.map((o) {
                      final slot = o.schedule.isNotEmpty
                          ? o.schedule.first
                          : null;
                      final count = sessions
                          .where((s) => s.courseOfferingId == o.id)
                          .length;
                      return DataRow(
                        cells: [
                          DataCell(
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _offeringCode(o),
                                  style: const TextStyle(
                                    color: kLecturerPrimaryBlue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _offeringName(o),
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DataCell(Text(o.groupId)),
                          DataCell(
                            Text(
                              slot != null
                                  ? '${slot.scheduleDay} · ${slot.startTime}-${slot.endTime}'
                                  : '-',
                            ),
                          ),
                          DataCell(Text(slot?.venue ?? '-')),
                          DataCell(Text('$count')),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              const Divider(height: 1, color: kLecturerBorder),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total teaching load',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${offerings.length} courses · $totalSlots slots · ${sessions.length} sessions',
                      style: const TextStyle(
                        color: kLecturerPrimaryBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        lecturerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.settings_outlined,
                      color: kLecturerPrimaryBlue,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Attendance Session Defaults',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Pre-selected options when creating a new QR session',
                        style: TextStyle(color: AppColors.slate, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24, color: kLecturerBorder),
              _PrefToggleRow(
                title: 'Dynamic QR by default',
                subtitle:
                    'Pre-select 1-minute auto-refreshing QR for new sessions.',
                value: defaultDynamicQr,
                onChanged: onToggleDynamicQr,
              ),
              const Divider(height: 18, color: kLecturerBorder),
              _PrefToggleRow(
                title: 'Require location verification',
                subtitle: 'Pre-select physical class mode with GPS evidence.',
                value: defaultRequireLocation,
                onChanged: onToggleRequireLocation,
              ),
            ],
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(
            children: [leftCard, const SizedBox(height: 18), rightColumn],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 310, child: leftCard),
            const SizedBox(width: 18),
            Expanded(child: rightColumn),
          ],
        );
      },
    );
  }
}

// ──────────────────── Private Helper Widgets ────────────────────

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewKpiCard extends StatelessWidget {
  const _OverviewKpiCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
    required this.footer,
    required this.footerColor,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final String footer;
  final Color footerColor;

  @override
  Widget build(BuildContext context) {
    return lecturerCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: AppColors.slate, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                    if (unit.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          unit,
                          style: const TextStyle(
                            color: AppColors.slate,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  footer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: footerColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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

class _CourseOfferingCard extends StatelessWidget {
  const _CourseOfferingCard({
    required this.offering,
    required this.enrolledCount,
    required this.attendancePct,
    required this.sessionCount,
    required this.onOpenAttendance,
    required this.onStartQrSession,
  });

  final CourseOffering offering;
  final int? enrolledCount;
  final int? attendancePct;
  final int sessionCount;
  final VoidCallback onOpenAttendance;
  final VoidCallback onStartQrSession;

  @override
  Widget build(BuildContext context) {
    final slot = offering.schedule.isNotEmpty ? offering.schedule.first : null;
    final code = _offeringCode(offering);
    final name = _offeringName(offering);

    return lecturerCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  code,
                  style: const TextStyle(
                    color: kLecturerPrimaryBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: attendancePct != null
                      ? kLecturerGreenBg
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  attendancePct != null
                      ? 'Attendance: $attendancePct%'
                      : '$sessionCount ${sessionCount == 1 ? 'session' : 'sessions'}',
                  style: TextStyle(
                    color: attendancePct != null
                        ? const Color(0xFF15803D)
                        : AppColors.slate,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Group ${offering.groupId}',
            style: const TextStyle(color: AppColors.slate, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                enrolledCount != null
                    ? '$enrolledCount students'
                    : '$sessionCount ${sessionCount == 1 ? 'session' : 'sessions'} recorded',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                attendancePct != null ? 'Latest session' : 'No roster loaded',
                style: const TextStyle(color: AppColors.slate, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: attendancePct != null ? attendancePct! / 100.0 : 0.0,
              minHeight: 5,
              backgroundColor: const Color(0xFFE2E8F0),
              color: kLecturerPrimaryBlue,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kLecturerBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: AppColors.slate,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    slot != null
                        ? '${slot.scheduleDay} · ${slot.startTime}-${slot.endTime} · ${slot.venue}'
                        : 'Schedule pending',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: kLecturerBorder),
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  onPressed: onOpenAttendance,
                  icon: const Icon(Icons.fact_check_outlined, size: 15),
                  label: const Text(
                    'Attendance',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kLecturerPrimaryBlue,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  onPressed: onStartQrSession,
                  icon: const Icon(Icons.qr_code_2_outlined, size: 15),
                  label: const Text(
                    'Start QR',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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

class _IndicatorKpiCard extends StatelessWidget {
  const _IndicatorKpiCard({
    required this.label,
    required this.count,
    required this.percentage,
    required this.icon,
    required this.fgColor,
    required this.bgColor,
    required this.borderColor,
  });

  final String label;
  final int count;
  final int percentage;
  final IconData icon;
  final Color fgColor;
  final Color bgColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: fgColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$count',
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                  ),
                ),
                const Text(
                  'students',
                  style: TextStyle(color: AppColors.slate, fontSize: 11),
                ),
              ],
            ),
          ),
          LecturerAttendanceRing(
            percentage: percentage,
            color: fgColor,
            trackColor: fgColor.withValues(alpha: 0.18),
          ),
        ],
      ),
    );
  }
}

class _MetaIconLine extends StatelessWidget {
  const _MetaIconLine(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.slate),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.slate, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerMetaRow extends StatelessWidget {
  const _BannerMetaRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.ink, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMiniStat extends StatelessWidget {
  const _ProfileMiniStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kLecturerBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: AppColors.slate, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoItem extends StatelessWidget {
  const _ProfileInfoItem(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.slate),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: AppColors.slate, fontSize: 11),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

class _PrefToggleRow extends StatelessWidget {
  const _PrefToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.slate, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch(
          value: value,
          activeTrackColor: kLecturerPrimaryBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _DialogDetailRow extends StatelessWidget {
  const _DialogDetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.slate, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

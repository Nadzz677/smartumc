import 'package:flutter/material.dart';

import '../../core/academics/academic_models.dart';
import '../../core/design_system/app_colors.dart';
import '../admin/admin_form_modal.dart';
import 'lecturer_attendance_models.dart';
import 'lecturer_widgets.dart';

String _rosterOfferingCode(CourseOffering offering) {
  if (offering.schedule.isNotEmpty &&
      offering.schedule.first.courseCode != null &&
      offering.schedule.first.courseCode!.trim().isNotEmpty) {
    return offering.schedule.first.courseCode!;
  }
  return offering.courseId;
}

String _rosterOfferingName(CourseOffering offering) {
  if (offering.schedule.isNotEmpty &&
      offering.schedule.first.courseName.trim().isNotEmpty) {
    return offering.schedule.first.courseName;
  }
  return offering.courseId;
}

/// Dedicated Lecturer Student Roster section: shows the full list of enrolled
/// students for any assigned subject and lets the lecturer mark each student
/// as Attended or Not Attended for the selected session.
class LecturerStudentRosterView extends StatefulWidget {
  const LecturerStudentRosterView({
    required this.offerings,
    required this.selectedOffering,
    required this.offeringStudents,
    required this.sessions,
    required this.selectedSession,
    required this.attendanceDetail,
    required this.updatingStudentUids,
    required this.busy,
    required this.onSelectOffering,
    required this.onSelectSession,
    required this.onSetAttendance,
    super.key,
  });

  final List<CourseOffering> offerings;
  final CourseOffering? selectedOffering;
  final List<LecturerOfferingStudent> offeringStudents;
  final List<LecturerSessionSummary> sessions;
  final LecturerSessionSummary? selectedSession;
  final LecturerSessionAttendanceDetail? attendanceDetail;
  final Set<String> updatingStudentUids;
  final bool busy;
  final ValueChanged<CourseOffering> onSelectOffering;
  final ValueChanged<LecturerSessionSummary> onSelectSession;
  final Future<void> Function(String studentUid, bool attended) onSetAttendance;

  @override
  State<LecturerStudentRosterView> createState() =>
      _LecturerStudentRosterViewState();
}

class _LecturerStudentRosterViewState extends State<LecturerStudentRosterView> {
  final _searchCtrl = TextEditingController();
  String _filter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.offerings.isEmpty) {
      return lecturerCard(
        child: const Text(
          'No course offerings are assigned to your account yet.',
          style: TextStyle(color: AppColors.slate),
        ),
      );
    }

    final offering = widget.selectedOffering ?? widget.offerings.first;
    final session = widget.selectedSession;
    final detail = widget.attendanceDetail;

    final attendanceByUid = <String, LecturerRosterStudent>{
      for (final s in detail?.students ?? const <LecturerRosterStudent>[])
        s.studentUid: s,
    };

    // Merge full subject enrollment list with session attendance records so
    // every enrolled student always appears, even before a session is created.
    final mergedStudents = <_MergedRosterRow>[];
    final seenUids = <String>{};
    for (final enrolled in widget.offeringStudents) {
      seenUids.add(enrolled.studentUid);
      final rec = attendanceByUid[enrolled.studentUid];
      mergedStudents.add(
        _MergedRosterRow(
          studentUid: enrolled.studentUid,
          displayName: enrolled.displayName,
          matricNumber: enrolled.matricNumber,
          contactEmail: enrolled.contactEmail,
          programme: enrolled.programme,
          record: rec,
        ),
      );
    }
    for (final rec in detail?.students ?? const <LecturerRosterStudent>[]) {
      if (seenUids.add(rec.studentUid)) {
        mergedStudents.add(
          _MergedRosterRow(
            studentUid: rec.studentUid,
            displayName: rec.displayName,
            matricNumber: rec.matricNumber,
            record: rec,
          ),
        );
      }
    }
    mergedStudents.sort((a, b) => a.displayName.compareTo(b.displayName));

    final totalEnrolled = mergedStudents.length;
    final attendedCount = mergedStudents.where((r) => r.isAttended).length;
    final notAttendedCount = totalEnrolled - attendedCount;
    final ratePct = totalEnrolled > 0
        ? ((attendedCount / totalEnrolled) * 100).round()
        : 0;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = mergedStudents.where((row) {
      if (_filter == 'attended' && !row.isAttended) return false;
      if (_filter == 'not_attended' && row.isAttended) return false;
      if (query.isEmpty) return true;
      return row.displayName.toLowerCase().contains(query) ||
          row.matricNumber.toLowerCase().contains(query) ||
          (row.contactEmail?.toLowerCase().contains(query) ?? false);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subject + Session selector toolbar
        lecturerCard(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            spacing: 14,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 340,
                child: PortalDropdownField<String>(
                  key: const ValueKey('roster-offering-dropdown'),
                  label: 'Subject / Course Offering',
                  value: offering.id,
                  prefixIcon: const Icon(
                    Icons.menu_book_outlined,
                    size: 18,
                    color: AppColors.slate,
                  ),
                  options: widget.offerings
                      .map(
                        (o) => PortalDropdownOption<String>(
                          value: o.id,
                          label:
                              '${_rosterOfferingCode(o)} · ${_rosterOfferingName(o)}',
                          subtitle: 'Group ${o.groupId} · ${o.semesterId}',
                          badge: o.groupId,
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final next = widget.offerings.firstWhere(
                      (o) => o.id == id,
                    );
                    widget.onSelectOffering(next);
                  },
                ),
              ),
              if (widget.sessions.isNotEmpty)
                SizedBox(
                  width: 310,
                  child: PortalDropdownField<String>(
                    key: const ValueKey('roster-session-dropdown'),
                    label: 'Attendance Session',
                    value: session?.sessionId,
                    prefixIcon: const Icon(
                      Icons.event_note_outlined,
                      size: 18,
                      color: AppColors.slate,
                    ),
                    options: widget.sessions.map((s) {
                      final (dot, fg, bg) = switch (s.status.toLowerCase()) {
                        'open' => (
                          kLecturerGreen,
                          kLecturerGreen,
                          kLecturerGreenBg,
                        ),
                        'closed' => (
                          kLecturerRed,
                          kLecturerRed,
                          kLecturerRedBg,
                        ),
                        _ => (
                          kLecturerYellow,
                          const Color(0xFFB45309),
                          kLecturerYellowBg,
                        ),
                      };
                      return PortalDropdownOption<String>(
                        value: s.sessionId,
                        label: '${s.classDate} · ${s.startTime}-${s.endTime}',
                        subtitle:
                            '${s.scheduleDay}${s.venue.isNotEmpty ? ' · ${s.venue}' : ''}',
                        badge: s.status.toUpperCase(),
                        badgeColor: fg,
                        badgeBgColor: bg,
                        leadingDotColor: dot,
                      );
                    }).toList(),
                    onChanged: (sid) {
                      if (sid == null) return;
                      final next = widget.sessions.firstWhere(
                        (s) => s.sessionId == sid,
                      );
                      widget.onSelectSession(next);
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 4 KPI summary tiles
        LayoutBuilder(
          builder: (context, constraints) {
            final tiles = [
              _RosterStatCard(
                label: 'Enrolled Students',
                value: '$totalEnrolled',
                subtitle: '${_rosterOfferingCode(offering)} · ${offering.groupId}',
                icon: Icons.groups_outlined,
                color: kLecturerPrimaryBlue,
                tint: const Color(0xFFEFF6FF),
              ),
              _RosterStatCard(
                label: 'Attended',
                value: session == null ? '-' : '$attendedCount',
                subtitle: session == null
                    ? 'Select or create a session'
                    : 'Marked present or scanned',
                icon: Icons.check_circle_outline,
                color: kLecturerGreen,
                tint: kLecturerGreenBg,
              ),
              _RosterStatCard(
                label: 'Not Attended',
                value: session == null ? '-' : '$notAttendedCount',
                subtitle: session == null
                    ? 'Select or create a session'
                    : 'No scan or marked absent',
                icon: Icons.cancel_outlined,
                color: kLecturerRed,
                tint: kLecturerRedBg,
              ),
              _RosterStatCard(
                label: 'Attendance Rate',
                value: session == null ? '-' : '$ratePct%',
                subtitle: session == null
                    ? 'No active session'
                    : '${session.classDate} (${session.status.toUpperCase()})',
                icon: Icons.pie_chart_outline,
                color: const Color(0xFF4F46E5),
                tint: const Color(0xFFEEF2FF),
              ),
            ];
            if (constraints.maxWidth < 860) {
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: tiles
                    .map((t) => SizedBox(width: 260, child: t))
                    .toList(),
              );
            }
            return Row(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  Expanded(child: tiles[i]),
                  if (i < tiles.length - 1) const SizedBox(width: 14),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 18),

        if (session == null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 18),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: const [
                Icon(
                  Icons.info_outline,
                  color: kLecturerPrimaryBlue,
                  size: 20,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No attendance session exists for this subject yet. Go to My Courses to start a session before marking attendance.',
                    style: TextStyle(color: AppColors.ink, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

        // Full Student Roster Table with Attended / Not Attended controls
        lecturerCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subject Student Roster ($totalEnrolled)',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Click Attended or Not Attended to update any student record directly.',
                          style: TextStyle(
                            color: AppColors.slate,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: 260,
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: adminInputDecoration(
                              hintText: 'Search name or matric no...',
                              prefixIcon: const Icon(Icons.search, size: 18),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: PortalDropdownField<String>(
                            value: _filter,
                            options: const [
                              PortalDropdownOption(
                                value: 'all',
                                label: 'All Students',
                              ),
                              PortalDropdownOption(
                                value: 'attended',
                                label: 'Attended',
                                leadingDotColor: kLecturerGreen,
                              ),
                              PortalDropdownOption(
                                value: 'not_attended',
                                label: 'Not Attended',
                                leadingDotColor: kLecturerRed,
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _filter = v ?? 'all'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: kLecturerBorder),
              if (widget.busy && mergedStudents.isEmpty)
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
                    'No students found for this subject or filter.',
                    style: TextStyle(color: AppColors.slate),
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 28,
                    horizontalMargin: 22,
                    dataRowMinHeight: 58,
                    dataRowMaxHeight: 66,
                    headingTextStyle: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    columns: const [
                      DataColumn(label: Text('No.')),
                      DataColumn(label: Text('Matric No.')),
                      DataColumn(label: Text('Student')),
                      DataColumn(label: Text('Attendance Status')),
                      DataColumn(label: Text('Modify Attendance')),
                    ],
                    rows: [
                      for (var i = 0; i < filtered.length; i++)
                        _buildRow(i + 1, filtered[i], session != null),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  DataRow _buildRow(int index, _MergedRosterRow row, bool hasSession) {
    final saving = widget.updatingStudentUids.contains(row.studentUid);
    final attended = row.isAttended;
    final rec = row.record;
    final isManual =
        rec?.lecturerJudgementStatus == 'marked_present' ||
        rec?.lecturerJudgementStatus == 'marked_absent';

    final (badgeBg, badgeFg, badgeText) = !hasSession
        ? (const Color(0xFFF1F5F9), const Color(0xFF475569), 'No Session')
        : attended
        ? (
            rec?.displayIndicator == 'yellow'
                ? kLecturerYellowBg
                : kLecturerGreenBg,
            rec?.displayIndicator == 'yellow'
                ? const Color(0xFFB45309)
                : const Color(0xFF15803D),
            rec?.displayIndicator == 'yellow'
                ? 'Attended (Unverified)'
                : 'Attended',
          )
        : (kLecturerRedBg, const Color(0xFFB91C1C), 'Not Attended');

    return DataRow(
      cells: [
        DataCell(Text('$index')),
        DataCell(
          Text(
            row.matricNumber.toUpperCase(),
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.displayName,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              Text(
                row.contactEmail?.isNotEmpty == true
                    ? row.contactEmail!
                    : (row.programme ?? 'Diploma in Information Technology'),
                style: const TextStyle(color: AppColors.slate, fontSize: 11.5),
              ),
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isManual) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Edited',
                    style: TextStyle(
                      color: kLecturerPrimaryBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        DataCell(
          !hasSession
              ? const Text(
                  'Create session first',
                  style: TextStyle(color: AppColors.slate, fontSize: 12),
                )
              : saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _AttendanceChoiceChip(
                      key: ValueKey('roster-attend-${row.studentUid}'),
                      label: 'Attended',
                      icon: Icons.check_rounded,
                      selected: attended,
                      activeBg: kLecturerGreen,
                      activeBorder: kLecturerGreen,
                      inactiveFg: const Color(0xFF15803D),
                      onTap: attended
                          ? null
                          : () => widget.onSetAttendance(row.studentUid, true),
                    ),
                    const SizedBox(width: 8),
                    _AttendanceChoiceChip(
                      key: ValueKey('roster-absent-${row.studentUid}'),
                      label: 'Not Attended',
                      icon: Icons.close_rounded,
                      selected: !attended,
                      activeBg: kLecturerRed,
                      activeBorder: kLecturerRed,
                      inactiveFg: const Color(0xFFB91C1C),
                      onTap: !attended
                          ? null
                          : () => widget.onSetAttendance(row.studentUid, false),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _MergedRosterRow {
  const _MergedRosterRow({
    required this.studentUid,
    required this.displayName,
    required this.matricNumber,
    this.contactEmail,
    this.programme,
    this.record,
  });

  final String studentUid;
  final String displayName;
  final String matricNumber;
  final String? contactEmail;
  final String? programme;
  final LecturerRosterStudent? record;

  bool get isAttended => record?.isAttended ?? false;
}

class _RosterStatCard extends StatelessWidget {
  const _RosterStatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return lecturerCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.slate, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceChoiceChip extends StatelessWidget {
  const _AttendanceChoiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeBg,
    required this.activeBorder,
    required this.inactiveFg,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeBg;
  final Color activeBorder;
  final Color inactiveFg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? activeBg : AppColors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? activeBorder : kLecturerBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? AppColors.white : inactiveFg,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.white : AppColors.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/media/web_file_picker.dart';
import 'admin_form_modal.dart';
import 'admin_models.dart';
import 'admin_repository.dart';
import 'admin_student_views.dart';

/// Connected management tables + creation/edit/delete modals for the Admin
/// sidebar modules (Lecturers, Academic Management, Course Registration,
/// Class Scheduling, Bulletins, Academic Calendar, Academic Results).
class AdminPortalSectionView extends StatefulWidget {
  const AdminPortalSectionView({
    required this.sectionIndex,
    required this.repository,
    required this.catalog,
    required this.students,
    required this.lecturers,
    required this.onRefresh,
    super.key,
  });

  final int sectionIndex;
  final AdminRepository repository;
  final AdminPortalCatalog catalog;
  final List<AdminUserRecord> students;
  final List<AdminUserRecord> lecturers;
  final Future<void> Function() onRefresh;

  @override
  State<AdminPortalSectionView> createState() => _AdminPortalSectionViewState();
}

class _AdminPortalSectionViewState extends State<AdminPortalSectionView> {
  final _searchCtrl = TextEditingController();

  AdminRepository get repository => widget.repository;
  AdminPortalCatalog get catalog => widget.catalog;
  List<AdminUserRecord> get students => widget.students;
  List<AdminUserRecord> get lecturers => widget.lecturers;
  Future<void> Function() get onRefresh => widget.onRefresh;

  @override
  void didUpdateWidget(covariant AdminPortalSectionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sectionIndex != widget.sectionIndex) {
      _searchCtrl.clear();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _query => _searchCtrl.text.trim().toLowerCase();

  Map<String, AdminUserRecord> get _studentByUid => {
    for (final s in students) s.uid: s,
  };

  Map<String, AdminUserRecord> get _lecturerByUid => {
    for (final l in lecturers) l.uid: l,
  };

  Map<String, Map<String, dynamic>> get _courseById => {
    for (final c in catalog.courses) (c['id'] as String): c,
  };

  Map<String, Map<String, dynamic>> get _offeringById => {
    for (final o in catalog.offerings) (o['id'] as String): o,
  };

  String _studentPrimaryLabel(String? uid) {
    if (uid == null || uid.isEmpty) return '-';
    final stu = _studentByUid[uid];
    if (stu == null) return uid;
    return stu.displayName;
  }

  String? _studentMatricLabel(String? uid) {
    if (uid == null || uid.isEmpty) return null;
    final stu = _studentByUid[uid];
    final matric = stu?.matricNumber;
    if (matric == null || matric.isEmpty) return null;
    return matric.toUpperCase();
  }

  String _courseReadableLabel(String? courseId) {
    if (courseId == null || courseId.isEmpty) return '-';
    final c = _courseById[courseId];
    if (c == null) return courseId;
    final code = c['courseCode'] as String?;
    final name = (c['courseName'] as String?) ?? courseId;
    return code != null && code.isNotEmpty ? '$code · $name' : name;
  }

  String _offeringReadableLabel(String? offeringId) {
    if (offeringId == null || offeringId.isEmpty) return '-';
    final o = _offeringById[offeringId];
    if (o == null) return offeringId;
    final courseLabel = _courseReadableLabel(o['courseId'] as String?);
    final group = (o['groupId'] as String?) ?? '';
    return group.isNotEmpty ? '$courseLabel ($group)' : courseLabel;
  }

  String _lecturerReadableLabel(Map<String, dynamic> offering) {
    final savedName = offering['lecturerName'] as String?;
    if (savedName != null && savedName.trim().isNotEmpty) return savedName;
    final uid = offering['lecturerUid'] as String?;
    if (uid == null || uid.isEmpty) return '-';
    return _lecturerByUid[uid]?.displayName ?? uid;
  }

  Widget _studentCell(String? studentUid) {
    final name = _studentPrimaryLabel(studentUid);
    final matric = _studentMatricLabel(studentUid);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        if (matric != null)
          Text(
            matric,
            style: const TextStyle(color: AppColors.slate, fontSize: 11.5),
          ),
      ],
    );
  }

  Widget _searchBar(String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: adminSurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: TextField(
          controller: _searchCtrl,
          decoration: adminInputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () => setState(_searchCtrl.clear),
                    icon: const Icon(Icons.close, size: 18),
                  ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRecord({
    required BuildContext context,
    required String entityType,
    required String recordId,
    required String displayLabel,
  }) async {
    final confirmed = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: 'Delete Record',
        subtitle: 'Permanently remove "$displayLabel"?',
        icon: Icons.delete_outline,
        primaryLabel: 'Delete',
        maxWidth: 460,
        onSubmit: () => Navigator.pop(ctx, true),
        child: const Text(
          'This action removes the record from Cloud Firestore and logs an administrative audit entry. Active dependencies (such as enrolled students) are protected automatically.',
          style: TextStyle(color: Color(0xFF334155), fontSize: 14, height: 1.5),
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await repository.deletePortalRecord(
        entityType: entityType,
        recordId: recordId,
      );
      await onRefresh();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "$displayLabel".')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete: $e')),
      );
    }
  }

  Future<void> _openResetLecturerPasswordDialog(
    BuildContext context,
    AdminUserRecord lecturer,
  ) async {
    final pwCtrl = TextEditingController();
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: 'Reset Lecturer Password',
        subtitle:
            'Set a new password for ${lecturer.displayName} (${lecturer.staffId ?? lecturer.email}).',
        icon: Icons.lock_reset_outlined,
        primaryLabel: 'Reset Password',
        maxWidth: 500,
        onSubmit: () => Navigator.pop(ctx, true),
        child: AdminLabeledField(
          label: 'New Password',
          requiredField: true,
          child: TextField(
            controller: pwCtrl,
            decoration: adminInputDecoration(
              hintText: 'Minimum 6 characters',
            ),
          ),
        ),
      ),
    );
    if (ok == true && pwCtrl.text.trim().length >= 6) {
      try {
        await repository.resetUserPassword(
          targetUid: lecturer.uid,
          newPassword: pwCtrl.text,
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password reset for ${lecturer.displayName}.'),
          ),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reset password: $e')),
        );
      }
    }
    pwCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.sectionIndex) {
      2 => _buildLecturers(context),
      3 => _buildCourses(context),
      4 => _buildEnrollments(context),
      5 => _buildResults(context),
      6 => _buildScheduling(context),
      7 => _buildBulletins(context),
      8 => _buildCalendar(context),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _sectionHeader({
    required String title,
    required String subtitle,
    required String ctaLabel,
    required VoidCallback onCta,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.slate, fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        FilledButton(
          onPressed: onCta,
          style: adminPrimaryButtonStyle(),
          child: Text(ctaLabel),
        ),
      ],
    );
  }

  Widget _buildLecturers(BuildContext context) {
    final filtered = _query.isEmpty
        ? lecturers
        : lecturers.where((l) {
            final hay = [
              l.displayName,
              l.staffId,
              l.department,
              l.email,
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Lecturer Management',
          subtitle:
              'Manage faculty profiles, department assignments, and teaching accounts.',
          ctaLabel: '+ Add New Lecturer',
          onCta: () => _openAddLecturerDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search lecturers by name, staff ID, or department...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No lecturers found matching your search.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Lecturer Name')),
                    DataColumn(label: Text('Staff ID')),
                    DataColumn(label: Text('Department')),
                    DataColumn(label: Text('Login Alias')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filtered.map((l) {
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            l.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text(l.staffId ?? '-')),
                        DataCell(Text(l.department ?? '-')),
                        DataCell(Text(l.email)),
                        DataCell(adminStatusBadge(l.status)),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    _openResetLecturerPasswordDialog(
                                      context,
                                      l,
                                    ),
                                child: const Text('Reset Password'),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await repository.updateUserStatus(
                                    targetUid: l.uid,
                                    status: l.status == 'active'
                                        ? 'inactive'
                                        : 'active',
                                  );
                                  await onRefresh();
                                },
                                child: Text(
                                  l.status == 'active'
                                      ? 'Deactivate'
                                      : 'Activate',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildCourses(BuildContext context) {
    final filtered = _query.isEmpty
        ? catalog.courses
        : catalog.courses.where((c) {
            final hay = [
              c['courseCode'],
              c['courseName'],
              c['programme'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Academic Management',
          subtitle: 'Configure DIT programmes and the course catalogue.',
          ctaLabel: '+ Add Course',
          onCta: () => _openAddCourseDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search courses by code or course name...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No courses found in catalogue.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Course Name')),
                    DataColumn(label: Text('Credits')),
                    DataColumn(label: Text('Programme')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filtered.map((c) {
                    final id = c['id'] as String;
                    final code = (c['courseCode'] as String?) ?? id;
                    final name = (c['courseName'] as String?) ?? id;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            code,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text(name)),
                        DataCell(Text('${c['creditHours'] ?? '-'}')),
                        DataCell(Text((c['programme'] as String?) ?? 'DIT')),
                        DataCell(
                          adminStatusBadge((c['status'] as String?) ?? 'active'),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    _openAddCourseDialog(context, existing: c),
                                child: const Text('Edit'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB91C1C),
                                ),
                                onPressed: () => _confirmDeleteRecord(
                                  context: context,
                                  entityType: 'course',
                                  recordId: id,
                                  displayLabel: '$code · $name',
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildEnrollments(BuildContext context) {
    final filtered = _query.isEmpty
        ? catalog.enrollments
        : catalog.enrollments.where((e) {
            final uid = e['studentUid'] as String?;
            final offId = e['courseOfferingId'] as String?;
            final hay = [
              _studentPrimaryLabel(uid),
              _studentMatricLabel(uid),
              _offeringReadableLabel(offId),
              e['semesterId'],
              e['status'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Course Registration',
          subtitle:
              'Assign student course enrollments and review registration statuses.',
          ctaLabel: '+ New Enrollment',
          onCta: () => _openAssignEnrollmentDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search enrollments by student name, matric no, or course...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No course enrollments match your search.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Student')),
                    DataColumn(label: Text('Course & Group')),
                    DataColumn(label: Text('Semester')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Action')),
                  ],
                  rows: filtered.map((e) {
                    final status = (e['status'] as String?) ?? 'enrolled';
                    return DataRow(
                      cells: [
                        DataCell(_studentCell(e['studentUid'] as String?)),
                        DataCell(
                          Text(
                            _offeringReadableLabel(
                              e['courseOfferingId'] as String?,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DataCell(Text((e['semesterId'] as String?) ?? '-')),
                        DataCell(adminStatusBadge(status)),
                        DataCell(
                          TextButton(
                            onPressed: () async {
                              await repository.updateEnrollmentStatus(
                                enrollmentId: e['id'] as String,
                                status: status == 'enrolled'
                                    ? 'dropped'
                                    : 'enrolled',
                              );
                              await onRefresh();
                            },
                            child: Text(
                              status == 'enrolled' ? 'Drop' : 'Re-enroll',
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildScheduling(BuildContext context) {
    final filtered = _query.isEmpty
        ? catalog.offerings
        : catalog.offerings.where((o) {
            final hay = [
              _courseReadableLabel(o['courseId'] as String?),
              _lecturerReadableLabel(o),
              o['groupId'],
              o['venue'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Class Scheduling',
          subtitle:
              'Manage weekly timetables, assigned lecturers, and lecture venues.',
          ctaLabel: '+ Add Class Slot',
          onCta: () => _openAddOfferingDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search class slots by course, lecturer, group, or venue...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No class offerings scheduled yet.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Course')),
                    DataColumn(label: Text('Group')),
                    DataColumn(label: Text('Lecturer')),
                    DataColumn(label: Text('Weekly Schedule')),
                    DataColumn(label: Text('Venue')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filtered.map((o) {
                    final id = o['id'] as String;
                    final sched =
                        o['schedule'] is List &&
                            (o['schedule'] as List).isNotEmpty
                        ? Map<String, dynamic>.from(
                            (o['schedule'] as List).first as Map,
                          )
                        : <String, dynamic>{};
                    final courseLabel = _courseReadableLabel(
                      o['courseId'] as String?,
                    );
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            courseLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text((o['groupId'] as String?) ?? '-')),
                        DataCell(Text(_lecturerReadableLabel(o))),
                        DataCell(
                          Text(
                            '${sched['scheduleDay'] ?? '-'} · ${sched['startTime'] ?? ''}-${sched['endTime'] ?? ''}',
                          ),
                        ),
                        DataCell(
                          Text(
                            (sched['venue'] as String?) ??
                                (o['venue'] as String?) ??
                                '-',
                          ),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () => _openAddOfferingDialog(
                                  context,
                                  existing: o,
                                ),
                                child: const Text('Edit'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB91C1C),
                                ),
                                onPressed: () => _confirmDeleteRecord(
                                  context: context,
                                  entityType: 'courseOffering',
                                  recordId: id,
                                  displayLabel:
                                      '$courseLabel (${o['groupId'] ?? id})',
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildBulletins(BuildContext context) {
    final filtered = _query.isEmpty
        ? catalog.bulletins
        : catalog.bulletins.where((b) {
            final hay = [
              b['title'],
              b['authorLabel'],
              b['category'],
              b['status'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Bulletin Management',
          subtitle:
              'Create and publish university or club announcements with optional PDF/image documents.',
          ctaLabel: '+ New Announcement',
          onCta: () => _openBulletinDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search announcements by title, organizer, or category...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No announcements found.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Title')),
                    DataColumn(label: Text('Organizer')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Attachment')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Publish Date')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filtered.map((b) {
                    final id = b['id'] as String;
                    final title = (b['title'] as String?) ?? '-';
                    final attachName = b['attachmentName'] as String?;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text((b['authorLabel'] as String?) ?? '-')),
                        DataCell(Text((b['category'] as String?) ?? '-')),
                        DataCell(
                          Text(
                            attachName != null && attachName.isNotEmpty
                                ? attachName
                                : '-',
                            style: TextStyle(
                              color: attachName != null
                                  ? kAdminPrimaryBlue
                                  : AppColors.slate,
                              fontWeight: attachName != null
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        DataCell(
                          adminStatusBadge((b['status'] as String?) ?? 'draft'),
                        ),
                        DataCell(Text((b['publishDate'] as String?) ?? '-')),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    _openBulletinDialog(context, existing: b),
                                child: const Text('Edit'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB91C1C),
                                ),
                                onPressed: () => _confirmDeleteRecord(
                                  context: context,
                                  entityType: 'bulletin',
                                  recordId: id,
                                  displayLabel: title,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context) {
    final filtered = _query.isEmpty
        ? catalog.calendarEvents
        : catalog.calendarEvents.where((e) {
            final hay = [
              e['title'],
              e['eventType'],
              e['startDate'],
              e['endDate'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Academic Calendar',
          subtitle:
              'Maintain semester dates, examination periods, and university holidays.',
          ctaLabel: '+ Add Event',
          onCta: () => _openAddCalendarDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search calendar events by title, type, or date...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No academic calendar events found.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Event')),
                    DataColumn(label: Text('Type')),
                    DataColumn(label: Text('Start Date')),
                    DataColumn(label: Text('End Date')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filtered.map((e) {
                    final id = e['id'] as String;
                    final title = (e['title'] as String?) ?? '-';
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(Text((e['eventType'] as String?) ?? '-')),
                        DataCell(Text((e['startDate'] as String?) ?? '-')),
                        DataCell(Text((e['endDate'] as String?) ?? '-')),
                        DataCell(
                          adminStatusBadge((e['status'] as String?) ?? 'draft'),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () => _openAddCalendarDialog(
                                  context,
                                  existing: e,
                                ),
                                child: const Text('Edit'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB91C1C),
                                ),
                                onPressed: () => _confirmDeleteRecord(
                                  context: context,
                                  entityType: 'calendarEvent',
                                  recordId: id,
                                  displayLabel: title,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context) {
    final filtered = _query.isEmpty
        ? catalog.academicResults
        : catalog.academicResults.where((r) {
            final uid = r['studentUid'] as String?;
            final hay = [
              _studentPrimaryLabel(uid),
              _studentMatricLabel(uid),
              r['courseCode'],
              r['courseName'],
              r['semesterId'],
              r['grade'],
            ].whereType<String>().join(' ').toLowerCase();
            return hay.contains(_query);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Academic Results',
          subtitle: 'Review and publish semester grades and grade points.',
          ctaLabel: '+ Add Result',
          onCta: () => _openAddResultDialog(context),
        ),
        const SizedBox(height: 20),
        _searchBar('Search results by student name, matric no, or course...'),
        adminSurfaceCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No academic results found.'),
                )
              : adminFullWidthTable(
                  columns: const [
                    DataColumn(label: Text('Student')),
                    DataColumn(label: Text('Course')),
                    DataColumn(label: Text('Semester')),
                    DataColumn(label: Text('Grade')),
                    DataColumn(label: Text('GPA')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: filtered.map((r) {
                    final id = r['id'] as String;
                    final courseLabel =
                        (r['courseCode'] as String?) != null &&
                            (r['courseName'] as String?) != null
                        ? '${r['courseCode']} · ${r['courseName']}'
                        : (r['courseName'] as String?) ??
                              _courseReadableLabel(r['courseId'] as String?);
                    return DataRow(
                      cells: [
                        DataCell(_studentCell(r['studentUid'] as String?)),
                        DataCell(Text(courseLabel)),
                        DataCell(Text((r['semesterId'] as String?) ?? '-')),
                        DataCell(
                          Text(
                            (r['grade'] as String?) ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text('${r['gradePoint'] ?? '-'}')),
                        DataCell(
                          adminStatusBadge((r['status'] as String?) ?? 'draft'),
                        ),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () =>
                                    _openAddResultDialog(context, existing: r),
                                child: const Text('Edit'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB91C1C),
                                ),
                                onPressed: () => _confirmDeleteRecord(
                                  context: context,
                                  entityType: 'academicResult',
                                  recordId: id,
                                  displayLabel:
                                      '${_studentPrimaryLabel(r['studentUid'] as String?)} · $courseLabel',
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Future<void> _openAddLecturerDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final staffIdCtrl = TextEditingController();
    final pwCtrl = TextEditingController(text: 'DemoPassword123!');
    final deptCtrl = TextEditingController(text: 'Information Technology');
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: 'Add New Lecturer',
        subtitle:
            'Provision a faculty profile and login credentials for the Lecturer Portal.',
        icon: Icons.school_outlined,
        primaryLabel: 'Save Lecturer',
        onSubmit: () => Navigator.pop(ctx, true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminLabeledField(
              label: 'Full Name',
              requiredField: true,
              child: TextField(
                controller: nameCtrl,
                decoration: adminInputDecoration(
                  hintText: 'e.g. Dr. Amir Hassan',
                ),
              ),
            ),
            const SizedBox(height: 16),
            AdminModalRow(
              left: AdminLabeledField(
                label: 'Staff ID',
                requiredField: true,
                child: TextField(
                  controller: staffIdCtrl,
                  decoration: adminInputDecoration(hintText: 'e.g. UMC-L1021'),
                ),
              ),
              right: AdminLabeledField(
                label: 'Department',
                child: TextField(
                  controller: deptCtrl,
                  decoration: adminInputDecoration(
                    hintText: 'e.g. Information Technology',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AdminLabeledField(
              label: 'Initial Synthetic Password',
              requiredField: true,
              child: TextField(
                controller: pwCtrl,
                decoration: adminInputDecoration(
                  hintText: 'Minimum 6 characters',
                  helperText:
                      'Stored only in Firebase Authentication, never in Firestore.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await repository.createSyntheticLecturer({
        'displayName': nameCtrl.text.trim(),
        'staffId': staffIdCtrl.text.trim(),
        'department': deptCtrl.text.trim(),
        'password': pwCtrl.text,
      });
      await onRefresh();
    }
    nameCtrl.dispose();
    staffIdCtrl.dispose();
    pwCtrl.dispose();
    deptCtrl.dispose();
  }

  Future<void> _openAddCourseDialog(
    BuildContext context, {
    Map<String, dynamic>? existing,
  }) async {
    final isEdit = existing != null;
    final codeCtrl = TextEditingController(
      text: (existing?['courseCode'] as String?) ?? '',
    );
    final nameCtrl = TextEditingController(
      text: (existing?['courseName'] as String?) ?? '',
    );
    final creditsCtrl = TextEditingController(
      text: '${existing?['creditHours'] ?? 3}',
    );
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => AdminFormModal(
        title: isEdit ? 'Edit Course' : 'Add Course',
        subtitle:
            'Register or update a Diploma in Information Technology course.',
        icon: Icons.menu_book_outlined,
        primaryLabel: isEdit ? 'Save Changes' : 'Save Course',
        onSubmit: () => Navigator.pop(ctx, true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminModalRow(
              left: AdminLabeledField(
                label: 'Course Code',
                requiredField: true,
                child: TextField(
                  controller: codeCtrl,
                  decoration: adminInputDecoration(hintText: 'e.g. ITC2013'),
                ),
              ),
              right: AdminLabeledField(
                label: 'Credit Hours',
                requiredField: true,
                child: TextField(
                  controller: creditsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: adminInputDecoration(hintText: 'e.g. 3'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AdminLabeledField(
              label: 'Course Name',
              requiredField: true,
              child: TextField(
                controller: nameCtrl,
                decoration: adminInputDecoration(
                  hintText: 'e.g. Mobile Application Development',
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await repository.upsertCourse({
        if (existing?['id'] != null) 'courseId': existing!['id'],
        'courseCode': codeCtrl.text.trim(),
        'courseName': nameCtrl.text.trim(),
        'creditHours': int.tryParse(creditsCtrl.text.trim()) ?? 3,
      });
      await onRefresh();
    }
    codeCtrl.dispose();
    nameCtrl.dispose();
    creditsCtrl.dispose();
  }

  Future<void> _openAssignEnrollmentDialog(BuildContext context) async {
    if (students.isEmpty || catalog.offerings.isEmpty) return;
    var selectedStudent = students.first.uid;
    var selectedOffering = catalog.offerings.first['id'] as String;
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AdminFormModal(
          title: 'Assign Student Enrollment',
          subtitle:
              'Enroll a student into an active course offering and timetable group.',
          icon: Icons.assignment_outlined,
          primaryLabel: 'Assign Enrollment',
          onSubmit: () => Navigator.pop(ctx, true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminLabeledField(
                label: 'Student',
                requiredField: true,
                child: DropdownButtonFormField<String>(
                  initialValue: selectedStudent,
                  isExpanded: true,
                  decoration: adminInputDecoration(),
                  items: students
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.uid,
                          child: Text(
                            '${s.displayName} (${s.matricNumber ?? s.uid})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setLocal(() => selectedStudent = v ?? selectedStudent),
                ),
              ),
              const SizedBox(height: 16),
              AdminLabeledField(
                label: 'Course Offering',
                requiredField: true,
                child: DropdownButtonFormField<String>(
                  initialValue: selectedOffering,
                  isExpanded: true,
                  decoration: adminInputDecoration(),
                  items: catalog.offerings
                      .map(
                        (o) => DropdownMenuItem(
                          value: o['id'] as String,
                          child: Text(
                            _offeringReadableLabel(o['id'] as String),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setLocal(() => selectedOffering = v ?? selectedOffering),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await repository.assignStudentEnrollment({
        'studentUid': selectedStudent,
        'courseOfferingId': selectedOffering,
        'status': 'enrolled',
      });
      await onRefresh();
    }
  }

  Future<void> _openAddOfferingDialog(
    BuildContext context, {
    Map<String, dynamic>? existing,
  }) async {
    if (catalog.courses.isEmpty ||
        catalog.semesters.isEmpty ||
        lecturers.isEmpty) {
      return;
    }
    final isEdit = existing != null;
    final firstSlot =
        existing?['schedule'] is List && (existing!['schedule'] as List).isNotEmpty
        ? Map<String, dynamic>.from((existing['schedule'] as List).first as Map)
        : <String, dynamic>{};

    final validCourseIds = catalog.courses.map((c) => c['id'] as String).toSet();
    final validSemIds = catalog.semesters.map((s) => s['id'] as String).toSet();
    final validLecUids = lecturers.map((l) => l.uid).toSet();
    const validDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

    var courseId = validCourseIds.contains(existing?['courseId'])
        ? existing!['courseId'] as String
        : catalog.courses.first['id'] as String;
    var semesterId = validSemIds.contains(existing?['semesterId'])
        ? existing!['semesterId'] as String
        : catalog.semesters.first['id'] as String;
    var lecturerUid = validLecUids.contains(existing?['lecturerUid'])
        ? existing!['lecturerUid'] as String
        : lecturers.first.uid;
    var day = validDays.contains(firstSlot['scheduleDay'])
        ? firstSlot['scheduleDay'] as String
        : 'Tuesday';
    final groupCtrl = TextEditingController(
      text: (existing?['groupId'] as String?) ?? 'G01',
    );
    final startCtrl = TextEditingController(
      text: (firstSlot['startTime'] as String?) ?? '09:00',
    );
    final endCtrl = TextEditingController(
      text: (firstSlot['endTime'] as String?) ?? '11:00',
    );
    final venueCtrl = TextEditingController(
      text:
          (firstSlot['venue'] as String?) ??
          (existing?['venue'] as String?) ??
          'Makmal Komputer 2',
    );
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AdminFormModal(
          title: isEdit ? 'Edit Class Slot' : 'Add Class Slot',
          subtitle:
              'Schedule a recurring weekly lecture or lab slot for a course offering.',
          icon: Icons.calendar_today_outlined,
          primaryLabel: isEdit ? 'Save Changes' : 'Save Class Slot',
          maxWidth: 640,
          onSubmit: () => Navigator.pop(ctx, true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminLabeledField(
                label: 'Course',
                requiredField: true,
                child: DropdownButtonFormField<String>(
                  initialValue: courseId,
                  isExpanded: true,
                  decoration: adminInputDecoration(),
                  items: catalog.courses
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['id'] as String,
                          child: Text(
                            (c['courseName'] as String?) ?? c['id'] as String,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setLocal(() => courseId = v ?? courseId),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Semester',
                  requiredField: true,
                  child: DropdownButtonFormField<String>(
                    initialValue: semesterId,
                    isExpanded: true,
                    decoration: adminInputDecoration(),
                    items: catalog.semesters
                        .map(
                          (s) => DropdownMenuItem(
                            value: s['id'] as String,
                            child: Text(
                              (s['displayName'] as String?) ??
                                  s['id'] as String,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setLocal(() => semesterId = v ?? semesterId),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'Assigned Lecturer',
                  requiredField: true,
                  child: DropdownButtonFormField<String>(
                    initialValue: lecturerUid,
                    isExpanded: true,
                    decoration: adminInputDecoration(),
                    items: lecturers
                        .map(
                          (l) => DropdownMenuItem(
                            value: l.uid,
                            child: Text(
                              l.displayName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setLocal(() => lecturerUid = v ?? lecturerUid),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Day of Week',
                  requiredField: true,
                  child: DropdownButtonFormField<String>(
                    initialValue: day,
                    isExpanded: true,
                    decoration: adminInputDecoration(),
                    items: const [
                      'Monday',
                      'Tuesday',
                      'Wednesday',
                      'Thursday',
                      'Friday',
                    ]
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setLocal(() => day = v ?? day),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'Class Group',
                  requiredField: true,
                  child: TextField(
                    controller: groupCtrl,
                    decoration: adminInputDecoration(hintText: 'e.g. G01'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Start Time (HH:MM)',
                  requiredField: true,
                  child: TextField(
                    controller: startCtrl,
                    decoration: adminInputDecoration(hintText: '09:00'),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'End Time (HH:MM)',
                  requiredField: true,
                  child: TextField(
                    controller: endCtrl,
                    decoration: adminInputDecoration(hintText: '11:00'),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdminLabeledField(
                label: 'Venue / Lecture Hall',
                requiredField: true,
                child: TextField(
                  controller: venueCtrl,
                  decoration: adminInputDecoration(
                    hintText: 'e.g. Makmal Komputer 2',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      final response = await repository.upsertCourseOffering({
        if (existing?['id'] != null) 'offeringId': existing!['id'],
        'courseId': courseId,
        'semesterId': semesterId,
        'lecturerUid': lecturerUid,
        'groupId': groupCtrl.text.trim(),
        'schedule': [
          {
            'scheduleDay': day,
            'startTime': startCtrl.text.trim(),
            'endTime': endCtrl.text.trim(),
            'venue': venueCtrl.text.trim(),
          },
        ],
      });
      await onRefresh();
      final conflicts = response['conflicts'];
      if (conflicts is List && conflicts.isNotEmpty && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved slot with ${conflicts.length} detected venue or lecturer time overlap(s). Please review schedule.',
            ),
          ),
        );
      }
    }
    groupCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    venueCtrl.dispose();
  }

  Future<void> _openBulletinDialog(
    BuildContext context, {
    Map<String, dynamic>? existing,
  }) async {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(
      text: (existing?['title'] as String?) ?? '',
    );
    final authorCtrl = TextEditingController(
      text: (existing?['authorLabel'] as String?) ?? 'University Administration',
    );
    final bodyCtrl = TextEditingController(
      text: (existing?['body'] as String?) ?? '',
    );
    final eventDateCtrl = TextEditingController(
      text: (existing?['eventDate'] as String?) ?? '',
    );
    final eventTimeCtrl = TextEditingController(
      text: (existing?['eventTime'] as String?) ?? '',
    );
    final eventVenueCtrl = TextEditingController(
      text: (existing?['eventVenue'] as String?) ?? '',
    );
    final eventDeadlineCtrl = TextEditingController(
      text: (existing?['eventDeadline'] as String?) ?? '',
    );
    final externalUrlCtrl = TextEditingController(
      text: (existing?['attachmentUrl'] as String?) ?? '',
    );
    final externalNameCtrl = TextEditingController(
      text: (existing?['attachmentName'] as String?) ?? '',
    );

    const validCategories = [
      'university',
      'club',
      'academic',
      'examination',
      'general',
    ];
    final existingCat = (existing?['category'] as String?) ?? 'university';
    var category = validCategories.contains(existingCat)
        ? existingCat
        : 'university';
    var status = (existing?['status'] as String?) == 'draft'
        ? 'draft'
        : 'published';
    PickedWebFile? pickedFile;
    var removeExistingAttachment = false;
    String? pickError;

    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final existingAttachName = removeExistingAttachment
              ? null
              : (existing?['attachmentName'] as String?);
          return AdminFormModal(
            title: isEdit ? 'Edit Announcement' : 'New Announcement',
            subtitle:
                'Published announcements sync immediately to the Student app Events tab.',
            icon: Icons.campaign_outlined,
            primaryLabel: isEdit ? 'Save Changes' : 'Publish Announcement',
            maxWidth: 660,
            onSubmit: () => Navigator.pop(ctx, true),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdminLabeledField(
                  label: 'Announcement Title',
                  requiredField: true,
                  child: TextField(
                    controller: titleCtrl,
                    decoration: adminInputDecoration(
                      hintText: 'e.g. IT Club Flutter & Firebase Workshop',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AdminLabeledField(
                  label: 'Organizer / Department Label',
                  child: TextField(
                    controller: authorCtrl,
                    decoration: adminInputDecoration(
                      hintText: 'e.g. KELAB TEKNOLOGI MAKLUMAT USAS',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AdminLabeledField(
                  label: 'Announcement Content',
                  requiredField: true,
                  child: TextField(
                    controller: bodyCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: adminInputDecoration(
                      hintText: 'Write the announcement details for students...',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AdminModalRow(
                  left: AdminLabeledField(
                    label: 'Category',
                    child: DropdownButtonFormField<String>(
                      initialValue: category,
                      isExpanded: true,
                      decoration: adminInputDecoration(),
                      items: const [
                        DropdownMenuItem(
                          value: 'university',
                          child: Text('University Bulletin'),
                        ),
                        DropdownMenuItem(
                          value: 'club',
                          child: Text('Club Bulletin'),
                        ),
                        DropdownMenuItem(
                          value: 'academic',
                          child: Text('Academic'),
                        ),
                        DropdownMenuItem(
                          value: 'examination',
                          child: Text('Examination'),
                        ),
                        DropdownMenuItem(
                          value: 'general',
                          child: Text('General'),
                        ),
                      ],
                      onChanged: (v) =>
                          setLocal(() => category = v ?? category),
                    ),
                  ),
                  right: AdminLabeledField(
                    label: 'Publication Status',
                    child: DropdownButtonFormField<String>(
                      initialValue: status,
                      isExpanded: true,
                      decoration: adminInputDecoration(),
                      items: const [
                        DropdownMenuItem(
                          value: 'published',
                          child: Text('Published'),
                        ),
                        DropdownMenuItem(value: 'draft', child: Text('Draft')),
                      ],
                      onChanged: (v) => setLocal(() => status = v ?? status),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AdminFormSection(
                  title: 'Optional Event Details',
                  subtitle:
                      'Shown in the structured highlight card inside the Student app.',
                  icon: Icons.event_outlined,
                  child: Column(
                    children: [
                      AdminModalRow(
                        left: AdminLabeledField(
                          label: 'Date',
                          child: TextField(
                            controller: eventDateCtrl,
                            decoration: adminInputDecoration(
                              hintText: 'e.g. 19 October 2026',
                              fillColor: AppColors.white,
                            ),
                          ),
                        ),
                        right: AdminLabeledField(
                          label: 'Time',
                          child: TextField(
                            controller: eventTimeCtrl,
                            decoration: adminInputDecoration(
                              hintText: 'e.g. 9:00 AM - 1:00 PM',
                              fillColor: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AdminModalRow(
                        left: AdminLabeledField(
                          label: 'Venue',
                          child: TextField(
                            controller: eventVenueCtrl,
                            decoration: adminInputDecoration(
                              hintText: 'e.g. Makmal Komputer 1, USAS',
                              fillColor: AppColors.white,
                            ),
                          ),
                        ),
                        right: AdminLabeledField(
                          label: 'Closing Date / Deadline',
                          child: TextField(
                            controller: eventDeadlineCtrl,
                            decoration: adminInputDecoration(
                              hintText: 'e.g. 16 October 2026',
                              fillColor: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AdminFormSection(
                  title: 'Document Attachment (Optional)',
                  subtitle:
                      'Upload a PDF or image (max 700 KB) for inline preview in the Student app.',
                  icon: Icons.attach_file,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: kPortalInputBorder),
                        ),
                        child: Row(
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  final picked =
                                      await pickWebBulletinAttachment();
                                  if (picked != null) {
                                    setLocal(() {
                                      pickedFile = picked;
                                      removeExistingAttachment = false;
                                      pickError = null;
                                    });
                                  }
                                } on FormatException catch (e) {
                                  setLocal(() => pickError = e.message);
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: kPortalPrimaryBlue,
                                side: const BorderSide(
                                  color: Color(0xFFBFDBFE),
                                ),
                                backgroundColor: const Color(0xFFEFF6FF),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.upload_file, size: 16),
                              label: const Text('Choose PDF / Image'),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                pickedFile != null
                                    ? '${pickedFile!.fileName} (${(pickedFile!.byteLength / 1024).round()} KB)'
                                    : existingAttachName != null
                                        ? existingAttachName
                                        : 'No file attached yet',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: pickedFile != null ||
                                          existingAttachName != null
                                      ? AppColors.ink
                                      : AppColors.slate,
                                  fontWeight: pickedFile != null ||
                                          existingAttachName != null
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (pickedFile != null ||
                                existingAttachName != null)
                              IconButton(
                                tooltip: 'Remove attachment',
                                onPressed: () => setLocal(() {
                                  pickedFile = null;
                                  removeExistingAttachment = true;
                                  externalUrlCtrl.clear();
                                }),
                                icon: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (pickError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          pickError!,
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      AdminLabeledField(
                        label: 'Or External PDF / Image URL',
                        child: TextField(
                          controller: externalUrlCtrl,
                          decoration: adminInputDecoration(
                            hintText: 'https://example.edu.my/document.pdf',
                            fillColor: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (ok == true) {
      Map<String, dynamic>? attachmentPayload;
      if (pickedFile != null) {
        attachmentPayload = {
          'fileName': pickedFile!.fileName,
          'mimeType': pickedFile!.mimeType,
          'dataBase64': pickedFile!.dataBase64,
        };
      } else if (externalUrlCtrl.text.trim().isNotEmpty) {
        final url = externalUrlCtrl.text.trim();
        final isPdf = url.toLowerCase().contains('.pdf');
        attachmentPayload = {
          'fileName': externalNameCtrl.text.trim().isNotEmpty
              ? externalNameCtrl.text.trim()
              : (isPdf ? 'Attached Document.pdf' : 'Attached Image'),
          'mimeType': isPdf ? 'application/pdf' : 'image/jpeg',
          'externalUrl': url,
        };
      }

      await repository.upsertBulletin({
        if (existing?['id'] != null) 'bulletinId': existing!['id'],
        'title': titleCtrl.text.trim(),
        'authorLabel': authorCtrl.text.trim(),
        'body': bodyCtrl.text.trim(),
        'category': category,
        'audience': 'all_students',
        'status': status,
        'publishDate':
            (existing?['publishDate'] as String?) ??
            DateTime.now().toIso8601String().substring(0, 10),
        if (eventDateCtrl.text.trim().isNotEmpty)
          'eventDate': eventDateCtrl.text.trim(),
        if (eventTimeCtrl.text.trim().isNotEmpty)
          'eventTime': eventTimeCtrl.text.trim(),
        if (eventVenueCtrl.text.trim().isNotEmpty)
          'eventVenue': eventVenueCtrl.text.trim(),
        if (eventDeadlineCtrl.text.trim().isNotEmpty)
          'eventDeadline': eventDeadlineCtrl.text.trim(),
        if (attachmentPayload != null) 'attachment': attachmentPayload,
        if (removeExistingAttachment && attachmentPayload == null)
          'removeAttachment': true,
      });
      await onRefresh();
    }

    titleCtrl.dispose();
    authorCtrl.dispose();
    bodyCtrl.dispose();
    eventDateCtrl.dispose();
    eventTimeCtrl.dispose();
    eventVenueCtrl.dispose();
    eventDeadlineCtrl.dispose();
    externalUrlCtrl.dispose();
    externalNameCtrl.dispose();
  }

  Future<void> _openAddCalendarDialog(
    BuildContext context, {
    Map<String, dynamic>? existing,
  }) async {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(
      text: (existing?['title'] as String?) ?? '',
    );
    final startCtrl = TextEditingController(
      text: (existing?['startDate'] as String?) ?? '2027-01-04',
    );
    final endCtrl = TextEditingController(
      text: (existing?['endDate'] as String?) ?? '2027-01-15',
    );
    const validTypes = ['examination', 'break', 'public_holiday', 'registration'];
    var eventType = validTypes.contains(existing?['eventType'])
        ? existing!['eventType'] as String
        : 'examination';
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AdminFormModal(
          title: isEdit ? 'Edit Academic Event' : 'Add Academic Event',
          subtitle:
              'Add or update an examination window, semester break, or holiday.',
          icon: Icons.event_note_outlined,
          primaryLabel: isEdit ? 'Save Changes' : 'Save Event',
          onSubmit: () => Navigator.pop(ctx, true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminLabeledField(
                label: 'Event Title',
                requiredField: true,
                child: TextField(
                  controller: titleCtrl,
                  decoration: adminInputDecoration(
                    hintText: 'e.g. Final Examination Period',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdminLabeledField(
                label: 'Event Type',
                child: DropdownButtonFormField<String>(
                  initialValue: eventType,
                  isExpanded: true,
                  decoration: adminInputDecoration(),
                  items: const [
                    DropdownMenuItem(
                      value: 'examination',
                      child: Text('Examination'),
                    ),
                    DropdownMenuItem(
                      value: 'break',
                      child: Text('Semester Break'),
                    ),
                    DropdownMenuItem(
                      value: 'public_holiday',
                      child: Text('Public Holiday'),
                    ),
                    DropdownMenuItem(
                      value: 'registration',
                      child: Text('Registration'),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => eventType = v ?? eventType),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Start Date (YYYY-MM-DD)',
                  requiredField: true,
                  child: TextField(
                    controller: startCtrl,
                    decoration: adminInputDecoration(hintText: '2027-01-04'),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'End Date (YYYY-MM-DD)',
                  requiredField: true,
                  child: TextField(
                    controller: endCtrl,
                    decoration: adminInputDecoration(hintText: '2027-01-15'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await repository.upsertCalendarEvent({
        if (existing?['id'] != null) 'eventId': existing!['id'],
        'title': titleCtrl.text.trim(),
        'eventType': eventType,
        'startDate': startCtrl.text.trim(),
        'endDate': endCtrl.text.trim(),
        'academicSession': '2026/2027',
        'status': 'published',
      });
      await onRefresh();
    }
    titleCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
  }

  Future<void> _openAddResultDialog(
    BuildContext context, {
    Map<String, dynamic>? existing,
  }) async {
    if (students.isEmpty ||
        catalog.courses.isEmpty ||
        catalog.semesters.isEmpty) {
      return;
    }
    final isEdit = existing != null;
    final validStu = students.map((s) => s.uid).toSet();
    final validCourse = catalog.courses.map((c) => c['id'] as String).toSet();
    final validSem = catalog.semesters.map((s) => s['id'] as String).toSet();

    var studentUid = validStu.contains(existing?['studentUid'])
        ? existing!['studentUid'] as String
        : students.first.uid;
    var courseId = validCourse.contains(existing?['courseId'])
        ? existing!['courseId'] as String
        : catalog.courses.first['id'] as String;
    var semesterId = validSem.contains(existing?['semesterId'])
        ? existing!['semesterId'] as String
        : catalog.semesters.first['id'] as String;
    final gradeCtrl = TextEditingController(
      text: (existing?['grade'] as String?) ?? 'A',
    );
    final gpaCtrl = TextEditingController(
      text: existing?['gradePoint'] != null
          ? '${existing!['gradePoint']}'
          : '4.00',
    );
    final ok = await showAdminFormModal<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AdminFormModal(
          title: isEdit ? 'Edit Academic Result' : 'Record Academic Result',
          subtitle:
              'Publish or update an official course grade and grade point for a student.',
          icon: Icons.bar_chart_outlined,
          primaryLabel: isEdit ? 'Save Changes' : 'Publish Result',
          onSubmit: () => Navigator.pop(ctx, true),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminLabeledField(
                label: 'Student',
                requiredField: true,
                child: DropdownButtonFormField<String>(
                  initialValue: studentUid,
                  isExpanded: true,
                  decoration: adminInputDecoration(),
                  items: students
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.uid,
                          child: Text(
                            s.displayName,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setLocal(() => studentUid = v ?? studentUid),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Course',
                  requiredField: true,
                  child: DropdownButtonFormField<String>(
                    initialValue: courseId,
                    isExpanded: true,
                    decoration: adminInputDecoration(),
                    items: catalog.courses
                        .map(
                          (c) => DropdownMenuItem(
                            value: c['id'] as String,
                            child: Text(
                              (c['courseName'] as String?) ?? c['id'] as String,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setLocal(() => courseId = v ?? courseId),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'Semester',
                  requiredField: true,
                  child: DropdownButtonFormField<String>(
                    initialValue: semesterId,
                    isExpanded: true,
                    decoration: adminInputDecoration(),
                    items: catalog.semesters
                        .map(
                          (s) => DropdownMenuItem(
                            value: s['id'] as String,
                            child: Text(
                              (s['displayName'] as String?) ??
                                  s['id'] as String,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setLocal(() => semesterId = v ?? semesterId),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdminModalRow(
                left: AdminLabeledField(
                  label: 'Grade',
                  requiredField: true,
                  child: TextField(
                    controller: gradeCtrl,
                    decoration: adminInputDecoration(hintText: 'e.g. A, B+'),
                  ),
                ),
                right: AdminLabeledField(
                  label: 'Grade Point (0.00 - 4.00)',
                  requiredField: true,
                  child: TextField(
                    controller: gpaCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: adminInputDecoration(hintText: 'e.g. 4.00'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await repository.upsertAcademicResult({
        'studentUid': studentUid,
        'courseId': courseId,
        'semesterId': semesterId,
        'grade': gradeCtrl.text.trim(),
        'gradePoint': double.tryParse(gpaCtrl.text.trim()) ?? 4.0,
        'status': 'published',
      });
      await onRefresh();
    }
    gradeCtrl.dispose();
    gpaCtrl.dispose();
  }
}

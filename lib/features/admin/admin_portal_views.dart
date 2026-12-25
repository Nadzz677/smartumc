import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/media/web_file_picker.dart';
import 'admin_models.dart';
import 'admin_repository.dart';
import 'admin_student_views.dart';

/// Connected management tables + creation dialogs for the remaining Super Admin
/// sidebar modules (Lecturers, Academic Management, Course Registration,
/// Class Scheduling, Bulletins, Academic Calendar, Results, Support Tickets).
class AdminPortalSectionView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return switch (sectionIndex) {
      2 => _buildLecturers(context),
      3 => _buildCourses(context),
      4 => _buildEnrollments(context),
      5 => _buildResults(context),
      6 => _buildScheduling(context),
      7 => _buildBulletins(context),
      8 => _buildCalendar(context),
      9 => _buildTickets(context),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Lecturer Management',
          subtitle: 'Manage faculty profiles, department assignments, and teaching accounts.',
          ctaLabel: '+ Add New Lecturer',
          onCta: () => _openAddLecturerDialog(context),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: lecturers.isEmpty
              ? const Text('No lecturers found yet. Click "+ Add New Lecturer" to provision one.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Lecturer Name')),
                      DataColumn(label: Text('Staff ID')),
                      DataColumn(label: Text('Department')),
                      DataColumn(label: Text('Login Email')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: lecturers.map((l) {
                      return DataRow(
                        cells: [
                          DataCell(Text(l.displayName, style: const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(Text(l.staffId ?? '-')),
                          DataCell(Text(l.department ?? '-')),
                          DataCell(Text(l.email)),
                          DataCell(adminStatusBadge(l.status)),
                          DataCell(
                            TextButton(
                              onPressed: () async {
                                await repository.updateUserStatus(
                                  targetUid: l.uid,
                                  status: l.status == 'active' ? 'inactive' : 'active',
                                );
                                await onRefresh();
                              },
                              child: Text(l.status == 'active' ? 'Deactivate' : 'Activate'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCourses(BuildContext context) {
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
        adminSurfaceCard(
          child: catalog.courses.isEmpty
              ? const Text('No courses in catalogue yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Code')),
                      DataColumn(label: Text('Course Name')),
                      DataColumn(label: Text('Credits')),
                      DataColumn(label: Text('Programme')),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: catalog.courses.map((c) {
                      return DataRow(
                        cells: [
                          DataCell(Text((c['courseCode'] as String?) ?? 'Pending')),
                          DataCell(Text((c['courseName'] as String?) ?? c['id'] as String)),
                          DataCell(Text('${c['creditHours'] ?? '-'}')),
                          DataCell(Text((c['programme'] as String?) ?? 'DIT')),
                          DataCell(adminStatusBadge((c['status'] as String?) ?? 'active')),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEnrollments(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Course Registration',
          subtitle: 'Assign student course enrollments and review registration statuses.',
          ctaLabel: '+ New Enrollment',
          onCta: () => _openAssignEnrollmentDialog(context),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: catalog.enrollments.isEmpty
              ? const Text('No course enrollments found yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Student UID')),
                      DataColumn(label: Text('Offering')),
                      DataColumn(label: Text('Semester')),
                      DataColumn(label: Text('Group')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: catalog.enrollments.map((e) {
                      final status = (e['status'] as String?) ?? 'enrolled';
                      return DataRow(
                        cells: [
                          DataCell(Text((e['studentUid'] as String?) ?? '-')),
                          DataCell(Text((e['courseOfferingId'] as String?) ?? '-')),
                          DataCell(Text((e['semesterId'] as String?) ?? '-')),
                          DataCell(Text((e['groupId'] as String?) ?? '-')),
                          DataCell(adminStatusBadge(status)),
                          DataCell(
                            TextButton(
                              onPressed: () async {
                                await repository.updateEnrollmentStatus(
                                  enrollmentId: e['id'] as String,
                                  status: status == 'enrolled' ? 'dropped' : 'enrolled',
                                );
                                await onRefresh();
                              },
                              child: Text(status == 'enrolled' ? 'Drop' : 'Enroll'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildScheduling(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Class Scheduling',
          subtitle: 'Manage weekly timetables, lecture venues, and teaching slots.',
          ctaLabel: '+ Add Class Slot',
          onCta: () => _openAddOfferingDialog(context),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: catalog.offerings.isEmpty
              ? const Text('No class offerings scheduled yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Offering ID')),
                      DataColumn(label: Text('Course')),
                      DataColumn(label: Text('Group')),
                      DataColumn(label: Text('Venue')),
                      DataColumn(label: Text('Schedule')),
                    ],
                    rows: catalog.offerings.map((o) {
                      final sched = o['schedule'] is List && (o['schedule'] as List).isNotEmpty
                          ? Map<String, dynamic>.from((o['schedule'] as List).first as Map)
                          : <String, dynamic>{};
                      return DataRow(
                        cells: [
                          DataCell(Text(o['id'] as String)),
                          DataCell(Text((o['courseId'] as String?) ?? '-')),
                          DataCell(Text((o['groupId'] as String?) ?? '-')),
                          DataCell(Text((o['venue'] as String?) ?? '-')),
                          DataCell(
                            Text(
                              '${sched['scheduleDay'] ?? '-'} ${sched['startTime'] ?? ''}-${sched['endTime'] ?? ''}',
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildBulletins(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Bulletin Management',
          subtitle: 'Create and publish university or club announcements with optional PDF/image documents.',
          ctaLabel: '+ New Announcement',
          onCta: () => _openBulletinDialog(context),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: catalog.bulletins.isEmpty
              ? const Text('No announcements yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Title')),
                      DataColumn(label: Text('Organizer')),
                      DataColumn(label: Text('Category')),
                      DataColumn(label: Text('Attachment')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Publish Date')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: catalog.bulletins.map((b) {
                      final attachName = b['attachmentName'] as String?;
                      return DataRow(
                        cells: [
                          DataCell(Text((b['title'] as String?) ?? '-')),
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
                          DataCell(adminStatusBadge((b['status'] as String?) ?? 'draft')),
                          DataCell(Text((b['publishDate'] as String?) ?? '-')),
                          DataCell(
                            TextButton(
                              onPressed: () => _openBulletinDialog(context, existing: b),
                              child: const Text('Edit'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildCalendar(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          title: 'Academic Calendar',
          subtitle: 'Maintain semester dates, examination periods, and university holidays.',
          ctaLabel: '+ Add Event',
          onCta: () => _openAddCalendarDialog(context),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: catalog.calendarEvents.isEmpty
              ? const Text('No academic calendar events yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Event')),
                      DataColumn(label: Text('Type')),
                      DataColumn(label: Text('Start Date')),
                      DataColumn(label: Text('End Date')),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: catalog.calendarEvents.map((e) {
                      return DataRow(
                        cells: [
                          DataCell(Text((e['title'] as String?) ?? '-')),
                          DataCell(Text((e['eventType'] as String?) ?? '-')),
                          DataCell(Text((e['startDate'] as String?) ?? '-')),
                          DataCell(Text((e['endDate'] as String?) ?? '-')),
                          DataCell(adminStatusBadge((e['status'] as String?) ?? 'draft')),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildResults(BuildContext context) {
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
        adminSurfaceCard(
          child: catalog.academicResults.isEmpty
              ? const Text('No academic results recorded yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Student UID')),
                      DataColumn(label: Text('Course')),
                      DataColumn(label: Text('Semester')),
                      DataColumn(label: Text('Grade')),
                      DataColumn(label: Text('GPA')),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: catalog.academicResults.map((r) {
                      return DataRow(
                        cells: [
                          DataCell(Text((r['studentUid'] as String?) ?? '-')),
                          DataCell(Text((r['courseName'] as String?) ?? (r['courseId'] as String?) ?? '-')),
                          DataCell(Text((r['semesterId'] as String?) ?? '-')),
                          DataCell(Text((r['grade'] as String?) ?? '-')),
                          DataCell(Text('${r['gradePoint'] ?? '-'}')),
                          DataCell(adminStatusBadge((r['status'] as String?) ?? 'draft')),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildTickets(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Support & System Management',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Review and resolve student and staff technical support tickets.',
          style: TextStyle(color: AppColors.slate, fontSize: 14),
        ),
        const SizedBox(height: 20),
        adminSurfaceCard(
          child: catalog.supportTickets.isEmpty
              ? const Text('No support tickets submitted yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Ticket ID')),
                      DataColumn(label: Text('Subject')),
                      DataColumn(label: Text('Requester')),
                      DataColumn(label: Text('Category')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: catalog.supportTickets.map((t) {
                      final status = (t['status'] as String?) ?? 'open';
                      return DataRow(
                        cells: [
                          DataCell(Text((t['ticketCode'] as String?) ?? t['id'] as String)),
                          DataCell(Text((t['subject'] as String?) ?? '-')),
                          DataCell(Text((t['requesterName'] as String?) ?? '-')),
                          DataCell(Text((t['category'] as String?) ?? '-')),
                          DataCell(adminStatusBadge(status)),
                          DataCell(
                            TextButton(
                              onPressed: status == 'resolved'
                                  ? null
                                  : () async {
                                      await repository.updateSupportTicket({
                                        'ticketId': t['id'] as String,
                                        'status': 'resolved',
                                        'resolutionNote': 'Resolved by Super Admin.',
                                      });
                                      await onRefresh();
                                    },
                              child: const Text('Mark Resolved'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Lecturer'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
              const SizedBox(height: 10),
              TextField(controller: staffIdCtrl, decoration: const InputDecoration(labelText: 'Staff ID (e.g. UMC-L1021)')),
              const SizedBox(height: 10),
              TextField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department')),
              const SizedBox(height: 10),
              TextField(controller: pwCtrl, decoration: const InputDecoration(labelText: 'Initial Synthetic Password')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(style: adminPrimaryButtonStyle(), onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Lecturer')),
        ],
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

  Future<void> _openAddCourseDialog(BuildContext context) async {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final creditsCtrl = TextEditingController(text: '3');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Course'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: codeCtrl, decoration: const InputDecoration(labelText: 'Course Code (e.g. ITC2013)')),
              const SizedBox(height: 10),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Course Name')),
              const SizedBox(height: 10),
              TextField(controller: creditsCtrl, decoration: const InputDecoration(labelText: 'Credit Hours')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(style: adminPrimaryButtonStyle(), onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Course')),
        ],
      ),
    );
    if (ok == true) {
      await repository.upsertCourse({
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Assign Student Enrollment'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedStudent,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: students
                      .map((s) => DropdownMenuItem(value: s.uid, child: Text('${s.displayName} (${s.matricNumber ?? s.uid})')))
                      .toList(),
                  onChanged: (v) => setLocal(() => selectedStudent = v ?? selectedStudent),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedOffering,
                  decoration: const InputDecoration(labelText: 'Course Offering'),
                  items: catalog.offerings
                      .map((o) => DropdownMenuItem(value: o['id'] as String, child: Text(o['id'] as String)))
                      .toList(),
                  onChanged: (v) => setLocal(() => selectedOffering = v ?? selectedOffering),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(style: adminPrimaryButtonStyle(), onPressed: () => Navigator.pop(ctx, true), child: const Text('Assign')),
          ],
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

  Future<void> _openAddOfferingDialog(BuildContext context) async {
    if (catalog.courses.isEmpty || catalog.semesters.isEmpty || lecturers.isEmpty) return;
    var courseId = catalog.courses.first['id'] as String;
    var semesterId = catalog.semesters.first['id'] as String;
    var lecturerUid = lecturers.first.uid;
    var day = 'Tuesday';
    final groupCtrl = TextEditingController(text: 'G01');
    final startCtrl = TextEditingController(text: '09:00');
    final endCtrl = TextEditingController(text: '11:00');
    final venueCtrl = TextEditingController(text: 'Makmal Komputer 2');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Class Slot'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: courseId,
                    decoration: const InputDecoration(labelText: 'Course'),
                    items: catalog.courses.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text((c['courseName'] as String?) ?? c['id'] as String))).toList(),
                    onChanged: (v) => setLocal(() => courseId = v ?? courseId),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: semesterId,
                    decoration: const InputDecoration(labelText: 'Semester'),
                    items: catalog.semesters.map((s) => DropdownMenuItem(value: s['id'] as String, child: Text((s['displayName'] as String?) ?? s['id'] as String))).toList(),
                    onChanged: (v) => setLocal(() => semesterId = v ?? semesterId),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: lecturerUid,
                    decoration: const InputDecoration(labelText: 'Lecturer'),
                    items: lecturers.map((l) => DropdownMenuItem(value: l.uid, child: Text(l.displayName))).toList(),
                    onChanged: (v) => setLocal(() => lecturerUid = v ?? lecturerUid),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: day,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: (v) => setLocal(() => day = v ?? day),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: groupCtrl, decoration: const InputDecoration(labelText: 'Group (e.g. G01)')),
                  const SizedBox(height: 10),
                  TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Start Time (HH:MM)')),
                  const SizedBox(height: 10),
                  TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'End Time (HH:MM)')),
                  const SizedBox(height: 10),
                  TextField(controller: venueCtrl, decoration: const InputDecoration(labelText: 'Venue')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(style: adminPrimaryButtonStyle(), onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Slot')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await repository.upsertCourseOffering({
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

    const validCategories = ['university', 'club', 'academic', 'examination', 'general'];
    final existingCat = (existing?['category'] as String?) ?? 'university';
    var category = validCategories.contains(existingCat) ? existingCat : 'university';
    var status = (existing?['status'] as String?) == 'draft' ? 'draft' : 'published';
    PickedWebFile? pickedFile;
    var removeExistingAttachment = false;
    String? pickError;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final existingAttachName = removeExistingAttachment
              ? null
              : (existing?['attachmentName'] as String?);
          return AlertDialog(
            title: Text(isEdit ? 'Edit Announcement' : 'New Announcement'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: authorCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Organizer / Department Label',
                        hintText: 'e.g. KELAB TEKNOLOGI MAKLUMAT USAS',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bodyCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Announcement Content *',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: category,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Category'),
                            items: const [
                              DropdownMenuItem(value: 'university', child: Text('University Bulletin')),
                              DropdownMenuItem(value: 'club', child: Text('Club Bulletin')),
                              DropdownMenuItem(value: 'academic', child: Text('Academic')),
                              DropdownMenuItem(value: 'examination', child: Text('Examination')),
                              DropdownMenuItem(value: 'general', child: Text('General')),
                            ],
                            onChanged: (v) => setLocal(() => category = v ?? category),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: status,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Status'),
                            items: const [
                              DropdownMenuItem(value: 'published', child: Text('Published')),
                              DropdownMenuItem(value: 'draft', child: Text('Draft')),
                            ],
                            onChanged: (v) => setLocal(() => status = v ?? status),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Optional Event Details (shown in card info box)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: eventDateCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Date',
                              hintText: 'e.g. 19 October 2026',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: eventTimeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Time',
                              hintText: 'e.g. 9:00 AM - 1:00 PM',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: eventVenueCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Venue',
                              hintText: 'e.g. Makmal Komputer 1, USAS',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: eventDeadlineCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Closing Date / Deadline',
                              hintText: 'e.g. 16 October 2026',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Optional Document Attachment (PDF or Image, max 700 KB)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final picked = await pickWebBulletinAttachment();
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
                                icon: const Icon(Icons.attach_file, size: 16),
                                label: const Text('Attach PDF / Image'),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  pickedFile != null
                                      ? '${pickedFile!.fileName} (${(pickedFile!.byteLength / 1024).round()} KB)'
                                      : existingAttachName != null
                                          ? 'Current: $existingAttachName'
                                          : 'No file attached',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (pickedFile != null || existingAttachName != null)
                                IconButton(
                                  tooltip: 'Remove attachment',
                                  onPressed: () => setLocal(() {
                                    pickedFile = null;
                                    removeExistingAttachment = true;
                                    externalUrlCtrl.clear();
                                  }),
                                  icon: const Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                            ],
                          ),
                          if (pickError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              pickError!,
                              style: const TextStyle(
                                color: Color(0xFFB91C1C),
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          TextField(
                            controller: externalUrlCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Or paste external PDF / Image URL (optional)',
                              hintText: 'https://...',
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: adminPrimaryButtonStyle(),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(isEdit ? 'Save Changes' : 'Publish'),
              ),
            ],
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
        'publishDate': (existing?['publishDate'] as String?) ??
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

  Future<void> _openAddCalendarDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: '2027-01-04');
    final endCtrl = TextEditingController(text: '2027-01-15');
    var eventType = 'examination';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Academic Event'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Event Title')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: eventType,
                  decoration: const InputDecoration(labelText: 'Event Type'),
                  items: const [
                    DropdownMenuItem(value: 'examination', child: Text('Examination')),
                    DropdownMenuItem(value: 'break', child: Text('Semester Break')),
                    DropdownMenuItem(value: 'public_holiday', child: Text('Public Holiday')),
                    DropdownMenuItem(value: 'registration', child: Text('Registration')),
                  ],
                  onChanged: (v) => setLocal(() => eventType = v ?? eventType),
                ),
                const SizedBox(height: 10),
                TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Start Date (YYYY-MM-DD)')),
                const SizedBox(height: 10),
                TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'End Date (YYYY-MM-DD)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(style: adminPrimaryButtonStyle(), onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Event')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await repository.upsertCalendarEvent({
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

  Future<void> _openAddResultDialog(BuildContext context) async {
    if (students.isEmpty || catalog.courses.isEmpty || catalog.semesters.isEmpty) return;
    var studentUid = students.first.uid;
    var courseId = catalog.courses.first['id'] as String;
    var semesterId = catalog.semesters.first['id'] as String;
    final gradeCtrl = TextEditingController(text: 'A');
    final gpaCtrl = TextEditingController(text: '4.00');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Record Academic Result'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: studentUid,
                  decoration: const InputDecoration(labelText: 'Student'),
                  items: students.map((s) => DropdownMenuItem(value: s.uid, child: Text(s.displayName))).toList(),
                  onChanged: (v) => setLocal(() => studentUid = v ?? studentUid),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: courseId,
                  decoration: const InputDecoration(labelText: 'Course'),
                  items: catalog.courses.map((c) => DropdownMenuItem(value: c['id'] as String, child: Text((c['courseName'] as String?) ?? c['id'] as String))).toList(),
                  onChanged: (v) => setLocal(() => courseId = v ?? courseId),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: semesterId,
                  decoration: const InputDecoration(labelText: 'Semester'),
                  items: catalog.semesters.map((s) => DropdownMenuItem(value: s['id'] as String, child: Text((s['displayName'] as String?) ?? s['id'] as String))).toList(),
                  onChanged: (v) => setLocal(() => semesterId = v ?? semesterId),
                ),
                const SizedBox(height: 10),
                TextField(controller: gradeCtrl, decoration: const InputDecoration(labelText: 'Grade (e.g. A, B+)')),
                const SizedBox(height: 10),
                TextField(controller: gpaCtrl, decoration: const InputDecoration(labelText: 'Grade Point (0.00 - 4.00)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(style: adminPrimaryButtonStyle(), onPressed: () => Navigator.pop(ctx, true), child: const Text('Publish Result')),
          ],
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

import 'package:flutter/material.dart';

import '../../core/academics/academic_models.dart';
import '../../core/academics/academic_repository.dart';
import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_user.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/widgets/smart_umc_app_icon.dart';
import '../admin/admin_student_views.dart';
import 'lecturer_attendance_models.dart';
import 'lecturer_attendance_repository.dart';

/// Lecturer Web Attendance Dashboard matching PDF Page 5.
/// Dynamic 60s QR canvas rendering is wired in Stage 4C per lecturer sequence.
class LecturerWebApplication extends StatefulWidget {
  const LecturerWebApplication({
    required this.user,
    required this.authService,
    required this.academicRepository,
    this.attendanceRepository,
    super.key,
  });

  final AuthUser user;
  final AuthService authService;
  final AcademicRepository academicRepository;
  final LecturerAttendanceRepository? attendanceRepository;

  @override
  State<LecturerWebApplication> createState() => _LecturerWebApplicationState();
}

class _LecturerWebApplicationState extends State<LecturerWebApplication> {
  late final LecturerAttendanceRepository _attendanceRepo =
      widget.attendanceRepository ?? FirebaseLecturerAttendanceRepository();

  List<CourseOffering> _offerings = const [];
  CourseOffering? _selectedOffering;
  List<LecturerSessionSummary> _sessions = const [];
  LecturerSessionSummary? _selectedSession;
  LecturerSessionAttendanceDetail? _attendanceDetail;

  final _searchCtrl = TextEditingController();
  String _statusFilter = 'all';
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOfferings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.academicRepository.getLecturerOfferings();
      if (!mounted) return;
      final offerings = result.value ?? const <CourseOffering>[];
      setState(() {
        _offerings = offerings;
        _selectedOffering = offerings.isNotEmpty ? offerings.first : null;
        _loading = false;
      });
      if (_selectedOffering != null) {
        await _loadSessionsForOffering(_selectedOffering!.id);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load assigned course offerings: $e';
        _loading = false;
      });
    }
  }

  Future<void> _loadSessionsForOffering(String offeringId) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final sessions =
          await _attendanceRepo.listSessions(courseOfferingId: offeringId);
      if (!mounted) return;
      final active = sessions.isNotEmpty ? sessions.first : null;
      setState(() {
        _sessions = sessions;
        _selectedSession = active;
        _attendanceDetail = null;
        _busy = false;
      });
      if (active != null) {
        await _loadSessionRoster(active.sessionId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load attendance sessions: $e';
        _busy = false;
      });
    }
  }

  Future<void> _loadSessionRoster(String sessionId) async {
    setState(() => _busy = true);
    try {
      final detail = await _attendanceRepo.getSessionAttendance(sessionId);
      if (!mounted) return;
      setState(() {
        _attendanceDetail = detail;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load student roster: $e';
        _busy = false;
      });
    }
  }

  String _nextDateForWeekday(String weekdayName) {
    const days = {
      'Monday': DateTime.monday,
      'Tuesday': DateTime.tuesday,
      'Wednesday': DateTime.wednesday,
      'Thursday': DateTime.thursday,
      'Friday': DateTime.friday,
      'Saturday': DateTime.saturday,
      'Sunday': DateTime.sunday,
    };
    final target = days[weekdayName] ?? DateTime.tuesday;
    var date = DateTime.now();
    while (date.weekday != target) {
      date = date.add(const Duration(days: 1));
    }
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _createSessionDialog() async {
    final offering = _selectedOffering;
    if (offering == null || offering.schedule.isEmpty) return;
    var attendanceMode = 'physical';
    var qrMode = 'dynamic';
    var scheduleIndex = 0;
    final dateCtrl = TextEditingController(
      text: _nextDateForWeekday(offering.schedule.first.scheduleDay),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Create Attendance Session'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: scheduleIndex,
                  decoration: const InputDecoration(labelText: 'Weekly Class Slot'),
                  items: [
                    for (var i = 0; i < offering.schedule.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          '${offering.schedule[i].scheduleDay} · ${offering.schedule[i].startTime}-${offering.schedule[i].endTime} (${offering.schedule[i].venue})',
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    final idx = v ?? 0;
                    setLocal(() {
                      scheduleIndex = idx;
                      dateCtrl.text =
                          _nextDateForWeekday(offering.schedule[idx].scheduleDay);
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Class Date (YYYY-MM-DD, must match slot weekday)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: attendanceMode,
                  decoration: const InputDecoration(labelText: 'Attendance Mode'),
                  items: const [
                    DropdownMenuItem(value: 'physical', child: Text('Physical Class (GPS evidence)')),
                    DropdownMenuItem(value: 'online', child: Text('Online Class (No GPS required)')),
                  ],
                  onChanged: (v) => setLocal(() => attendanceMode = v ?? 'physical'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: qrMode,
                  decoration: const InputDecoration(labelText: 'QR Mode'),
                  items: const [
                    DropdownMenuItem(value: 'dynamic', child: Text('Dynamic (rotates every 60s)')),
                    DropdownMenuItem(value: 'static', child: Text('Static (valid while open)')),
                  ],
                  onChanged: (v) => setLocal(() => qrMode = v ?? 'dynamic'),
                ),
              ],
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
              child: const Text('Create Session'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      try {
        await _attendanceRepo.createSession(
          courseOfferingId: offering.id,
          attendanceMode: attendanceMode,
          qrMode: qrMode,
          classDate: dateCtrl.text.trim(),
          scheduleIndex: scheduleIndex,
        );
        await _loadSessionsForOffering(offering.id);
      } catch (e) {
        if (mounted) {
          setState(() => _error = 'Failed to create session: $e');
        }
      }
    }
    dateCtrl.dispose();
  }

  Future<void> _openSelectedSession() async {
    final s = _selectedSession;
    if (s == null) return;
    await _attendanceRepo.openSession(s.sessionId);
    if (_selectedOffering != null) {
      await _loadSessionsForOffering(_selectedOffering!.id);
    }
  }

  Future<void> _closeSelectedSession() async {
    final s = _selectedSession;
    if (s == null) return;
    await _attendanceRepo.closeSession(s.sessionId);
    if (_selectedOffering != null) {
      await _loadSessionsForOffering(_selectedOffering!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lecturerName = widget.user.displayName?.trim().isNotEmpty == true
        ? widget.user.displayName!
        : 'Lecturer';

    return Scaffold(
      key: const ValueKey('lecturer-web-app'),
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 28),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                const SmartUmcAppIcon(size: 36, borderRadius: 9),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Attendance',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Dashboard > Attendance',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.slate, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _loadOfferings,
                  icon: const Icon(Icons.refresh, size: 20),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        lecturerName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(
                        'Lecturer',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.slate, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  key: const ValueKey('lecturer-sign-out'),
                  onPressed: widget.authService.logout,
                  icon: const Icon(Icons.logout, size: 16),
                  label: const Text('Sign Out'),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: _buildBody(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(64),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_offerings.isEmpty) {
      return adminSurfaceCard(
        child: const Text(
          'No course offerings are assigned to your lecturer account yet. Contact Super Admin to schedule your classes.',
        ),
      );
    }

    final detail = _attendanceDetail;
    final total = detail?.students.length ?? 0;
    final verified = detail?.verifiedCount ?? 0;
    final unverified = detail?.unverifiedCount ?? 0;
    final noScan = detail?.noScanCount ?? 0;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredStudents = (detail?.students ?? const <LecturerRosterStudent>[])
        .where((s) {
          if (_statusFilter == 'green' && s.displayIndicator != 'green') return false;
          if (_statusFilter == 'yellow' && s.displayIndicator != 'yellow') return false;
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_error != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C))),
          ),
        ],
        adminSurfaceCard(
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 340,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedOffering?.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Assigned Course Offering',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    isDense: true,
                  ),
                  items: _offerings
                      .map(
                        (o) => DropdownMenuItem(
                          value: o.id,
                          child: Text(
                            '${o.schedule.isNotEmpty && o.schedule.first.courseCode != null ? o.schedule.first.courseCode : o.courseId} · ${o.schedule.isNotEmpty ? o.schedule.first.courseName : ''} (${o.groupId})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final next = _offerings.firstWhere((o) => o.id == id);
                    setState(() => _selectedOffering = next);
                    _loadSessionsForOffering(next.id);
                  },
                ),
              ),
              if (_sessions.isNotEmpty)
                SizedBox(
                  width: 300,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedSession?.sessionId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Attendance Session',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      isDense: true,
                    ),
                    items: _sessions
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.sessionId,
                            child: Text(
                              '${s.classDate} · ${s.startTime}-${s.endTime} (${s.status.toUpperCase()})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (sid) {
                      if (sid == null) return;
                      final next = _sessions.firstWhere((s) => s.sessionId == sid);
                      setState(() => _selectedSession = next);
                      _loadSessionRoster(next.sessionId);
                    },
                  ),
                ),
              FilledButton.icon(
                key: const ValueKey('lecturer-create-session-cta'),
                style: adminPrimaryButtonStyle(),
                onPressed: _busy ? null : _createSessionDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Create Session'),
              ),
              if (_selectedSession?.status == 'created')
                FilledButton(
                  style: adminPrimaryButtonStyle(),
                  onPressed: _busy ? null : _openSelectedSession,
                  child: const Text('Open Session'),
                ),
              if (_selectedSession?.status == 'open')
                OutlinedButton(
                  onPressed: _busy ? null : _closeSelectedSession,
                  child: const Text('Close Session'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (_selectedSession != null) ...[
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: 280,
                child: adminStatCard(
                  label: 'Location Verified (Green)',
                  value: '$verified',
                  subtitle: total > 0 ? '${((verified / total) * 100).round()}% of enrolled students' : '0% of enrolled students',
                  icon: Icons.verified_outlined,
                ),
              ),
              SizedBox(
                width: 280,
                child: adminStatCard(
                  label: 'Scanned Without Location (Yellow)',
                  value: '$unverified',
                  subtitle: total > 0 ? '${((unverified / total) * 100).round()}% of enrolled students' : '0% of enrolled students',
                  icon: Icons.warning_amber_outlined,
                ),
              ),
              SizedBox(
                width: 280,
                child: adminStatCard(
                  label: 'No Scan Recorded (Red)',
                  value: '$noScan',
                  subtitle: total > 0 ? '${((noScan / total) * 100).round()}% of enrolled students' : '0% of enrolled students',
                  icon: Icons.cancel_outlined,
                ),
              ),
              SizedBox(
                width: 280,
                child: adminStatCard(
                  label: 'Session Status',
                  value: _selectedSession!.status.toUpperCase(),
                  subtitle: '${_selectedSession!.attendanceMode} · ${_selectedSession!.qrMode} QR (Stage 4C live QR)',
                  icon: Icons.qr_code_2_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          adminSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Student Attendance List ($total students)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: 240,
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: InputDecoration(
                              hintText: 'Search name or matric...',
                              prefixIcon: const Icon(Icons.search, size: 18),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              isDense: true,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 170,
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
                              DropdownMenuItem(value: 'all', child: Text('All Status')),
                              DropdownMenuItem(value: 'green', child: Text('Location Verified')),
                              DropdownMenuItem(value: 'yellow', child: Text('Location Not Shared')),
                              DropdownMenuItem(value: 'red', child: Text('No Scan Recorded')),
                            ],
                            onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_busy)
                  const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
                else if (filteredStudents.isEmpty)
                  const Text('No students enrolled or matching your filter for this session.')
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('No.')),
                        DataColumn(label: Text('Student ID')),
                        DataColumn(label: Text('Name')),
                        DataColumn(label: Text('Scan Time')),
                        DataColumn(label: Text('Indicator')),
                        DataColumn(label: Text('Location Evidence')),
                      ],
                      rows: [
                        for (var i = 0; i < filteredStudents.length; i++)
                          _rosterRow(i + 1, filteredStudents[i]),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ] else
          adminSurfaceCard(
            child: const Text(
              'No attendance sessions created for this offering yet. Click "Create Session" above to start one.',
            ),
          ),
      ],
    );
  }

  DataRow _rosterRow(int index, LecturerRosterStudent student) {
    final indicator = student.displayIndicator;
    final (badgeBg, badgeFg, badgeText) = switch (indicator) {
      'green' => (const Color(0xFFECFDF5), const Color(0xFF15803D), 'Location Verified'),
      'yellow' => (const Color(0xFFFFFBEB), const Color(0xFFB45309), 'Scanned (No Location)'),
      'red' => (const Color(0xFFFEF2F2), const Color(0xFFB91C1C), 'No Scan Recorded'),
      _ => (const Color(0xFFF1F5F9), const Color(0xFF475569), student.attendanceSubmissionStatus),
    };

    final loc = student.locationEvidence;
    final locText = loc != null && loc['latitude'] != null && loc['longitude'] != null
        ? '${(loc['latitude'] as num).toStringAsFixed(4)}, ${(loc['longitude'] as num).toStringAsFixed(4)}'
        : (loc?['status'] as String?) ?? '-';

    return DataRow(
      cells: [
        DataCell(Text('$index')),
        DataCell(Text(student.matricNumber.toUpperCase())),
        DataCell(Text(student.displayName, style: const TextStyle(fontWeight: FontWeight.w600))),
        DataCell(Text(student.scanAt ?? '-')),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badgeText,
              style: TextStyle(color: badgeFg, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        DataCell(Text(locText)),
      ],
    );
  }
}

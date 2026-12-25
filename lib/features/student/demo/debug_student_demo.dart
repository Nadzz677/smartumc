import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/academics/academic_models.dart';
import '../../../core/academics/academic_repository.dart';
import '../../../core/authentication/auth_repository.dart';
import '../../../core/authentication/auth_service.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/authentication/auth_user.dart';
import '../../../core/constants/user_role.dart';
import '../attendance/attendance_repository.dart';
import '../attendance/qr_attendance_models.dart';
import '../portal/student_portal_repository.dart';

const debugDemoStudentUser = AuthUser(
  uid: 'debug-demo-student',
  role: UserRole.student,
  displayName: 'Demo Student',
  email: 'dit2026001@student.smartumc.invalid',
  matricNumber: 'dit2026001',
);

class _DebugDemoAuthRepository implements AuthRepository {
  _DebugDemoAuthRepository({required this.onExitDemo});

  final VoidCallback onExitDemo;

  @override
  Stream<AuthState> get authStateChanges =>
      const Stream<AuthState>.empty();

  @override
  Future<AuthUser?> getCurrentUser() async => debugDemoStudentUser;

  @override
  Future<AuthUser> signInWithMatricNumber({
    required String matricNumber,
    required String password,
  }) async => debugDemoStudentUser;

  @override
  Future<AuthUser> signInWithStaffCredentials({
    required String email,
    required String password,
  }) async => debugDemoStudentUser;

  @override
  Future<void> signOut() async => onExitDemo();
}

/// Debug-only [AuthService] that exits back to the login screen on logout.
class DebugDemoAuthService extends AuthService {
  DebugDemoAuthService({required VoidCallback onExitDemo})
    : super(repository: _DebugDemoAuthRepository(onExitDemo: onExitDemo));
}

/// Synthetic in-memory timetable and academic data for debug UI preview only.
class DebugDemoAcademicRepository implements AcademicRepository {
  DebugDemoAcademicRepository({DateTime Function()? nowProvider})
    : _nowProvider = nowProvider ?? DateTime.now;

  final DateTime Function() _nowProvider;

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static String _hhMm(int totalMinutes) {
    final clamped = totalMinutes.clamp(0, 23 * 60 + 59);
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Future<AcademicLoadState<List<AcademicSemester>>>
  getStudentSemesters() async {
    return const AcademicLoadState.data([
      AcademicSemester(
        id: 'sem-2026-1',
        academicSession: '2026/2027',
        semesterNumber: 1,
        displayName: 'Semester 1 2026/2027 (Demo)',
        status: 'pending_official_dates',
      ),
    ]);
  }

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getStudentOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.empty([]);

  @override
  Future<AcademicLoadState<List<TimetableEntry>>> getStudentTimetable({
    String? semesterId,
  }) async {
    final now = _nowProvider();
    final todayName = _weekdays[now.weekday - 1];
    final nextDayName = _weekdays[now.weekday % 7];
    final nowMin = now.hour * 60 + now.minute;

    // Anchor one synthetic class around the current time so Home previews
    // IN PROGRESS + UP NEXT cleanly during debug runs.
    final ongoingStart = (nowMin - 30).clamp(7 * 60, 20 * 60);
    final ongoingEnd = (ongoingStart + 120).clamp(ongoingStart + 60, 22 * 60);
    final upcomingStart = (ongoingEnd + 60).clamp(9 * 60, 21 * 60 + 30);
    final upcomingEnd = (upcomingStart + 90).clamp(
      upcomingStart + 45,
      23 * 60 + 30,
    );

    return AcademicLoadState.data([
      TimetableEntry(
        scheduleType: 'recurring_weekly',
        scheduleDay: todayName,
        startTime: _hhMm(ongoingStart),
        endTime: _hhMm(ongoingEnd),
        courseName: 'Database Systems',
        courseCode: 'DIT 2033',
        groupId: 'DIT 2A',
        venue: 'Lab B2',
        lecturerUid: 'demo-lecturer',
      ),
      if (upcomingStart > ongoingEnd)
        TimetableEntry(
          scheduleType: 'recurring_weekly',
          scheduleDay: todayName,
          startTime: _hhMm(upcomingStart),
          endTime: _hhMm(upcomingEnd),
          courseName: 'Web Development',
          courseCode: 'KOM4263',
          groupId: 'DIT 2A',
          venue: 'Room A-04',
          lecturerUid: 'demo-lecturer',
        ),
      TimetableEntry(
        scheduleType: 'recurring_weekly',
        scheduleDay: nextDayName,
        startTime: '09:00',
        endTime: '11:00',
        courseName: 'Advanced English II',
        courseCode: 'BBA1152',
        groupId: 'DIT 2A',
        venue: 'Lecture Hall 2',
        lecturerUid: 'demo-lecturer',
      ),
    ]);
  }

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getLecturerOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.empty([]);
}

/// Debug-only attendance repository that validates QR structure locally.
class DebugDemoAttendanceRepository implements AttendanceRepository {
  @override
  Future<StudentAttendanceHistoryResult> getStudentAttendanceHistory({
    String? semesterId,
  }) async => const StudentAttendanceHistoryResult.empty();

  @override
  Future<AttendanceSubmissionResult> submitQrAttendance({
    required String rawQrToken,
    PhysicalLocationEvidence? locationEvidence,
  }) async {
    final parsed = ParsedQrToken.parse(rawQrToken);
    return AttendanceSubmissionResult(
      sessionId: parsed.sessionId,
      submissionStatus: 'submitted',
      locationEvidenceStatus:
          locationEvidence?.status.wireValue ?? 'not_required',
    );
  }
}

/// Debug-only offline student portal repository so Debug Student Demo stays
/// functional without Firebase.
class DebugDemoStudentPortalRepository extends EmptyStudentPortalRepository {
  const DebugDemoStudentPortalRepository();
}

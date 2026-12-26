import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/academics/academic_models.dart';
import 'package:smartumc/core/academics/academic_repository.dart';
import 'package:smartumc/core/authentication/auth_repository.dart';
import 'package:smartumc/core/authentication/auth_service.dart';
import 'package:smartumc/core/authentication/auth_state.dart';
import 'package:smartumc/core/authentication/auth_user.dart';
import 'package:smartumc/core/constants/user_role.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/admin/admin_models.dart';
import 'package:smartumc/features/admin/admin_repository.dart';
import 'package:smartumc/features/admin/super_admin_web_application.dart';
import 'package:smartumc/features/authentication/web_portal_login_screen.dart';
import 'package:smartumc/features/lecturer/lecturer_attendance_models.dart';
import 'package:smartumc/features/lecturer/lecturer_attendance_repository.dart';
import 'package:smartumc/features/lecturer/lecturer_web_application.dart';

class _StubAuthRepo implements AuthRepository {
  String? lastStaffEmail;

  @override
  Stream<AuthState> get authStateChanges => const Stream.empty();

  @override
  Future<AuthUser?> getCurrentUser() async => null;

  @override
  Future<AuthUser> signInWithMatricNumber({
    required String matricNumber,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<AuthUser> signInWithStaffCredentials({
    required String email,
    required String password,
  }) async {
    lastStaffEmail = email;
    return const AuthUser(uid: 'lec-1', role: UserRole.lecturer);
  }

  @override
  Future<void> signOut() async {}
}

class _StubAdminRepo implements AdminRepository {
  @override
  Future<AdminDashboardOverview> getDashboardOverview() async =>
      const AdminDashboardOverview(
        totalStudents: 2,
        activeStudents: 2,
        totalLecturers: 1,
        activeLecturers: 1,
        activeCourses: 5,
        totalOfferings: 12,
        openSupportTickets: 1,
        currentSemester: AdminSemesterSummary(
          semesterId: 'DIT-2026-2027-S1',
          displayName: 'DIT Representative Semester 1 (2026/2027)',
          academicSession: '2026/2027',
        ),
        recentStudents: [
          AdminUserRecord(
            uid: 'stu-1',
            role: 'student',
            status: 'active',
            displayName: 'Aina Sofea',
            email: 'dit2026001@students.smartumc.invalid',
            matricNumber: 'dit2026001',
          ),
        ],
      );

  @override
  Future<AdminUserListResult> listUsers({
    required String role,
    String? search,
    String? status,
  }) async => AdminUserListResult(
    users: role == 'student'
        ? const [
            AdminUserRecord(
              uid: 'stu-1',
              role: 'student',
              status: 'active',
              displayName: 'Aina Sofea',
              email: 'dit2026001@students.smartumc.invalid',
              matricNumber: 'dit2026001',
            ),
          ]
        : const [],
    total: role == 'student' ? 1 : 0,
    active: role == 'student' ? 1 : 0,
    inactive: 0,
  );

  @override
  Future<AdminPortalCatalog> loadPortalCatalog() async =>
      const AdminPortalCatalog(
        semesters: [
          {'id': 'DIT-2026-2027-S1', 'displayName': 'Semester 1 (2026/2027)'},
        ],
        courses: [
          {
            'id': 'ITC1013',
            'courseCode': 'ITC1013',
            'courseName': 'Programming Fundamentals',
            'creditHours': 3,
          },
        ],
        offerings: [
          {
            'id': 'off-itc1013-g01',
            'courseId': 'ITC1013',
            'semesterId': 'DIT-2026-2027-S1',
            'groupId': 'G01',
            'lecturerUid': 'lec-1',
            'lecturerName': 'Dr. Amir Hassan',
          },
        ],
        enrollments: [
          {
            'id': 'off-itc1013-g01_stu-1',
            'studentUid': 'stu-1',
            'courseOfferingId': 'off-itc1013-g01',
            'semesterId': 'DIT-2026-2027-S1',
            'groupId': 'G01',
            'status': 'enrolled',
          },
        ],
        bulletins: [],
        calendarEvents: [],
        academicResults: [],
        supportTickets: [],
      );

  @override
  Future<AdminStudentProfileDetail> getStudentProfile(String studentUid) async =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> createSyntheticStudent(Map<String, dynamic> payload) async =>
      {'uid': 'stu-new', ...payload};

  @override
  Future<AdminUserRecord> updateStudentProfile(Map<String, dynamic> payload) async =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> createSyntheticLecturer(Map<String, dynamic> payload) async =>
      {'uid': 'lec-new'};

  @override
  Future<Map<String, dynamic>> createSyntheticAdmin(Map<String, dynamic> payload) async =>
      {'uid': 'adm-new'};

  @override
  Future<void> resetAdminPassword({required String targetUid, required String newPassword}) async {}

  @override
  Future<void> resetUserPassword({required String targetUid, required String newPassword}) async {}

  @override
  Future<void> deleteAdminAccount(String targetUid) async {}

  @override
  Future<void> deletePortalRecord({required String entityType, required String recordId}) async {}

  @override
  Future<List<Map<String, dynamic>>> listAuditLogs() async => const [];

  @override
  Future<void> updateUserStatus({required String targetUid, required String status}) async {}

  @override
  Future<Map<String, dynamic>> upsertCourse(Map<String, dynamic> payload) async => {};

  @override
  Future<Map<String, dynamic>> upsertCourseOffering(Map<String, dynamic> payload) async => {};

  @override
  Future<Map<String, dynamic>> assignStudentEnrollment(Map<String, dynamic> payload) async => {};

  @override
  Future<void> updateEnrollmentStatus({required String enrollmentId, required String status}) async {}

  @override
  Future<Map<String, dynamic>> upsertBulletin(Map<String, dynamic> payload) async => {};

  @override
  Future<Map<String, dynamic>> upsertCalendarEvent(Map<String, dynamic> payload) async => {};

  @override
  Future<Map<String, dynamic>> upsertAcademicResult(Map<String, dynamic> payload) async => {};

  @override
  Future<void> updateSupportTicket(Map<String, dynamic> payload) async {}
}

class _StubLecturerAcademicRepo implements AcademicRepository {
  @override
  Future<AcademicLoadState<List<CourseOffering>>> getLecturerOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.data([
    CourseOffering(
      id: 'off-1',
      courseId: 'KOM4263',
      semesterId: 'DIT-2026-2027-S1',
      lecturerUid: 'lec-1',
      groupId: 'G01',
      status: 'representative_synthetic',
      schedule: [
        TimetableEntry(
          scheduleType: 'recurring_weekly',
          scheduleDay: 'Tuesday',
          startTime: '09:00',
          endTime: '11:00',
          courseName: 'Pengaturcaraan Web',
          courseCode: 'KOM4263',
          groupId: 'G01',
          venue: 'Makmal Komputer 2',
          lecturerUid: 'lec-1',
        ),
      ],
    ),
  ]);

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getStudentOfferings({String? semesterId}) async =>
      const AcademicLoadState.empty([]);

  @override
  Future<AcademicLoadState<List<AcademicSemester>>> getStudentSemesters() async =>
      const AcademicLoadState.empty([]);

  @override
  Future<AcademicLoadState<List<TimetableEntry>>> getStudentTimetable({String? semesterId}) async =>
      const AcademicLoadState.empty([]);
}

class _StubLecturerAttendanceRepo implements LecturerAttendanceRepository {
  String sessionStatus = 'open';
  bool studentAttended = true;
  bool closeCalled = false;
  (String, String, bool)? lastOverride;

  @override
  Future<List<LecturerSessionSummary>> listSessions({String? courseOfferingId}) async =>
      [
        LecturerSessionSummary(
          sessionId: 'sess-1',
          courseOfferingId: 'off-1',
          semesterId: 'DIT-2026-2027-S1',
          attendanceMode: 'physical',
          qrMode: 'dynamic',
          status: sessionStatus,
          classDate: '2026-10-13',
          scheduleDay: 'Tuesday',
          startTime: '09:00',
          endTime: '11:00',
          venue: 'Makmal Komputer 2',
          groupId: 'G01',
        ),
      ];

  @override
  Future<LecturerSessionAttendanceDetail> getSessionAttendance(String sessionId) async =>
      LecturerSessionAttendanceDetail(
        sessionId: 'sess-1',
        status: sessionStatus,
        attendanceMode: 'physical',
        students: [
          LecturerRosterStudent(
            studentUid: 'stu-1',
            displayName: 'Aina Sofea',
            matricNumber: 'dit2026001',
            attendanceSubmissionStatus: studentAttended ? 'submitted' : 'not_submitted',
            displayIndicator: studentAttended ? 'green' : 'red',
            scanAt: studentAttended ? '2026-10-13T09:02:00Z' : null,
            lecturerJudgementStatus: studentAttended ? 'pending' : 'marked_absent',
          ),
        ],
      );

  @override
  Future<List<LecturerOfferingStudent>> getOfferingStudents(
    String courseOfferingId,
  ) async => const [
    LecturerOfferingStudent(
      studentUid: 'stu-1',
      displayName: 'Aina Sofea',
      matricNumber: 'dit2026001',
      contactEmail: 'aina@example.com',
      programme: 'Diploma in Information Technology',
    ),
  ];

  @override
  Future<void> setStudentAttendance({
    required String sessionId,
    required String studentUid,
    required bool attended,
    String? note,
  }) async {
    lastOverride = (sessionId, studentUid, attended);
    studentAttended = attended;
  }

  @override
  Future<String> createSession({
    required String courseOfferingId,
    required String attendanceMode,
    required String qrMode,
    required String classDate,
    required int scheduleIndex,
  }) async => 'sess-2';

  @override
  Future<void> openSession(String sessionId) async {
    sessionStatus = 'open';
  }

  @override
  Future<void> closeSession(String sessionId) async {
    closeCalled = true;
    sessionStatus = 'closed';
  }

  @override
  Future<LecturerQrTokenResult> getAttendanceQr(String sessionId) async =>
      const LecturerQrTokenResult(sessionId: 'sess-1', mode: 'dynamic', token: 'tok');
}

void main() {
  testWidgets('WebPortalLoginScreen toggles Super Admin / Lecturer and resolves Staff ID alias', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _StubAuthRepo();
    final authService = AuthService(repository: authRepo);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: WebPortalLoginScreen(authService: authService),
      ),
    );

    expect(find.text('Welcome to Academic Portal'), findsOneWidget);
    expect(find.text('ADMINISTRATION PORTAL'), findsNothing);
    expect(find.text('Sign In as Admin'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('portal-role-lecturer')));
    await tester.pump();
    expect(find.text('Sign In as Lecturer'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('portal-identifier-field')), 'L001');
    await tester.enterText(find.byKey(const ValueKey('portal-password-field')), 'DemoPassword123!');
    await tester.tap(find.byKey(const ValueKey('portal-sign-in-button')));
    await tester.pumpAndSettle();

    expect(authRepo.lastStaffEmail, 'l001@staff.smartumc.invalid');
  });

  testWidgets('SuperAdminWebApplication renders live counts and Student Management', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = AuthService(repository: _StubAuthRepo());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SuperAdminWebApplication(
          user: const AuthUser(uid: 'admin-1', role: UserRole.superAdmin, displayName: 'Administrator'),
          authService: authService,
          repository: _StubAdminRepo(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back, Administrator'), findsOneWidget);
    expect(find.text('Aina Sofea'), findsOneWidget);
    expect(find.text('Support & System Management'), findsNothing);
    expect(find.text('OVERVIEW'), findsOneWidget);
    expect(find.text('PEOPLE & ACADEMICS'), findsOneWidget);
    expect(find.text('CAMPUS & GOVERNANCE'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('admin-sign-out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('portal-confirm-sign-out')), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('admin-nav-1')));
    await tester.pumpAndSettle();
    expect(find.text('Student Management'), findsWidgets);
    expect(find.byKey(const ValueKey('admin-add-student-cta')), findsOneWidget);

    // Course Registration resolves studentUid and courseOfferingId to readable names
    await tester.tap(find.byKey(const ValueKey('admin-nav-4')));
    await tester.pumpAndSettle();
    expect(find.text('Aina Sofea'), findsOneWidget);
    expect(find.text('DIT2026001'), findsOneWidget);
    expect(
      find.text('ITC1013 · Programming Fundamentals (G01)'),
      findsOneWidget,
    );
  });

  testWidgets('LecturerWebApplication renders Figma sidebar, Overview, Attendance, QR Details, and Profile', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = AuthService(repository: _StubAuthRepo());
    final attendanceRepo = _StubLecturerAttendanceRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LecturerWebApplication(
          user: const AuthUser(
            uid: 'lec-1',
            role: UserRole.lecturer,
            displayName: 'Dr. Amir Hassan',
            email: 'lecturer.demo@staff.smartumc.invalid',
          ),
          authService: authService,
          academicRepository: _StubLecturerAcademicRepo(),
          attendanceRepository: attendanceRepo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Overview screen
    expect(find.text('Dashboard Overview'), findsWidgets);
    expect(find.text('My Courses & Classes'), findsOneWidget);
    expect(find.text('Recent Attendance Sessions'), findsOneWidget);
    expect(find.text('Dr. Amir Hassan'), findsWidgets);

    // Attendance screen
    await tester.tap(find.byKey(const ValueKey('lecturer-nav-1')));
    await tester.pumpAndSettle();
    expect(find.text('Student Attendance List (1 students)'), findsOneWidget);
    expect(find.text('Aina Sofea'), findsOneWidget);
    expect(find.text('Location Verified'), findsWidgets);
    expect(find.text('Create Session'), findsNothing);

    // Student Roster screen (full subject list + manual attendance toggle)
    await tester.tap(find.byKey(const ValueKey('lecturer-nav-2')));
    await tester.pumpAndSettle();
    expect(find.text('Subject Student Roster (1)'), findsOneWidget);
    expect(find.text('New Session'), findsNothing);
    expect(find.text('Create Session'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('roster-absent-stu-1')));
    await tester.pumpAndSettle();
    expect(attendanceRepo.lastOverride, ('sess-1', 'stu-1', false));

    // My Courses screen keeps session creation button
    await tester.tap(find.byKey(const ValueKey('lecturer-nav-3')));
    await tester.pumpAndSettle();
    expect(find.text('Start QR'), findsWidgets);

    // QR Session Details screen (enlarged QR + Close Session Early)
    await tester.tap(find.byKey(const ValueKey('lecturer-nav-4')));
    await tester.pumpAndSettle();
    expect(find.text('QR Attendance Code'), findsOneWidget);
    expect(find.text('QR Preview'), findsOneWidget);
    final qrBox = tester.getSize(
      find.byKey(const ValueKey('qr-details-large-frame')),
    );
    expect(qrBox.width, greaterThanOrEqualTo(400));

    await tester.tap(find.byKey(const ValueKey('qr-card-close-session-btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Close Session'));
    await tester.pumpAndSettle();
    expect(attendanceRepo.closeCalled, isTrue);
    expect(find.byKey(const ValueKey('qr-session-empty-state')), findsOneWidget);
    expect(find.byKey(const ValueKey('qr-details-large-frame')), findsNothing);
    expect(find.text('Start New QR Session'), findsNothing);

    // Class Schedule screen
    await tester.tap(find.byKey(const ValueKey('lecturer-nav-5')));
    await tester.pumpAndSettle();
    expect(find.text('Tuesday'), findsOneWidget);

    // My Profile screen (cleaned up defaults, Staff ID instead of raw Account UID)
    await tester.tap(find.byKey(const ValueKey('lecturer-nav-6')));
    await tester.pumpAndSettle();
    expect(find.text('Attendance Session Defaults'), findsOneWidget);
    expect(find.text('Staff ID'), findsOneWidget);
    expect(find.text('Account UID'), findsNothing);
    expect(
      find.text('Email notifications for unverified scans'),
      findsNothing,
    );
    expect(find.text('Teaching Load & Subjects'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/academics/academic_models.dart';
import 'package:smartumc/core/academics/academic_repository.dart';
import 'package:smartumc/core/authentication/auth_user.dart';
import 'package:smartumc/core/constants/user_role.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/home/student_home_screen.dart';

class _FakeAcademicRepository implements AcademicRepository {
  AcademicLoadState<List<TimetableEntry>> timetableState =
      const AcademicLoadState.empty([]);

  @override
  Future<AcademicLoadState<List<AcademicSemester>>>
  getStudentSemesters() async => const AcademicLoadState.empty([]);

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getStudentOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.empty([]);

  @override
  Future<AcademicLoadState<List<TimetableEntry>>> getStudentTimetable({
    String? semesterId,
  }) async => timetableState;

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getLecturerOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.empty([]);
}

void main() {
  const student = AuthUser(
    uid: 'synthetic-student',
    role: UserRole.student,
    displayName: 'Synthetic Student',
    matricNumber: 'dit2026001',
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    required AcademicRepository repository,
    required DateTime now,
    VoidCallback? onOpenTimetable,
    PortalUrlLauncher? portalLauncher,
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StudentHomeScreen(
          user: student,
          repository: repository,
          onOpenTimetable: onOpenTimetable ?? () {},
          nowProvider: () => now,
          portalLauncher: portalLauncher ?? (_) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders Figma home layout with IN PROGRESS and UP NEXT classes', (
    tester,
  ) async {
    final repo = _FakeAcademicRepository()
      ..timetableState = AcademicLoadState.data([
        const TimetableEntry(
          scheduleType: 'recurring_weekly',
          scheduleDay: 'Monday',
          startTime: '09:00',
          endTime: '11:00',
          courseName: 'Database Systems',
          courseCode: 'DIT 2033',
          groupId: 'DIT 2A',
          venue: 'Lab B2',
          lecturerUid: 'synthetic-lecturer',
        ),
        const TimetableEntry(
          scheduleType: 'recurring_weekly',
          scheduleDay: 'Monday',
          startTime: '14:00',
          endTime: '16:00',
          courseName: 'Web Development',
          courseCode: 'DIT 2053',
          groupId: 'DIT 2A',
          venue: 'Room A-04',
          lecturerUid: 'synthetic-lecturer',
        ),
      ]);

    var openedTimetable = false;
    await pumpHome(
      tester,
      repository: repo,
      now: DateTime(2026, 10, 12, 10, 0),
      onOpenTimetable: () => openedTimetable = true,
    );

    expect(find.text('Good morning,'), findsOneWidget);
    expect(find.text('Synthetic Student'), findsOneWidget);
    expect(find.text('MON, 12 OCT · 10:00 AM'), findsOneWidget);
    expect(find.text('My Class Schedule'), findsOneWidget);
    expect(find.text('View full schedule'), findsOneWidget);
    expect(find.text('IN PROGRESS'), findsOneWidget);
    expect(find.text('Ends 11:00 AM'), findsOneWidget);
    expect(find.text('Database Systems'), findsOneWidget);
    expect(find.text('DIT 2033 · Group DIT 2A'), findsOneWidget);
    expect(find.text('Lab B2'), findsOneWidget);
    expect(find.text('9:00–11:00 AM'), findsOneWidget);
    expect(find.text('UP NEXT'), findsOneWidget);
    expect(find.text('In 4h'), findsOneWidget);
    expect(find.text('Web Development'), findsOneWidget);
    expect(find.text('DIT 2053 · Group DIT 2A'), findsOneWidget);
    expect(find.text('Room A-04'), findsOneWidget);
    expect(find.text('2:00–4:00 PM'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-view-full-schedule')));
    await tester.pump();
    expect(openedTimetable, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders ALL DONE state when no classes remain today', (
    tester,
  ) async {
    final repo = _FakeAcademicRepository()
      ..timetableState = AcademicLoadState.data([
        const TimetableEntry(
          scheduleType: 'recurring_weekly',
          scheduleDay: 'Tuesday',
          startTime: '09:00',
          endTime: '11:00',
          courseName: 'Database Systems',
          courseCode: 'DIT 2033',
          groupId: 'DIT 2A',
          venue: 'Lab B2',
          lecturerUid: 'synthetic-lecturer',
        ),
      ]);

    await pumpHome(
      tester,
      repository: repo,
      now: DateTime(2026, 10, 12, 18, 0),
    );

    expect(find.text('Good evening,'), findsOneWidget);
    expect(find.text('ALL DONE'), findsOneWidget);
    expect(find.text("You're all caught up!"), findsOneWidget);
    expect(
      find.text('No more classes today. View your full schedule.'),
      findsOneWidget,
    );
  });

  testWidgets('launches Student Portal and Learning Portal URLs and handles unconfigured Payment Portal', (
    tester,
  ) async {
    final launchedUris = <Uri>[];
    final repo = _FakeAcademicRepository();

    await pumpHome(
      tester,
      repository: repo,
      now: DateTime(2026, 10, 12, 14, 0),
      portalLauncher: (uri) async {
        launchedUris.add(uri);
        return true;
      },
    );

    expect(find.text('Good afternoon,'), findsOneWidget);
    expect(find.text('Quick Links'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('quick-link-student-portal')),
    );
    await tester.tap(find.byKey(const ValueKey('quick-link-student-portal')));
    await tester.pump();

    await tester.ensureVisible(
      find.byKey(const ValueKey('quick-link-learning-portal')),
    );
    await tester.tap(find.byKey(const ValueKey('quick-link-learning-portal')));
    await tester.pump();

    expect(launchedUris, [
      Uri.parse('https://vcampus.usas.edu.my/'),
      Uri.parse('https://lms.usas.edu.my/v2/index.php'),
    ]);

    await tester.ensureVisible(
      find.byKey(const ValueKey('quick-link-payment-portal')),
    );
    await tester.tap(find.byKey(const ValueKey('quick-link-payment-portal')));
    await tester.pump();

    expect(
      find.text('Payment Portal link is not configured yet.'),
      findsOneWidget,
    );
  });

  testWidgets('shows fallback snackbar if portal launch fails', (tester) async {
    final repo = _FakeAcademicRepository();
    await pumpHome(
      tester,
      repository: repo,
      now: DateTime(2026, 10, 12, 10, 0),
      portalLauncher: (_) async => false,
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('quick-link-student-portal')),
    );
    await tester.tap(find.byKey(const ValueKey('quick-link-student-portal')));
    await tester.pump();

    expect(
      find.text('Unable to open Student Portal right now.'),
      findsOneWidget,
    );
  });

  testWidgets('remains overflow-free on a narrow 320x640 viewport', (
    tester,
  ) async {
    final repo = _FakeAcademicRepository();
    await pumpHome(
      tester,
      repository: repo,
      now: DateTime(2026, 10, 12, 10, 0),
      size: const Size(320, 640),
    );
    expect(find.text('Quick Links'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

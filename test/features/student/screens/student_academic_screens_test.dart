import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/academics/academic_models.dart';
import 'package:smartumc/core/academics/academic_repository.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/demo/debug_student_demo.dart';
import 'package:smartumc/features/student/screens/student_screens.dart';
import 'package:smartumc/features/student/student_application.dart';

class _FakeAcademicRepository implements AcademicRepository {
  _FakeAcademicRepository(this.entries);

  final List<TimetableEntry> entries;

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getLecturerOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.empty(<CourseOffering>[]);

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getStudentOfferings({
    String? semesterId,
  }) async => const AcademicLoadState.empty(<CourseOffering>[]);

  @override
  Future<AcademicLoadState<List<AcademicSemester>>> getStudentSemesters() async =>
      const AcademicLoadState.empty(<AcademicSemester>[]);

  @override
  Future<AcademicLoadState<List<TimetableEntry>>> getStudentTimetable({
    String? semesterId,
  }) async => entries.isEmpty
      ? const AcademicLoadState.empty(<TimetableEntry>[])
      : AcademicLoadState.data(entries);
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.shadBuilder,
        home: child,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ActivitiesScreen renders Figma cards without overflow', (
    tester,
  ) async {
    String? tappedRoute;
    await pumpScreen(
      tester,
      ActivitiesScreen(onOpen: (route) => tappedRoute = route),
    );

    expect(
      find.text('Your academic life, organised in one place.'),
      findsOneWidget,
    );
    expect(find.text('My Class Schedule'), findsOneWidget);
    expect(find.text('Academic Progress'), findsOneWidget);
    expect(find.text('Academic Calendar'), findsOneWidget);
    expect(find.text('Attendance History'), findsOneWidget);
    await tester.tap(find.text('My Class Schedule'));
    expect(tappedRoute, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TimetableScreen renders week strip and day filtering', (
    tester,
  ) async {
    final repo = _FakeAcademicRepository(const [
      TimetableEntry(
        scheduleType: 'recurring_weekly',
        scheduleDay: 'Monday',
        startTime: '09:00',
        endTime: '11:00',
        courseName: 'Database Systems',
        courseCode: 'DIT 2033',
        groupId: 'G01',
        venue: 'Lab B2',
        lecturerUid: 'synthetic-lecturer',
      ),
      TimetableEntry(
        scheduleType: 'recurring_weekly',
        scheduleDay: 'Tuesday',
        startTime: '14:00',
        endTime: '16:00',
        courseName: 'Web Development',
        courseCode: 'DIT 2053',
        groupId: 'G01',
        venue: 'Room A-04',
        lecturerUid: 'synthetic-lecturer',
      ),
    ]);

    await pumpScreen(tester, TimetableScreen(repository: repo));

    expect(find.text('Database Systems'), findsOneWidget);
    expect(find.text('Web Development'), findsOneWidget);
    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Tuesday'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('timetable-day-mon')));
    await tester.pumpAndSettle();
    expect(find.text('Database Systems'), findsOneWidget);
    expect(find.text('Web Development'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('timetable-day-mon')));
    await tester.pumpAndSettle();
    expect(find.text('Web Development'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AcademicProgressScreen renders GPA cards and unavailable note', (
    tester,
  ) async {
    await pumpScreen(tester, const AcademicProgressScreen());

    expect(find.text('Current semester GPA'), findsOneWidget);
    expect(find.text('Cumulative CGPA'), findsOneWidget);
    expect(find.text('Semester overview'), findsOneWidget);
    expect(find.text('Results unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AcademicCalendarScreen navigates months cleanly', (
    tester,
  ) async {
    await pumpScreen(tester, const AcademicCalendarScreen());

    expect(find.text('Academic date / deadline'), findsOneWidget);
    expect(find.text('Upcoming academic dates'), findsOneWidget);
    expect(find.text('No academic dates available'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-next-month')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('calendar-prev-month')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AttendanceHistoryScreen renders semantic summary cards', (
    tester,
  ) async {
    await pumpScreen(tester, const AttendanceHistoryScreen());

    expect(find.text('Verified attendance'), findsOneWidget);
    expect(find.text('Unverified attendance'), findsOneWidget);
    expect(find.text('No recorded scan'), findsOneWidget);
    expect(find.text('All subjects'), findsOneWidget);
    expect(find.text('All statuses'), findsOneWidget);
    expect(find.text('Attendance history unavailable'), findsOneWidget);
    expect(
      find.textContaining('A missing scan does not automatically mark you absent.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('EventsScreen switches pill tabs cleanly on narrow viewport', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const EventsScreen(),
      size: const Size(320, 640),
    );

    expect(find.text('University Bulletin'), findsOneWidget);
    expect(find.text('Club Bulletins'), findsOneWidget);
    expect(find.text('No university bulletins'), findsOneWidget);

    await tester.tap(find.text('Club Bulletins'));
    await tester.pumpAndSettle();
    expect(find.text('No club bulletins'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EventsScreen renders cleanly in dark mode without assertion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: AppTheme.shadBuilder,
        home: const EventsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('University Bulletin'), findsOneWidget);
    expect(find.text('Club Bulletins'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'StudentApplication handles system back from sub-page and non-Home tab',
    (tester) async {
      await pumpScreen(
        tester,
        StudentApplication(
          user: debugDemoStudentUser,
          authService: DebugDemoAuthService(onExitDemo: () {}),
          academicRepository: DebugDemoAcademicRepository(),
          attendanceRepository: DebugDemoAttendanceRepository(),
        ),
      );

      expect(
        find.byKey(const ValueKey('student-screen-home')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('student-tab-activities')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My Class Schedule'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('student-screen-my-class-schedule')),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('student-screen-activities')),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('student-screen-home')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'StudentApplication shows Exit SmartUMC confirmation on back from Home',
    (tester) async {
      var exitCalls = 0;
      await pumpScreen(
        tester,
        StudentApplication(
          user: debugDemoStudentUser,
          authService: DebugDemoAuthService(onExitDemo: () {}),
          academicRepository: DebugDemoAcademicRepository(),
          attendanceRepository: DebugDemoAttendanceRepository(),
          onExitApp: () => exitCalls++,
        ),
      );

      expect(
        find.byKey(const ValueKey('student-screen-home')),
        findsOneWidget,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Exit SmartUMC'), findsOneWidget);
      expect(
        find.text('Are you sure you want to exit SmartUMC?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Exit SmartUMC'), findsNothing);
      expect(exitCalls, 0);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('student-confirm-exit-btn')));
      await tester.pumpAndSettle();
      expect(exitCalls, 1);
      expect(tester.takeException(), isNull);
    },
  );
}

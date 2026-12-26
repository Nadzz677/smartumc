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
import 'package:smartumc/features/authentication/auth_status_screen.dart';
import 'package:smartumc/features/authentication/authentication_gate.dart';
import 'package:smartumc/features/authentication/splash_screen.dart';
import 'package:smartumc/features/student/home/student_home_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthState> states =
      StreamController<AuthState>.broadcast();

  @override
  Stream<AuthState> get authStateChanges => states.stream;

  @override
  Future<AuthUser?> getCurrentUser() async => null;

  @override
  Future<AuthUser> signInWithMatricNumber({
    required String matricNumber,
    required String password,
  }) async {
    return AuthUser(
      uid: 'synthetic-student',
      role: UserRole.student,
      matricNumber: matricNumber,
    );
  }

  @override
  Future<AuthUser> signInWithStaffCredentials({
    required String email,
    required String password,
  }) async {
    return const AuthUser(uid: 'synthetic-lecturer', role: UserRole.lecturer);
  }

  @override
  Future<void> signOut() async {
    states.add(const Unauthenticated());
  }

  Future<void> dispose() => states.close();
}

class _FakeAcademicRepository implements AcademicRepository {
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
  }) async => const AcademicLoadState.empty(<TimetableEntry>[]);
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
    await tester.pump();
  }

  testWidgets('SplashScreen renders Figma brand, quote, and loading zone', (
    tester,
  ) async {
    await pumpScreen(tester, const SplashScreen());

    expect(find.text('SmartUMC'), findsOneWidget);
    expect(find.text('Your campus, connected.'), findsOneWidget);
    expect(
      find.text(
        '“The beautiful thing about learning is that no one can take it away from you.”',
      ),
      findsOneWidget,
    );
    expect(find.text('B.B. King'), findsOneWidget);
    expect(find.text('Preparing your campus experience...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SplashScreen fits narrow viewport without overflow', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const SplashScreen(),
      size: const Size(320, 640),
    );

    expect(find.text('SmartUMC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AuthStatusScreen renders login and logout messages', (
    tester,
  ) async {
    await pumpScreen(tester, const AuthStatusScreen.loginSuccess());
    expect(find.text('LOG IN SUCCESSFUL.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpScreen(tester, const AuthStatusScreen.logoutSuccess());
    expect(find.text('LOG OUT SUCCESSFUL.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AuthenticationGate shows SplashScreen then Login/Logout transitions',
    (tester) async {
      final authRepository = _FakeAuthRepository();
      addTearDown(authRepository.dispose);
      final authService = AuthService(repository: authRepository);
      final academicRepository = _FakeAcademicRepository();

      await pumpScreen(
        tester,
        AuthenticationGate(
          authService: authService,
          academicRepository: academicRepository,
          statusTransitionDuration: const Duration(milliseconds: 200),
        ),
      );

      expect(find.byType(SplashScreen), findsOneWidget);

      authRepository.states.add(const Unauthenticated());
      await tester.pump();
      await tester.pump();
      expect(find.text('Welcome Back'), findsOneWidget);

      authRepository.states.add(
        const Authenticated(
          AuthUser(uid: 'synthetic-lecturer', role: UserRole.lecturer),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('LOG IN SUCCESSFUL.'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      expect(find.text('LOG IN SUCCESSFUL.'), findsNothing);

      authRepository.states.add(const Unauthenticated());
      await tester.pump();
      await tester.pump();
      expect(find.text('LOG OUT SUCCESSFUL.'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      expect(find.text('Welcome Back'), findsOneWidget);
    },
  );

  testWidgets(
    'AuthenticationGate skips SplashScreen when initialAuthState is Unauthenticated',
    (tester) async {
      final authRepository = _FakeAuthRepository();
      addTearDown(authRepository.dispose);
      final authService = AuthService(repository: authRepository);
      final academicRepository = _FakeAcademicRepository();

      await pumpScreen(
        tester,
        AuthenticationGate(
          authService: authService,
          academicRepository: academicRepository,
          initialAuthState: const Unauthenticated(),
        ),
      );

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('Welcome Back'), findsOneWidget);
    },
  );

  testWidgets(
    'AuthenticationGate skips SplashScreen for Authenticated initialAuthState and isolates prewarmed timetable per user',
    (tester) async {
      final authRepository = _FakeAuthRepository();
      addTearDown(authRepository.dispose);
      final authService = AuthService(repository: authRepository);
      final academicRepository = _FakeAcademicRepository();
      const studentA = AuthUser(
        uid: 'student-a',
        role: UserRole.student,
        displayName: 'Student A',
        matricNumber: 'DIT2026001',
      );
      const studentB = AuthUser(
        uid: 'student-b',
        role: UserRole.student,
        displayName: 'Student B',
        matricNumber: 'DIT2026002',
      );
      const entryA = TimetableEntry(
        scheduleType: 'recurring_weekly',
        scheduleDay: 'Monday',
        startTime: '08:00',
        endTime: '10:00',
        courseCode: 'DIT1013',
        courseName: 'Algorithms A',
        groupId: 'G01',
        venue: 'BK1',
        lecturerUid: 'lec-1',
      );
      final cachedA = AcademicLoadState<List<TimetableEntry>>.data(
        const [entryA],
      );
      final cachedFutureA = Future.value(cachedA);

      await pumpScreen(
        tester,
        AuthenticationGate(
          authService: authService,
          academicRepository: academicRepository,
          initialAuthState: const Authenticated(studentA),
          initialTimetable: cachedA,
          initialTimetableFuture: cachedFutureA,
        ),
      );

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Student A'), findsOneWidget);
      final homeA = tester.widget<StudentHomeScreen>(
        find.byType(StudentHomeScreen),
      );
      expect(homeA.initialTimetable, same(cachedA));

      // Switch to student B: prewarmed data from student A must not leak.
      authRepository.states.add(const Unauthenticated());
      await tester.pumpAndSettle();
      authRepository.states.add(const Authenticated(studentB));
      await tester.pumpAndSettle();

      expect(find.text('Student B'), findsOneWidget);
      final homeB = tester.widget<StudentHomeScreen>(
        find.byType(StudentHomeScreen),
      );
      expect(homeB.initialTimetable, isNot(same(cachedA)));
    },
  );
}

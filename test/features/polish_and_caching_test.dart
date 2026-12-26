import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:smartumc/core/academics/academic_models.dart';
import 'package:smartumc/core/academics/academic_repository.dart';
import 'package:smartumc/core/authentication/auth_user.dart';
import 'package:smartumc/core/constants/user_role.dart';
import 'package:smartumc/core/design_system/app_colors.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/admin/admin_form_modal.dart';
import 'package:smartumc/features/admin/admin_models.dart';
import 'package:smartumc/features/admin/admin_repository.dart';
import 'package:smartumc/features/admin/admin_student_views.dart';
import 'package:smartumc/features/student/home/student_home_screen.dart';

class _HangingAcademicRepository implements AcademicRepository {
  @override
  Future<AcademicLoadState<List<CourseOffering>>> getLecturerOfferings({
    String? semesterId,
  }) => Completer<AcademicLoadState<List<CourseOffering>>>().future;

  @override
  Future<AcademicLoadState<List<CourseOffering>>> getStudentOfferings({
    String? semesterId,
  }) => Completer<AcademicLoadState<List<CourseOffering>>>().future;

  @override
  Future<AcademicLoadState<List<AcademicSemester>>> getStudentSemesters() =>
      Completer<AcademicLoadState<List<AcademicSemester>>>().future;

  @override
  Future<AcademicLoadState<List<TimetableEntry>>> getStudentTimetable({
    String? semesterId,
  }) => Completer<AcademicLoadState<List<TimetableEntry>>>().future;
}

class _PendingProfileAdminRepository implements AdminRepository {
  final Completer<AdminStudentProfileDetail> profileCompleter =
      Completer<AdminStudentProfileDetail>();

  @override
  Future<AdminStudentProfileDetail> getStudentProfile(String studentUid) =>
      profileCompleter.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('SmartUmcColors.lerp smoothly interpolates light and dark tokens', () {
    final mid = SmartUmcColors.light.lerp(SmartUmcColors.dark, 0.5);
    expect(
      mid.background,
      Color.lerp(AppColors.background, AppColors.darkBackground, 0.5),
    );
    expect(
      mid.surface,
      Color.lerp(AppColors.white, AppColors.darkSurface, 0.5),
    );
    expect(mid.ink, Color.lerp(AppColors.ink, AppColors.darkInk, 0.5));
  });

  testWidgets(
    'StudentHomeScreen renders dark-mode ALL DONE card, flush-right schedule link, and instant cached data',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const entry = TimetableEntry(
        scheduleType: 'recurring_weekly',
        scheduleDay: 'Monday',
        startTime: '08:00',
        endTime: '10:00',
        courseCode: 'ITC1013',
        courseName: 'Programming Fundamentals',
        groupId: 'G01',
        venue: 'Makmal 1',
        lecturerUid: 'lec-1',
      );
      final cachedState = AcademicLoadState<List<TimetableEntry>>.data([entry]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          builder: AppTheme.shadBuilder,
          home: StudentHomeScreen(
            user: const AuthUser(
              uid: 'stu-1',
              role: UserRole.student,
              displayName: 'Tan Wei Lun',
              matricNumber: 'DIT2026003',
            ),
            repository: _HangingAcademicRepository(),
            initialTimetable: cachedState,
            // Saturday -> ALL DONE empty state for today.
            nowProvider: () => DateTime(2026, 12, 26, 10, 0),
            onOpenTimetable: () {},
          ),
        ),
      );

      // Renders immediately on frame 1 without waiting for the hanging future.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("You're all caught up!"), findsOneWidget);

      final emptyCard = tester.widget<ShadCard>(
        find.byKey(const ValueKey('home-schedule-empty-card')),
      );
      expect(emptyCard.backgroundColor, AppColors.darkSurfaceElevated);

      // Verify "View full schedule" sits flush with the inner card's right edge.
      final cardRect = tester.getRect(
        find.byKey(const ValueKey('home-schedule-empty-card')),
      );
      final linkRect = tester.getRect(
        find.byKey(const ValueKey('home-view-full-schedule')),
      );
      expect(linkRect.right, closeTo(cardRect.right, 2));
    },
  );

  testWidgets('AdminFormModal renders clean header, labeled field, and blue CTA', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminFormModal(
            title: 'New Announcement',
            subtitle: 'Publish an official bulletin to students.',
            icon: Icons.campaign_outlined,
            primaryLabel: 'Publish Announcement',
            onSubmit: () => submitted = true,
            child: AdminLabeledField(
              label: 'Announcement Title',
              requiredField: true,
              child: TextField(
                decoration: adminInputDecoration(hintText: 'Enter title'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('New Announcement'), findsOneWidget);
    expect(
      find.text('Publish an official bulletin to students.'),
      findsOneWidget,
    );
    expect(find.text('Publish Announcement'), findsOneWidget);
    await tester.tap(find.text('Publish Announcement'));
    expect(submitted, isTrue);
  });

  testWidgets(
    'AdminStudentProfileView renders cached student instantly without spinner',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repo = _PendingProfileAdminRepository();
      const cachedStudent = AdminUserRecord(
        uid: 'stu-003',
        role: 'student',
        status: 'active',
        displayName: 'Tan Wei Lun',
        email: 'dit2026003@student.smartumc.invalid',
        matricNumber: 'DIT2026003',
        programme: 'Diploma in Information Technology',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AdminStudentProfileView(
                repository: repo,
                studentUid: 'stu-003',
                initialStudent: cachedStudent,
                initialEnrollments: const [],
                onBack: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Tan Wei Lun'), findsOneWidget);
      expect(find.text('DIT2026003'), findsOneWidget);
    },
  );
}

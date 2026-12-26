import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/authentication/auth_user.dart';
import 'package:smartumc/core/constants/user_role.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/portal/student_portal_models.dart';
import 'package:smartumc/features/student/portal/student_portal_repository.dart';
import 'package:smartumc/features/student/screens/student_screens.dart';

class _FakeStudentPortalRepository implements StudentPortalRepository {
  _FakeStudentPortalRepository({
    this.bulletins = const [],
    this.attachments = const {},
    this.events = const [],
    this.results = const [],
    this.profile,
    this.tickets = const [],
    this.throwOnSubmit = false,
  });

  final List<StudentBulletin> bulletins;
  final Map<String, StudentBulletinAttachment> attachments;
  final List<StudentCalendarEvent> events;
  final List<StudentAcademicResult> results;
  final StudentProfileDetails? profile;
  final List<StudentSupportTicket> tickets;
  final bool throwOnSubmit;

  String? lastSubmittedSubject;
  String? lastSubmittedCategory;
  String? lastSubmittedDescription;

  @override
  Stream<List<StudentBulletin>> watchPublishedBulletins() =>
      Stream.value(bulletins);

  @override
  Future<StudentBulletinAttachment?> getBulletinAttachment(
    String bulletinId,
  ) async => attachments[bulletinId];

  @override
  Stream<List<StudentCalendarEvent>> watchPublishedCalendarEvents() =>
      Stream.value(events);

  @override
  Stream<List<StudentAcademicResult>> watchPublishedResults(String studentUid) =>
      Stream.value(results);

  @override
  Stream<StudentProfileDetails?> watchStudentProfile(String studentUid) =>
      Stream.value(profile);

  @override
  Stream<List<StudentSupportTicket>> watchSupportTickets(String studentUid) =>
      Stream.value(tickets);

  @override
  Future<String> submitSupportTicket({
    required String subject,
    required String description,
    required String category,
    String priority = 'normal',
  }) async {
    if (throwOnSubmit) throw Exception('network error');
    lastSubmittedSubject = subject;
    lastSubmittedCategory = category;
    lastSubmittedDescription = description;
    return 'TCK-9A1B';
  }
}

const _onePxPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+X2dIAAAAASUVORK5CYII=';

void main() {
  testWidgets('EventsScreen renders Figma University and Club cards and opens DocumentPreviewScreen', (
    tester,
  ) async {
    final repo = _FakeStudentPortalRepository(
      bulletins: const [
        StudentBulletin(
          id: 'b1',
          title: 'Midterm Exam Schedule',
          body: 'Midterms begin next Monday at Block A.',
          category: 'academic',
          audience: 'all',
          authorLabel: 'Academic Office',
          publishDate: '2026-10-18',
          eventDate: '19 October 2026',
          eventVenue: 'Block A Hall',
          attachmentName: 'Exam Poster.png',
          attachmentType: 'image',
          attachmentMimeType: 'image/png',
          hasInlineAttachment: true,
        ),
        StudentBulletin(
          id: 'b2',
          title: 'Coding Club Hackathon',
          body: 'Form teams of 3 before Friday.',
          category: 'club',
          audience: 'students',
          authorLabel: 'IT Club',
          publishDate: '2026-10-19',
        ),
      ],
      attachments: const {
        'b1': StudentBulletinAttachment(
          bulletinId: 'b1',
          fileName: 'Exam Poster.png',
          mimeType: 'image/png',
          dataBase64: _onePxPngBase64,
        ),
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.shadBuilder,
        home: EventsScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ACADEMIC OFFICE'), findsOneWidget);
    expect(find.text('Midterm Exam Schedule'), findsOneWidget);
    expect(find.text('19 October 2026'), findsOneWidget);
    expect(find.text('Block A Hall'), findsOneWidget);
    expect(find.text('Coding Club Hackathon'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('bulletin-attachment-b1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('student-document-preview-screen')), findsOneWidget);
    expect(find.text('Document Preview'), findsOneWidget);
    expect(find.text('Exam Poster.png'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('document-preview-back')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Club Bulletins'));
    await tester.pumpAndSettle();
    expect(find.text('IT CLUB'), findsOneWidget);
    expect(find.text('Coding Club Hackathon'), findsOneWidget);
    expect(find.text('Midterm Exam Schedule'), findsNothing);
  });

  testWidgets(
    'EventsScreen keeps Club Bulletins top-aligned during tab switch animation',
    (tester) async {
      final repo = _FakeStudentPortalRepository(
        bulletins: const [
          StudentBulletin(
            id: 'u1',
            title: 'Semester Opening Briefing',
            body:
                'All Diploma in Information Technology students are required to attend the orientation briefing.',
            category: 'academic',
            audience: 'all',
            authorLabel: 'Academic Affairs Office',
            publishDate: '2026-12-25',
            eventDate: '28 December 2026',
            eventTime: '9:00 AM - 11:00 AM',
            eventVenue: 'Auditorium USAS, Block A',
            eventDeadline: '27 December 2026',
            attachmentName: 'Briefing Schedule.pdf',
            attachmentType: 'pdf',
            attachmentMimeType: 'application/pdf',
            hasInlineAttachment: true,
          ),
          StudentBulletin(
            id: 'u2',
            title: 'Extended Library Operating Hours',
            body:
                'The main library will remain open until midnight throughout the assessment period.',
            category: 'university',
            audience: 'all',
            authorLabel: 'USAS Main Library',
            publishDate: '2026-12-24',
            eventDate: '30 December 2026',
            eventVenue: 'Main Library Level 2',
          ),
          StudentBulletin(
            id: 'c1',
            title: 'Coding Club Hackathon',
            body: 'Form teams of 3 before Friday.',
            category: 'club',
            audience: 'students',
            authorLabel: 'IT Club',
            publishDate: '2026-12-25',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: AppTheme.shadBuilder,
          home: EventsScreen(repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Club Bulletins'));
      // Advance into the middle of the 220ms AnimatedSwitcher transition.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final midTop = tester.getTopLeft(find.text('Coding Club Hackathon')).dy;

      await tester.pumpAndSettle();
      final settledTop = tester
          .getTopLeft(find.text('Coding Club Hackathon'))
          .dy;

      expect(midTop, closeTo(settledTop, 1.0));
    },
  );

  testWidgets('StudentProfileScreen displays live Admin-edited profile details and avatar photo', (
    tester,
  ) async {
    final repo = _FakeStudentPortalRepository(
      profile: const StudentProfileDetails(
        displayName: 'Aina Sofea',
        matricNumber: 'dit2026001',
        phone: '012-3456789',
        programme: 'Diploma in Information Technology',
        sponsor: 'PTPTN',
        guardianName: 'Ahmad bin Ali',
        avatarDataUrl: 'data:image/png;base64,$_onePxPngBase64',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.shadBuilder,
        home: StudentProfileScreen(
          user: const AuthUser(
            uid: 'stu-1',
            role: UserRole.student,
            displayName: 'Aina Sofea',
            matricNumber: 'dit2026001',
            email: 'dit2026001@students.smartumc.invalid',
          ),
          onOpenSettings: () {},
          repository: repo,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('student-profile-avatar-image')), findsOneWidget);
    expect(find.text('012-3456789'), findsOneWidget);
    expect(find.text('Diploma in Information Technology'), findsWidgets);
    expect(find.text('PTPTN'), findsOneWidget);
    expect(find.text('Ahmad bin Ali'), findsOneWidget);
    expect(find.text('Not provided'), findsOneWidget); // IC No fallback
  });

  testWidgets('AcademicCalendarScreen displays live published calendar events', (
    tester,
  ) async {
    final repo = _FakeStudentPortalRepository(
      events: const [
        StudentCalendarEvent(
          id: 'ev1',
          title: 'Final Examination Week',
          eventType: 'examination',
          startDate: '2026-12-20',
          endDate: '2026-12-28',
          academicSession: '2026/2027',
          description: 'Bring student matric card to exam hall.',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AcademicCalendarScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Final Examination Week'), findsOneWidget);
    expect(find.text('2026-12-20 to 2026-12-28'), findsOneWidget);
    expect(find.text('EXAMINATION'), findsOneWidget);
  });

  testWidgets('AcademicProgressScreen computes live GPA, CGPA, and course grade rows', (
    tester,
  ) async {
    final repo = _FakeStudentPortalRepository(
      results: const [
        StudentAcademicResult(
          id: 'res1',
          semesterId: 'DIT-2026-2027-S1',
          academicSession: '2026/2027',
          courseId: 'DIT2043',
          courseCode: 'DIT2043',
          courseName: 'Database Systems',
          creditHours: 3,
          grade: 'A',
          gradePoint: 4.0,
        ),
        StudentAcademicResult(
          id: 'res2',
          semesterId: 'DIT-2026-2027-S1',
          academicSession: '2026/2027',
          courseId: 'BBA1152',
          courseCode: 'BBA1152',
          courseName: 'Advanced English II',
          creditHours: 2,
          grade: 'B',
          gradePoint: 3.0,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AcademicProgressScreen(studentUid: 'stu-1', repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3.60'), findsNWidgets(2));
    expect(find.text('Database Systems'), findsOneWidget);
    expect(find.text('Advanced English II'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('HelpSupportScreen submits live support ticket and displays ticket status list', (
    tester,
  ) async {
    final repo = _FakeStudentPortalRepository(
      tickets: const [
        StudentSupportTicket(
          id: 't1',
          ticketCode: 'TCK-104A',
          subject: 'QR Attendance: Camera focus issue',
          description: 'Camera stays blurry in low light.',
          category: 'QR Attendance',
          priority: 'normal',
          status: 'resolved',
          resolutionNote: 'Fixed in latest build.',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.shadBuilder,
        home: HelpSupportScreen(
          portalRepository: repo,
          studentUid: 'stu-1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MY SUPPORT TICKETS'), findsOneWidget);
    expect(find.text('TCK-104A'), findsOneWidget);
    expect(find.text('Fixed in latest build.'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('help-report-technical-problem')),
    );
    await tester.tap(find.byKey(const ValueKey('help-report-technical-problem')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('report-problem-description')),
      'Timetable screen not showing Tuesday lab.',
    );
    await tester.tap(find.byKey(const ValueKey('report-problem-submit')));
    await tester.pumpAndSettle();

    expect(repo.lastSubmittedDescription, 'Timetable screen not showing Tuesday lab.');
    expect(find.textContaining('TCK-9A1B'), findsOneWidget);
  });

  testWidgets('HelpSupportScreen shows error snackbar if submitSupportTicket fails', (
    tester,
  ) async {
    final repo = _FakeStudentPortalRepository(throwOnSubmit: true);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.shadBuilder,
        home: HelpSupportScreen(
          portalRepository: repo,
          studentUid: 'stu-1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('help-report-technical-problem')),
    );
    await tester.tap(find.byKey(const ValueKey('help-report-technical-problem')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('report-problem-description')),
      'Cannot open calendar.',
    );
    await tester.tap(find.byKey(const ValueKey('report-problem-submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Unable to submit support ticket'), findsOneWidget);
  });
}

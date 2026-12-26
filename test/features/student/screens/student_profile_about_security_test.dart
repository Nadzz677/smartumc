import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/authentication/auth_user.dart';
import 'package:smartumc/core/constants/user_role.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/screens/student_screens.dart';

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

  testWidgets('StudentProfileScreen renders Figma sections and settings button', (
    tester,
  ) async {
    var settingsOpened = false;
    await pumpScreen(
      tester,
      StudentProfileScreen(
        user: const AuthUser(
          uid: 'synthetic-student',
          role: UserRole.student,
          displayName: 'Synthetic Student',
          matricNumber: 'DIT2026001',
          email: 'dit2026001@student.smartumc.invalid',
        ),
        onOpenSettings: () => settingsOpened = true,
      ),
    );

    expect(find.text('Synthetic Student'), findsOneWidget);
    expect(find.text('Student Information'), findsOneWidget);
    expect(find.text('Academic Information'), findsOneWidget);
    expect(find.text('Parents & Guardians'), findsOneWidget);
    expect(find.text('DIT2026001'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    expect(settingsOpened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('StudentProfileScreen fits narrow 320x640 viewport', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      StudentProfileScreen(
        user: const AuthUser(
          uid: 'synthetic-student',
          role: UserRole.student,
          displayName: 'Synthetic Student',
          matricNumber: 'DIT2026001',
        ),
        onOpenSettings: () {},
      ),
      size: const Size(320, 640),
    );

    expect(find.text('Student Information'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SecurityPasswordScreen triggers Contact Administrator without Sign out', (
    tester,
  ) async {
    var contacted = false;
    await pumpScreen(
      tester,
      SecurityPasswordScreen(
        onContactAdministrator: () => contacted = true,
      ),
    );

    expect(find.text('Keep your account secure'), findsOneWidget);
    expect(find.text('Password Reset Assistance'), findsOneWidget);
    expect(find.text('Protect your account'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);

    await tester.tap(find.text('Contact Administrator'));
    expect(contacted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AboutScreen renders crest, version, and opens dedicated detail pages', (
    tester,
  ) async {
    await pumpScreen(tester, const AboutScreen());

    expect(find.text('SmartUMC'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(find.text('INFORMATION & CREDITS'), findsOneWidget);
    expect(find.text('Privacy & Policy'), findsOneWidget);
    expect(find.text('Terms of Use'), findsOneWidget);
    expect(find.text('Development Team & Credits'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('about-privacy-policy')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('student-screen-privacy-policy')),
      findsOneWidget,
    );
    expect(find.text('Your Campus Data, Protected'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('student-back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('about-terms-of-use')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('student-screen-terms-of-use')),
      findsOneWidget,
    );
    expect(find.text('SmartUMC Usage Guidelines'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('student-back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('about-credits')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('student-screen-credits')),
      findsOneWidget,
    );
    expect(find.text('Mobile & UI/UX Engineering'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('student-back')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

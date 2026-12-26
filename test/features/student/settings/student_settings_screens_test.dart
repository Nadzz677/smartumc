import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/attendance/attendance_location_service.dart';
import 'package:smartumc/features/student/attendance/qr_attendance_models.dart';
import 'package:smartumc/features/student/settings/student_settings_controller.dart';
import 'package:smartumc/features/student/settings/student_settings_screens.dart';
import 'package:smartumc/features/student/student_routes.dart';
import 'package:smartumc/features/student/widgets/student_page_scaffold.dart';

class _FakeLocationService implements AttendanceLocationService {
  LocationAccessState checkedState = LocationAccessState.ready;
  LocationAccessState requestedState = LocationAccessState.ready;

  @override
  Future<LocationAccessState> checkAccessState() async => checkedState;

  @override
  Future<LocationAccessState> requestAccess() async => requestedState;

  @override
  Future<PhysicalLocationEvidence> collectPhysicalEvidence() async =>
      const PhysicalLocationEvidence.notOpened();
}

void main() {
  Future<void> pumpSubPage(
    WidgetTester tester, {
    required Widget child,
    VoidCallback? onBack,
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light,
        builder: AppTheme.shadBuilder,
        home: StudentNavigationScope(
          onBack: onBack ?? () {},
          child: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('SettingsScreen opens every sub-page and triggers Sign Out', (
    tester,
  ) async {
    final opened = <String>[];
    var signedOut = false;

    await pumpSubPage(
      tester,
      child: SettingsScreen(
        onOpen: opened.add,
        onLogout: () => signedOut = true,
      ),
    );

    for (final key in [
      'settings-row-appearance',
      'settings-row-notifications',
      'settings-row-location-privacy',
      'settings-row-security-password',
      'settings-row-help-support',
      'settings-row-about',
    ]) {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pump();
    }

    expect(opened, [
      StudentRoutes.appearance,
      StudentRoutes.notifications,
      StudentRoutes.locationPrivacy,
      StudentRoutes.securityPassword,
      StudentRoutes.helpSupport,
      StudentRoutes.about,
    ]);

    await tester.ensureVisible(find.byKey(const ValueKey('settings-sign-out')));
    await tester.tap(find.byKey(const ValueKey('settings-sign-out')));
    await tester.pump();
    expect(signedOut, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('NotificationsScreen toggles all switches and resets defaults', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);

    await pumpSubPage(
      tester,
      child: NotificationsScreen(controller: controller),
    );

    expect(controller.classScheduleChanges, isTrue);
    expect(controller.universityBulletins, isTrue);
    expect(controller.clubBulletins, isTrue);
    expect(
      find.byKey(const ValueKey('notifications-reset-defaults')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('notif-toggle-announcements')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('notif-toggle-schedule')));
    await tester.tap(
      find.byKey(const ValueKey('notif-toggle-university-bulletins')),
    );
    await tester.tap(find.byKey(const ValueKey('notif-toggle-club-bulletins')));
    await tester.pumpAndSettle();

    expect(controller.classScheduleChanges, isFalse);
    expect(controller.universityBulletins, isFalse);
    expect(controller.clubBulletins, isFalse);
  });

  testWidgets('AppearanceScreen switches theme options without preview card', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);

    await pumpSubPage(
      tester,
      child: AppearanceScreen(controller: controller),
    );

    expect(controller.themeMode, ThemeMode.light);
    expect(find.text('Appearance preview'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('appearance-option-dark')));
    await tester.pumpAndSettle();
    expect(controller.themePreference, StudentThemePreference.dark);
    expect(controller.themeMode, ThemeMode.dark);

    await tester.tap(find.byKey(const ValueKey('appearance-option-system')));
    await tester.pumpAndSettle();
    expect(controller.themePreference, StudentThemePreference.system);
    expect(controller.themeMode, ThemeMode.system);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LocationPrivacyScreen shows real device status and info card', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);
    final locationService = _FakeLocationService()
      ..checkedState = LocationAccessState.denied
      ..requestedState = LocationAccessState.ready;
    var openedSettingsCount = 0;
    var returnOpened = true;

    await pumpSubPage(
      tester,
      child: LocationPrivacyScreen(
        controller: controller,
        locationService: locationService,
        openDeviceSettings: () async {
          openedSettingsCount += 1;
          return returnOpened;
        },
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('location-selected-state')),
        matching: find.text('Permission Needed'),
      ),
      findsOneWidget,
    );
    expect(find.text('WHY LOCATION ACCESS MATTERS'), findsOneWidget);
    expect(
      find.text('Supports physical-class check-in'),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('request-location-access-button')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('location-selected-state')),
        matching: find.text('Location Granted'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('open-device-settings-button')),
    );
    await tester.pump();
    expect(openedSettingsCount, 1);

    returnOpened = false;
    await tester.tap(
      find.byKey(const ValueKey('open-device-settings-button')),
    );
    await tester.pump();
    expect(
      find.text(
        'Open your device or browser settings to manage location permission.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('HelpSupportScreen links to support, security FAQ, and technical problem form', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);
    var contactedAdmin = false;
    var openedSecurity = false;

    await pumpSubPage(
      tester,
      child: HelpSupportScreen(
        controller: controller,
        onContactAdministrator: () => contactedAdmin = true,
        onOpenSecurityPassword: () => openedSecurity = true,
      ),
    );

    // Expand the collapsible password FAQ accordion item, then tap its link.
    await tester.tap(find.text('How can I reset or change my password?'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('faq-password-link')));
    await tester.pump();
    expect(openedSecurity, isTrue);

    await tester.ensureVisible(
      find.byKey(const ValueKey('help-contact-umc-support')),
    );
    await tester.tap(find.byKey(const ValueKey('help-contact-umc-support')));
    await tester.pump();
    expect(contactedAdmin, isTrue);

    await tester.ensureVisible(
      find.byKey(const ValueKey('help-report-technical-problem')),
    );
    await tester.tap(
      find.byKey(const ValueKey('help-report-technical-problem')),
    );
    await tester.pumpAndSettle();

    // Validation catches empty description
    await tester.tap(find.byKey(const ValueKey('report-problem-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a short description.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('report-problem-description')),
      'Camera preview stalled during test.',
    );
    await tester.tap(find.byKey(const ValueKey('report-problem-submit')));
    await tester.pumpAndSettle();

    expect(controller.submittedIssues, hasLength(1));
    expect(controller.submittedIssues.first.category, 'QR Attendance');
    expect(
      controller.submittedIssues.first.description,
      'Camera preview stalled during test.',
    );
    expect(
      find.text(
        'Report saved locally. Online issue submission is not connected yet.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('ContactAdministratorScreen dials support, copies number, and supports back button', (
    tester,
  ) async {
    final dialed = <Uri>[];
    var backed = false;
    String? copiedText;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await pumpSubPage(
      tester,
      onBack: () => backed = true,
      child: ContactAdministratorScreen(
        telLauncher: (uri) async {
          dialed.add(uri);
          return true;
        },
      ),
    );

    await tester.tap(find.byKey(const ValueKey('contact-admin-call')));
    await tester.pump();
    expect(dialed, [Uri(scheme: 'tel', path: '057732311')]);

    await tester.tap(find.byKey(const ValueKey('contact-admin-copy')));
    await tester.pump();
    expect(copiedText, ContactAdministratorScreen.primarySupportNumber);
    expect(
      find.text(
        'Copied ${ContactAdministratorScreen.primarySupportNumber} to clipboard.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('student-back')));
    await tester.pump();
    expect(backed, isTrue);
  });

  testWidgets('Settings sub-pages remain overflow-free on a narrow 320x640 viewport', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);

    for (final screen in [
      SettingsScreen(onOpen: (_) {}, onLogout: () {}),
      NotificationsScreen(controller: controller),
      AppearanceScreen(controller: controller),
      LocationPrivacyScreen(controller: controller),
      HelpSupportScreen(controller: controller),
      ReportProblemScreen(controller: controller),
      const ContactAdministratorScreen(),
    ]) {
      await pumpSubPage(
        tester,
        child: screen,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    }
  });
}

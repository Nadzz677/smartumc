import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartumc/core/design_system/app_theme.dart';
import 'package:smartumc/features/student/settings/student_settings_controller.dart';
import 'package:smartumc/features/student/settings/student_settings_screens.dart';
import 'package:smartumc/features/student/student_routes.dart';
import 'package:smartumc/features/student/widgets/student_page_scaffold.dart';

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

    expect(controller.academicAnnouncements, isTrue);
    expect(controller.classScheduleChanges, isTrue);
    expect(controller.attendanceReminders, isFalse);
    expect(controller.academicDeadlines, isTrue);

    await tester.tap(find.byKey(const ValueKey('notif-toggle-announcements')));
    await tester.tap(find.byKey(const ValueKey('notif-toggle-schedule')));
    await tester.tap(find.byKey(const ValueKey('notif-toggle-attendance')));
    await tester.tap(find.byKey(const ValueKey('notif-toggle-deadlines')));
    await tester.pumpAndSettle();

    expect(controller.academicAnnouncements, isFalse);
    expect(controller.classScheduleChanges, isFalse);
    expect(controller.attendanceReminders, isTrue);
    expect(controller.academicDeadlines, isFalse);

    await tester.tap(
      find.byKey(const ValueKey('notifications-reset-defaults')),
    );
    await tester.pumpAndSettle();

    expect(controller.academicAnnouncements, isTrue);
    expect(controller.classScheduleChanges, isTrue);
    expect(controller.attendanceReminders, isFalse);
    expect(controller.academicDeadlines, isTrue);
    expect(
      find.text('Notification preferences reset to defaults.'),
      findsOneWidget,
    );
  });

  testWidgets('AppearanceScreen switches theme options, updates preview, and opens calendar', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);
    var calendarOpened = false;

    await pumpSubPage(
      tester,
      child: AppearanceScreen(
        controller: controller,
        onOpenCalendar: () => calendarOpened = true,
      ),
    );

    expect(find.text('LIGHT · SAMPLE'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('appearance-option-dark')));
    await tester.pumpAndSettle();
    expect(controller.themePreference, StudentThemePreference.dark);
    expect(find.text('DARK · SAMPLE'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('appearance-option-system')));
    await tester.pumpAndSettle();
    expect(controller.themePreference, StudentThemePreference.system);
    expect(find.text('SYSTEM · SAMPLE'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('appearance-preview-calendar')),
    );
    await tester.tap(find.byKey(const ValueKey('appearance-preview-calendar')));
    await tester.pump();
    expect(calendarOpened, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LocationPrivacyScreen switches sample states and calls Open Device Settings', (
    tester,
  ) async {
    final controller = StudentSettingsController();
    addTearDown(controller.dispose);
    var openedSettingsCount = 0;
    var returnOpened = true;

    await pumpSubPage(
      tester,
      child: LocationPrivacyScreen(
        controller: controller,
        openDeviceSettings: () async {
          openedSettingsCount += 1;
          return returnOpened;
        },
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('location-selected-state')),
        matching: find.text('Granted'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('location-sample-notGranted')));
    await tester.pumpAndSettle();
    expect(
      controller.sampleLocationState,
      SampleLocationPermissionState.notGranted,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('location-selected-state')),
        matching: find.text('Not Granted'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('location-sample-denied')));
    await tester.pumpAndSettle();
    expect(
      controller.sampleLocationState,
      SampleLocationPermissionState.denied,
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
        'Report saved for this session. Backend issue submission is not connected yet.',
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

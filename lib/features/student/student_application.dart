import 'package:flutter/material.dart';

import '../../core/academics/academic_repository.dart';
import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_user.dart';
import '../../core/design_system/app_colors.dart';
import 'attendance/attendance_location_service.dart';
import 'attendance/attendance_repository.dart';
import 'screens/student_screens.dart';
import 'settings/student_settings_controller.dart';
import 'student_routes.dart';
import 'widgets/student_bottom_navigation.dart';
import 'widgets/student_page_scaffold.dart';

/// Authenticated student shell. Each tab owns its own navigator so switching
/// tabs preserves that tab's nested screen stack and the auth gate remains above it.
class StudentApplication extends StatefulWidget {
  const StudentApplication({
    required this.user,
    required this.authService,
    required this.academicRepository,
    this.attendanceRepository,
    this.locationService,
    this.qrCameraBuilder,
    this.settingsController,
    super.key,
  });

  final AuthUser user;
  final AuthService authService;
  final AcademicRepository academicRepository;
  final AttendanceRepository? attendanceRepository;
  final AttendanceLocationService? locationService;
  final QrCameraViewBuilder? qrCameraBuilder;
  final StudentSettingsController? settingsController;

  @override
  State<StudentApplication> createState() => _StudentApplicationState();
}

class _StudentApplicationState extends State<StudentApplication> {
  int _selectedIndex = 0;
  final List<String> _routeStack = [StudentRoutes.home];
  StudentSettingsController? _ownedSettingsController;

  StudentSettingsController get _settingsController =>
      widget.settingsController ??
      (_ownedSettingsController ??= StudentSettingsController());

  @override
  void dispose() {
    _ownedSettingsController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canPopApp = _routeStack.length <= 1 && _selectedIndex == 0;
    return PopScope(
      canPop: canPopApp,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_routeStack.length > 1) {
          _pop();
        } else if (_selectedIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        body: StudentNavigationScope(
          onBack: _routeStack.length > 1 ? _pop : null,
          child: _pageFor(_routeStack.last),
        ),
        bottomNavigationBar: StudentBottomNavigation(
          selectedIndex: _selectedIndex,
          onSelected: _selectTab,
        ),
      ),
    );
  }

  void _selectTab(int index) {
    final route = switch (index) {
      0 => StudentRoutes.home,
      1 => StudentRoutes.activities,
      2 => StudentRoutes.qrScanner,
      3 => StudentRoutes.events,
      _ => StudentRoutes.profile,
    };
    _selectTabAndRoute(index, route);
  }

  void _selectTabAndRoute(int index, String route) {
    setState(() {
      _selectedIndex = index;
      _routeStack
        ..clear()
        ..add(route);
    });
  }

  void _push(String route) => setState(() => _routeStack.add(route));

  void _pop() {
    if (_routeStack.length < 2) return;
    setState(() => _routeStack.removeLast());
  }

  Widget _pageFor(String route) {
    return switch (route) {
      StudentRoutes.home => StudentHomeScreen(
        user: widget.user,
        repository: widget.academicRepository,
        onOpenTimetable: () => _selectTabAndRoute(1, StudentRoutes.timetable),
      ),
      StudentRoutes.activities => ActivitiesScreen(onOpen: _push),
      StudentRoutes.timetable => TimetableScreen(
        repository: widget.academicRepository,
      ),
      StudentRoutes.academicProgress => const AcademicProgressScreen(),
      StudentRoutes.academicCalendar => const AcademicCalendarScreen(),
      StudentRoutes.attendanceHistory => AttendanceHistoryScreen(
        repository: widget.attendanceRepository,
      ),
      StudentRoutes.qrScanner => QrScannerScreen(
        attendanceRepository: widget.attendanceRepository,
        locationService: widget.locationService,
        cameraBuilder: widget.qrCameraBuilder,
      ),
      StudentRoutes.events => const EventsScreen(),
      StudentRoutes.profile => StudentProfileScreen(
        user: widget.user,
        onOpenSettings: () => _push(StudentRoutes.settings),
      ),
      StudentRoutes.settings => SettingsScreen(
        onOpen: _push,
        onLogout: _confirmLogout,
      ),
      StudentRoutes.appearance => AppearanceScreen(
        controller: _settingsController,
        onOpenCalendar: () => _push(StudentRoutes.academicCalendar),
      ),
      StudentRoutes.locationPrivacy => LocationPrivacyScreen(
        controller: _settingsController,
      ),
      StudentRoutes.securityPassword => SecurityPasswordScreen(
        onContactAdministrator: () => _push(StudentRoutes.contactAdministrator),
      ),
      StudentRoutes.helpSupport => HelpSupportScreen(
        controller: _settingsController,
        onContactAdministrator: () => _push(StudentRoutes.contactAdministrator),
        onOpenSecurityPassword: () => _push(StudentRoutes.securityPassword),
      ),
      StudentRoutes.about => const AboutScreen(),
      StudentRoutes.notifications => NotificationsScreen(
        controller: _settingsController,
      ),
      StudentRoutes.contactAdministrator => const ContactAdministratorScreen(),
      _ => const UnknownStudentScreen(),
    };
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final surface = AppColors.surfaceOf(dialogContext);
        final ink = AppColors.inkOf(dialogContext);
        final border = AppColors.borderOf(dialogContext);
        return Dialog(
          backgroundColor: surface,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: AppColors.isDark(dialogContext)
                ? BorderSide(color: border)
                : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.logout, color: Color(0xFFDC2626), size: 22),
                    SizedBox(width: 10),
                    Text(
                      'Sign Out',
                      style: TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Divider(height: 24, color: border),
                Text(
                  'Are you sure you want to sign out?',
                  style: TextStyle(color: ink, fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ink,
                        side: BorderSide(color: border),
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('YES'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (confirmed == true) await widget.authService.logout();
  }
}

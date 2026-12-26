import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/academics/academic_models.dart';
import '../../core/academics/academic_repository.dart';
import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_user.dart';
import '../../core/design_system/app_colors.dart';
import 'attendance/attendance_location_service.dart';
import 'attendance/attendance_repository.dart';
import 'attendance/firebase_attendance_repository.dart';
import 'attendance/qr_attendance_models.dart';
import 'portal/student_portal_repository.dart';
import 'screens/student_screens.dart';
import 'settings/student_settings_controller.dart';
import 'student_routes.dart';
import 'widgets/student_bottom_navigation.dart';
import 'widgets/student_page_scaffold.dart';

/// Authenticated student shell. Keeps data pre-warmed across tabs and uses
/// clean cross-fade transitions with a steady bottom navigation bar.
class StudentApplication extends StatefulWidget {
  const StudentApplication({
    required this.user,
    required this.authService,
    required this.academicRepository,
    this.attendanceRepository,
    this.portalRepository,
    this.initialTimetable,
    this.initialTimetableFuture,
    this.locationService,
    this.qrCameraBuilder,
    this.settingsController,
    this.onExitApp,
    super.key,
  });

  final AuthUser user;
  final AuthService authService;
  final AcademicRepository academicRepository;
  final AttendanceRepository? attendanceRepository;
  final StudentPortalRepository? portalRepository;
  final AcademicLoadState<List<TimetableEntry>>? initialTimetable;
  final Future<AcademicLoadState<List<TimetableEntry>>>? initialTimetableFuture;
  final AttendanceLocationService? locationService;
  final QrCameraViewBuilder? qrCameraBuilder;
  final StudentSettingsController? settingsController;
  final VoidCallback? onExitApp;

  @override
  State<StudentApplication> createState() => _StudentApplicationState();
}

class _StudentApplicationState extends State<StudentApplication> {
  int _selectedIndex = 0;
  bool _isSubPageTransition = false;
  bool _exitDialogOpen = false;
  final List<String> _routeStack = [StudentRoutes.home];
  StudentSettingsController? _ownedSettingsController;
  StudentPortalRepository? _ownedPortalRepository;
  AttendanceRepository? _ownedAttendanceRepository;

  AcademicLoadState<List<TimetableEntry>>? _cachedTimetable;
  Future<AcademicLoadState<List<TimetableEntry>>>? _timetableFuture;
  StudentAttendanceHistoryResult? _cachedAttendanceHistory;
  Future<StudentAttendanceHistoryResult>? _attendanceHistoryFuture;

  StudentSettingsController get _settingsController =>
      widget.settingsController ??
      (_ownedSettingsController ??= StudentSettingsController());

  StudentPortalRepository get _portalRepository {
    final provided = widget.portalRepository;
    if (provided != null) return provided;
    return _ownedPortalRepository ??= Firebase.apps.isNotEmpty
        ? FirebaseStudentPortalRepository()
        : const EmptyStudentPortalRepository();
  }

  AttendanceRepository? get _attendanceRepository {
    final provided = widget.attendanceRepository;
    if (provided != null) return provided;
    if (!Firebase.apps.isNotEmpty) return null;
    return _ownedAttendanceRepository ??= FirebaseAttendanceRepository();
  }

  @override
  void initState() {
    super.initState();
    _cachedTimetable = widget.initialTimetable;
    _timetableFuture = widget.initialTimetableFuture;
    _prewarmData();
  }

  @override
  void didUpdateWidget(covariant StudentApplication oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.academicRepository != widget.academicRepository ||
        oldWidget.user.uid != widget.user.uid) {
      _cachedTimetable = null;
      _refreshTimetable();
    }
    if (oldWidget.attendanceRepository != widget.attendanceRepository ||
        oldWidget.user.uid != widget.user.uid) {
      _cachedAttendanceHistory = null;
      _refreshAttendanceHistory();
    }
  }

  void _prewarmData() {
    final portal = _portalRepository;
    if (portal is FirebaseStudentPortalRepository) {
      portal.prewarm(widget.user.uid);
    }
    if (_timetableFuture == null) {
      _refreshTimetable();
    } else if (_cachedTimetable == null) {
      unawaited(
        _timetableFuture!.then(
          (state) {
            if (mounted) {
              setState(() => _cachedTimetable = state);
            } else {
              _cachedTimetable = state;
            }
          },
          onError: (_) {},
        ),
      );
    }
    _refreshAttendanceHistory();
  }

  Future<AcademicLoadState<List<TimetableEntry>>> _refreshTimetable() {
    final future = widget.academicRepository.getStudentTimetable().then((
      state,
    ) {
      if (mounted) {
        setState(() => _cachedTimetable = state);
      } else {
        _cachedTimetable = state;
      }
      return state;
    });
    _timetableFuture = future;
    return future;
  }

  Future<StudentAttendanceHistoryResult>? _refreshAttendanceHistory() {
    final repo = _attendanceRepository;
    if (repo == null) return null;
    final future = repo.getStudentAttendanceHistory().then((result) {
      if (mounted) {
        setState(() => _cachedAttendanceHistory = result);
      } else {
        _cachedAttendanceHistory = result;
      }
      return result;
    });
    _attendanceHistoryFuture = future;
    unawaited(future.then<void>((_) {}, onError: (_) {}));
    return future;
  }

  @override
  void dispose() {
    final owned = _ownedPortalRepository;
    if (owned is FirebaseStudentPortalRepository) {
      owned.dispose();
    }
    _ownedSettingsController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_routeStack.length > 1) {
          _pop();
        } else if (_selectedIndex != 0) {
          _selectTab(0);
        } else {
          unawaited(_confirmExitApp());
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundOf(context),
        body: StudentNavigationScope(
          onBack: _routeStack.length > 1 ? _pop : null,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 175),
            reverseDuration: const Duration(milliseconds: 130),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              if (_isSubPageTransition) {
                return RepaintBoundary(
                  child: FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.035, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                );
              }
              return RepaintBoundary(
                child: FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.988,
                      end: 1.0,
                    ).animate(animation),
                    child: child,
                  ),
                ),
              );
            },
            child: KeyedSubtree(
              key: ValueKey(_routeStack.last),
              child: _pageFor(_routeStack.last),
            ),
          ),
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
    if (route == StudentRoutes.home || route == StudentRoutes.timetable) {
      unawaited(_refreshTimetable());
    }
    setState(() {
      _isSubPageTransition = false;
      _selectedIndex = index;
      _routeStack
        ..clear()
        ..add(route);
    });
  }

  void _push(String route) {
    if (route == StudentRoutes.timetable) {
      unawaited(_refreshTimetable());
    } else if (route == StudentRoutes.attendanceHistory) {
      _refreshAttendanceHistory();
    }
    setState(() {
      _isSubPageTransition = true;
      _routeStack.add(route);
    });
  }

  void _pop() {
    if (_routeStack.length < 2) return;
    setState(() {
      _isSubPageTransition = true;
      _routeStack.removeLast();
    });
  }

  Widget _pageFor(String route) {
    return switch (route) {
      StudentRoutes.home => StudentHomeScreen(
        user: widget.user,
        repository: widget.academicRepository,
        initialTimetable: _cachedTimetable,
        timetableFuture: _timetableFuture,
        onOpenTimetable: () => _selectTabAndRoute(1, StudentRoutes.timetable),
      ),
      StudentRoutes.activities => ActivitiesScreen(onOpen: _push),
      StudentRoutes.timetable => TimetableScreen(
        repository: widget.academicRepository,
        initialTimetable: _cachedTimetable,
        timetableFuture: _timetableFuture,
      ),
      StudentRoutes.academicProgress => AcademicProgressScreen(
        studentUid: widget.user.uid,
        repository: _portalRepository,
      ),
      StudentRoutes.academicCalendar => AcademicCalendarScreen(
        repository: _portalRepository,
      ),
      StudentRoutes.attendanceHistory => AttendanceHistoryScreen(
        repository: _attendanceRepository,
        initialHistory: _cachedAttendanceHistory,
        historyFuture: _attendanceHistoryFuture,
      ),
      StudentRoutes.qrScanner => QrScannerScreen(
        attendanceRepository: _attendanceRepository,
        locationService: widget.locationService,
        cameraBuilder: widget.qrCameraBuilder,
      ),
      StudentRoutes.events => EventsScreen(repository: _portalRepository),
      StudentRoutes.profile => StudentProfileScreen(
        user: widget.user,
        repository: _portalRepository,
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
        portalRepository: _portalRepository,
        studentUid: widget.user.uid,
        onContactAdministrator: () => _push(StudentRoutes.contactAdministrator),
        onOpenSecurityPassword: () => _push(StudentRoutes.securityPassword),
        onReportProblem: () => _push(StudentRoutes.reportProblem),
      ),
      StudentRoutes.about => AboutScreen(
        onOpenPrivacyPolicy: () => _push(StudentRoutes.privacyPolicy),
        onOpenTermsOfUse: () => _push(StudentRoutes.termsOfUse),
        onOpenCredits: () => _push(StudentRoutes.credits),
      ),
      StudentRoutes.privacyPolicy => const PrivacyPolicyScreen(),
      StudentRoutes.termsOfUse => const TermsOfUseScreen(),
      StudentRoutes.credits => const CreditsScreen(),
      StudentRoutes.notifications => NotificationsScreen(
        controller: _settingsController,
      ),
      StudentRoutes.contactAdministrator => const ContactAdministratorScreen(),
      StudentRoutes.reportProblem => ReportProblemScreen(
        controller: _settingsController,
        portalRepository: _portalRepository,
        onDone: _pop,
      ),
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
                        child: const Text('Sign Out'),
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

  Future<void> _confirmExitApp() async {
    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final surface = AppColors.surfaceOf(dialogContext);
          final ink = AppColors.inkOf(dialogContext);
          final border = AppColors.borderOf(dialogContext);
          final accent = AppColors.accentOf(dialogContext);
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
                  Row(
                    children: [
                      Icon(Icons.exit_to_app_rounded, color: accent, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'Exit SmartUMC',
                        style: TextStyle(
                          color: ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 24, color: border),
                  Text(
                    'Are you sure you want to exit SmartUMC?',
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
                          key: const ValueKey('student-confirm-exit-btn'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text('Exit'),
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
      if (confirmed == true) {
        if (widget.onExitApp != null) {
          widget.onExitApp!();
        } else {
          await SystemNavigator.pop();
        }
      }
    } finally {
      _exitDialogOpen = false;
    }
  }
}

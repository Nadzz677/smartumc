import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/academics/academic_repository.dart';
import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_state.dart';
import '../../core/routing/role_application_shell.dart';
import '../student/demo/debug_student_demo.dart';
import '../student/settings/student_settings_controller.dart';
import '../student/student_application.dart';
import 'auth_status_screen.dart';
import 'debug_demo_persistence.dart';
import 'login_screen.dart';
import 'splash_screen.dart';
import 'web_portal_login_screen.dart';

/// Keeps every protected experience behind resolved Firebase identity,
/// trusted role claims, and an active matching user profile.
class AuthenticationGate extends StatefulWidget {
  const AuthenticationGate({
    required this.authService,
    required this.academicRepository,
    this.settingsController,
    this.statusTransitionDuration = Duration.zero,
    super.key,
  });

  final AuthService authService;
  final AcademicRepository academicRepository;
  final StudentSettingsController? settingsController;
  final Duration statusTransitionDuration;

  @override
  State<AuthenticationGate> createState() => _AuthenticationGateState();
}

class _AuthenticationGateState extends State<AuthenticationGate> {
  StreamSubscription<AuthState>? _subscription;
  Timer? _transitionTimer;
  AuthState _authState = const AuthLoading();
  bool _streamError = false;
  Widget? _transitionScreen;
  bool _debugDemoActive = false;

  @override
  void initState() {
    super.initState();
    _subscribeToAuth();
    if (kDebugMode) {
      unawaited(_restoreDebugDemo());
    }
  }

  Future<void> _restoreDebugDemo() async {
    final active = await loadDebugDemoActive();
    if (!mounted || !active) return;
    setState(() => _debugDemoActive = true);
  }

  @override
  void didUpdateWidget(covariant AuthenticationGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authService != widget.authService) {
      _transitionTimer?.cancel();
      _transitionScreen = null;
      _authState = const AuthLoading();
      _streamError = false;
      _subscribeToAuth();
    }
  }

  void _subscribeToAuth() {
    _subscription?.cancel();
    _subscription = widget.authService.authStateChanges.listen(
      _handleAuthState,
      onError: (_) {
        _transitionTimer?.cancel();
        if (!mounted) return;
        setState(() {
          _transitionScreen = null;
          _streamError = true;
        });
      },
    );
  }

  void _handleAuthState(AuthState nextState) {
    if (!mounted) return;
    final previous = _authState;
    _transitionTimer?.cancel();

    Widget? transition;
    if (widget.statusTransitionDuration > Duration.zero) {
      if (previous is Unauthenticated && nextState is Authenticated) {
        transition = const AuthStatusScreen.loginSuccess();
      } else if (previous is Authenticated && nextState is Unauthenticated) {
        transition = const AuthStatusScreen.logoutSuccess();
      }
    }

    setState(() {
      _authState = nextState;
      _streamError = false;
      _transitionScreen = transition;
    });

    if (transition != null) {
      _transitionTimer = Timer(widget.statusTransitionDuration, () {
        if (!mounted) return;
        setState(() => _transitionScreen = null);
      });
    }
  }

  void _enterDebugDemo() {
    if (!kDebugMode) return;
    unawaited(saveDebugDemoActive(true));
    setState(() => _debugDemoActive = true);
  }

  void _exitDebugDemo() {
    if (!mounted) return;
    unawaited(saveDebugDemoActive(false));
    setState(() => _debugDemoActive = false);
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kDebugMode && _debugDemoActive) {
      return StudentApplication(
        user: debugDemoStudentUser,
        authService: DebugDemoAuthService(onExitDemo: _exitDebugDemo),
        academicRepository: DebugDemoAcademicRepository(),
        attendanceRepository: DebugDemoAttendanceRepository(),
        portalRepository: const DebugDemoStudentPortalRepository(),
        settingsController: widget.settingsController,
      );
    }

    if (_transitionScreen != null) {
      return _transitionScreen!;
    }

    final state = _authState;
    if (state is Authenticated) {
      return RoleApplicationShell(
        user: state.user,
        authService: widget.authService,
        academicRepository: widget.academicRepository,
        settingsController: widget.settingsController,
      );
    }
    if (state is Unauthenticated) {
      if (kIsWeb) {
        return WebPortalLoginScreen(
          authService: widget.authService,
          message: state.message,
        );
      }
      return LoginScreen(
        authService: widget.authService,
        message: state.message,
        onEnterStudentDemo: kDebugMode ? _enterDebugDemo : null,
      );
    }
    if (state is AuthFailure || _streamError) {
      const errorMsg = 'Unable to verify your account. Please try again.';
      if (kIsWeb) {
        return WebPortalLoginScreen(
          authService: widget.authService,
          message: errorMsg,
        );
      }
      return LoginScreen(
        authService: widget.authService,
        message: errorMsg,
        onEnterStudentDemo: kDebugMode ? _enterDebugDemo : null,
      );
    }
    return const SplashScreen();
  }
}

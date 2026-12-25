import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/academics/academic_repository.dart';
import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_state.dart';
import '../../core/routing/role_application_shell.dart';
import '../student/settings/student_settings_controller.dart';
import 'auth_status_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _subscribeToAuth();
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

  @override
  void dispose() {
    _transitionTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget activeChild;
    final Key childKey;

    if (_transitionScreen != null) {
      childKey = const ValueKey('gate-transition');
      activeChild = _transitionScreen!;
    } else {
      final state = _authState;
      if (state is Authenticated) {
        childKey = ValueKey('gate-auth-${state.user.uid}');
        activeChild = RoleApplicationShell(
          user: state.user,
          authService: widget.authService,
          academicRepository: widget.academicRepository,
          settingsController: widget.settingsController,
        );
      } else if (state is Unauthenticated) {
        childKey = const ValueKey('gate-unauthenticated');
        activeChild = kIsWeb
            ? WebPortalLoginScreen(
                authService: widget.authService,
                message: state.message,
              )
            : LoginScreen(
                authService: widget.authService,
                message: state.message,
              );
      } else if (state is AuthFailure || _streamError) {
        const errorMsg = 'Unable to verify your account. Please try again.';
        childKey = const ValueKey('gate-failure');
        activeChild = kIsWeb
            ? WebPortalLoginScreen(
                authService: widget.authService,
                message: errorMsg,
              )
            : LoginScreen(
                authService: widget.authService,
                message: errorMsg,
              );
      } else {
        childKey = const ValueKey('gate-splash');
        activeChild = const SplashScreen();
      }
    }

    if (widget.statusTransitionDuration > Duration.zero) {
      return activeChild;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: KeyedSubtree(key: childKey, child: activeChild),
    );
  }
}

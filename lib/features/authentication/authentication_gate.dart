import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/academics/academic_repository.dart';
import '../../core/authentication/auth_service.dart';
import '../../core/authentication/auth_state.dart';
import '../../core/routing/role_application_shell.dart';
import '../student/demo/debug_student_demo.dart';
import '../student/student_application.dart';
import 'login_screen.dart';

/// Keeps every protected experience behind resolved Firebase identity,
/// trusted role claims, and an active matching user profile.
class AuthenticationGate extends StatefulWidget {
  const AuthenticationGate({
    required this.authService,
    required this.academicRepository,
    super.key,
  });

  final AuthService authService;
  final AcademicRepository academicRepository;

  @override
  State<AuthenticationGate> createState() => _AuthenticationGateState();
}

class _AuthenticationGateState extends State<AuthenticationGate> {
  bool _debugDemoActive = false;

  void _enterDebugDemo() {
    if (!kDebugMode) return;
    setState(() => _debugDemoActive = true);
  }

  void _exitDebugDemo() {
    if (!mounted) return;
    setState(() => _debugDemoActive = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: widget.authService.authStateChanges,
      initialData: const AuthLoading(),
      builder: (context, snapshot) {
        if (kDebugMode && _debugDemoActive) {
          return StudentApplication(
            user: debugDemoStudentUser,
            authService: DebugDemoAuthService(onExitDemo: _exitDebugDemo),
            academicRepository: DebugDemoAcademicRepository(),
            attendanceRepository: DebugDemoAttendanceRepository(),
          );
        }
        final state = snapshot.data;
        if (state is Authenticated) {
          return RoleApplicationShell(
            user: state.user,
            authService: widget.authService,
            academicRepository: widget.academicRepository,
          );
        }
        if (state is Unauthenticated) {
          return LoginScreen(
            authService: widget.authService,
            message: state.message,
            onEnterStudentDemo: kDebugMode ? _enterDebugDemo : null,
          );
        }
        if (state is AuthFailure || snapshot.hasError) {
          return LoginScreen(
            authService: widget.authService,
            message: 'Unable to verify your account. Please try again.',
            onEnterStudentDemo: kDebugMode ? _enterDebugDemo : null,
          );
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}

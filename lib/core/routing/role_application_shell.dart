import 'package:flutter/material.dart';

import '../../features/admin/admin_repository.dart';
import '../../features/admin/super_admin_web_application.dart';
import '../../features/lecturer/lecturer_attendance_repository.dart';
import '../../features/lecturer/lecturer_web_application.dart';
import '../../features/student/portal/student_portal_repository.dart';
import '../../features/student/settings/student_settings_controller.dart';
import '../../features/student/student_application.dart';
import '../academics/academic_models.dart';
import '../academics/academic_repository.dart';
import '../authentication/auth_service.dart';
import '../authentication/auth_user.dart';
import '../constants/user_role.dart';

/// Role destinations mounted only after trusted authentication resolves.
/// Routes each canonical role to its dedicated workspace:
/// - `student` -> `StudentApplication` (Android mobile)
/// - `lecturer` -> `LecturerWebApplication` (Lecturer web dashboard)
/// - `super_admin` -> `SuperAdminWebApplication` (Super Admin web portal)
class RoleApplicationShell extends StatelessWidget {
  const RoleApplicationShell({
    required this.user,
    required this.authService,
    required this.academicRepository,
    this.settingsController,
    this.portalRepository,
    this.initialTimetable,
    this.initialTimetableFuture,
    this.adminRepository,
    this.lecturerAttendanceRepository,
    super.key,
  });

  final AuthUser user;
  final AuthService authService;
  final AcademicRepository academicRepository;
  final StudentSettingsController? settingsController;
  final StudentPortalRepository? portalRepository;
  final AcademicLoadState<List<TimetableEntry>>? initialTimetable;
  final Future<AcademicLoadState<List<TimetableEntry>>>? initialTimetableFuture;
  final AdminRepository? adminRepository;
  final LecturerAttendanceRepository? lecturerAttendanceRepository;

  @override
  Widget build(BuildContext context) {
    return switch (user.role) {
      UserRole.student => StudentApplication(
        user: user,
        authService: authService,
        academicRepository: academicRepository,
        portalRepository: portalRepository,
        initialTimetable: initialTimetable,
        initialTimetableFuture: initialTimetableFuture,
        settingsController: settingsController,
      ),
      UserRole.lecturer => LecturerWebApplication(
        user: user,
        authService: authService,
        academicRepository: academicRepository,
        attendanceRepository: lecturerAttendanceRepository,
      ),
      UserRole.admin || UserRole.superAdmin => SuperAdminWebApplication(
        user: user,
        authService: authService,
        repository: adminRepository,
      ),
    };
  }
}

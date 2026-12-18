import 'qr_attendance_models.dart';

abstract interface class AttendanceRepository {
  Future<AttendanceSubmissionResult> submitQrAttendance({
    required String rawQrToken,
    PhysicalLocationEvidence? locationEvidence,
  });

  Future<StudentAttendanceHistoryResult> getStudentAttendanceHistory({
    String? semesterId,
  });
}

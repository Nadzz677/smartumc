import { getApps, initializeApp } from 'firebase-admin/app';

// Initialize the Admin SDK once for trusted backend modules.
// Supports both Firebase Cloud Functions and standalone Spark-mode server.ts.
if (getApps().length === 0) {
  initializeApp();
}

export {
  closeAttendanceSession,
  createAttendanceSession,
  getAttendanceQr,
  getLecturerSessionAttendance,
  getStudentAttendanceHistory,
  listLecturerAttendanceSessions,
  openAttendanceSession,
  submitAttendance,
} from './attendance';

export {
  createSyntheticAdmin,
  createSyntheticLecturer,
  createSyntheticStudent,
  deleteAdminAccount,
  getAdminDashboardOverview,
  getStudentProfile,
  listAuditLogs,
  listUsers,
  resetAdminPassword,
  updateStudentProfile,
  updateUserStatus,
} from './admin/users';

export {
  assignStudentEnrollment,
  submitSupportTicket,
  updateEnrollmentStatus,
  updateSupportTicket,
  upsertAcademicResult,
  upsertBulletin,
  upsertCalendarEvent,
  upsertCourse,
  upsertCourseOffering,
} from './admin/portal';

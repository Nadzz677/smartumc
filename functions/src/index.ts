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
  getLecturerOfferingStudents,
  getLecturerSessionAttendance,
  getStudentAttendanceHistory,
  listLecturerAttendanceSessions,
  openAttendanceSession,
  setLecturerStudentAttendance,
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
  resetUserPassword,
  updateStudentProfile,
  updateUserStatus,
} from './admin/users';

export {
  assignStudentEnrollment,
  deletePortalRecord,
  submitSupportTicket,
  updateEnrollmentStatus,
  updateSupportTicket,
  upsertAcademicResult,
  upsertBulletin,
  upsertCalendarEvent,
  upsertCourse,
  upsertCourseOffering,
} from './admin/portal';

import { initializeApp } from 'firebase-admin/app';

// Initialize the Admin SDK once for trusted backend modules.
// No callable operations are exposed until their authorization and data
// contracts have been reviewed and implemented.
initializeApp();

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

import {
  normalizeMatricNumber,
  normalizeStaffId,
  staffEmailAlias,
  studentEmailAlias,
} from '../authentication';

export type AdminErrorCode =
  | 'invalid-argument'
  | 'failed-precondition'
  | 'permission-denied'
  | 'not-found'
  | 'already-exists';

export class AdminDomainError extends Error {
  constructor(
    readonly code: AdminErrorCode,
    message: string,
  ) {
    super(message);
    this.name = 'AdminDomainError';
  }
}

const VALID_DAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'] as const;
const ACADEMIC_STATUSES = ['enrolled', 'on_leave', 'graduated', 'withdrawn'] as const;
const EMPLOYMENT_STATUSES = ['active', 'on_leave', 'inactive'] as const;
const BULLETIN_CATEGORIES = ['university', 'club', 'academic', 'general', 'examination', 'registration', 'system'] as const;
const ALLOWED_ATTACHMENT_MIMES = [
  'application/pdf',
  'image/jpeg',
  'image/png',
  'image/webp',
] as const;
const MAX_AVATAR_DATA_URL_LENGTH = 140_000;
const MAX_ATTACHMENT_BASE64_LENGTH = 980_000;
const BULLETIN_AUDIENCES = ['all_students', 'lecturers', 'all_users'] as const;
const BULLETIN_STATUSES = ['draft', 'scheduled', 'published', 'archived'] as const;
const CALENDAR_TYPES = ['examination', 'break', 'public_holiday', 'registration', 'academic'] as const;
const CALENDAR_STATUSES = ['draft', 'published', 'archived'] as const;
const RESULT_STATUSES = ['draft', 'published'] as const;
const TICKET_CATEGORIES = [
  'Account Access',
  'QR Attendance',
  'Registration',
  'User Roles',
  'Academic Results',
  'Technical',
  'Other',
] as const;
const TICKET_PRIORITIES = ['low', 'medium', 'high'] as const;
const TICKET_STATUSES = ['open', 'in_progress', 'resolved'] as const;

function invalid(message: string): never {
  throw new AdminDomainError('invalid-argument', message);
}

function asObject(value: unknown, label: string): Record<string, unknown> {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    return invalid(`${label} must be an object.`);
  }
  return value as Record<string, unknown>;
}

function requiredText(value: unknown, field: string, maxLen = 240): string {
  if (typeof value !== 'string') return invalid(`${field} is required.`);
  const trimmed = value.trim();
  if (!trimmed || trimmed.length > maxLen) {
    return invalid(`${field} must be between 1 and ${maxLen} characters.`);
  }
  return trimmed;
}

function requiredId(value: unknown, field: string): string {
  const trimmed = requiredText(value, field, 128);
  if (trimmed.includes('/')) return invalid(`${field} must not contain '/'.`);
  return trimmed;
}

function optionalText(value: unknown, maxLen = 240): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'string') return invalid('Expected text value.');
  const trimmed = value.trim();
  if (!trimmed) return null;
  if (trimmed.length > maxLen) return invalid(`Text exceeds maximum length (${maxLen}).`);
  return trimmed;
}

function validDateOnly(value: unknown, field: string): string {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value.trim())) {
    return invalid(`${field} must use YYYY-MM-DD.`);
  }
  const normalized = value.trim();
  const parsed = new Date(`${normalized}T00:00:00.000Z`);
  if (!Number.isFinite(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== normalized) {
    return invalid(`${field} is not a valid calendar date.`);
  }
  return normalized;
}

function validTime24(value: unknown, field: string): string {
  if (typeof value !== 'string' || !/^([01]\d|2[0-3]):[0-5]\d$/.test(value.trim())) {
    return invalid(`${field} must use 24-hour HH:MM format.`);
  }
  return value.trim();
}

function oneOf<T extends string>(value: unknown, allowed: readonly T[], field: string, fallback?: T): T {
  if (value === undefined || value === null || value === '') {
    if (fallback !== undefined) return fallback;
    return invalid(`${field} is required.`);
  }
  if (typeof value !== 'string' || !allowed.includes(value as T)) {
    return invalid(`${field} must be one of: ${allowed.join(', ')}.`);
  }
  return value as T;
}

export interface GuardianInfo {
  name: string | null;
  relationship: string | null;
  phone: string | null;
  email: string | null;
}

function parseGuardian(value: unknown): GuardianInfo | null {
  if (value === undefined || value === null) return null;
  const obj = asObject(value, 'guardian');
  const guardian: GuardianInfo = {
    name: optionalText(obj.name, 120),
    relationship: optionalText(obj.relationship, 60),
    phone: optionalText(obj.phone, 40),
    email: optionalText(obj.email, 160),
  };
  if (!guardian.name && !guardian.relationship && !guardian.phone && !guardian.email) {
    return null;
  }
  return guardian;
}

function parseAvatarDataUrl(value: unknown): string | null {
  if (value === undefined || value === null || value === '') return null;
  if (typeof value !== 'string') return invalid('avatarDataUrl must be a string.');
  const trimmed = value.trim();
  if (!trimmed) return null;
  if (trimmed.length > MAX_AVATAR_DATA_URL_LENGTH) {
    return invalid('Student avatar image is too large (max ~100 KB after compression).');
  }
  const validPrefix =
    trimmed.startsWith('data:image/jpeg;base64,') ||
    trimmed.startsWith('data:image/png;base64,') ||
    trimmed.startsWith('data:image/webp;base64,');
  if (!validPrefix) {
    return invalid('Student avatar must be a JPEG, PNG, or WebP image data URL.');
  }
  return trimmed;
}

export interface BulletinAttachmentInput {
  fileName: string;
  mimeType: string;
  type: 'pdf' | 'image';
  dataBase64: string | null;
  externalUrl: string | null;
}

function parseBulletinAttachment(value: unknown): BulletinAttachmentInput | null {
  if (value === undefined || value === null) return null;
  const obj = asObject(value, 'attachment');
  const fileName = requiredText(obj.fileName, 'attachment.fileName', 160);
  const mimeType = oneOf(obj.mimeType, ALLOWED_ATTACHMENT_MIMES, 'attachment.mimeType');
  const type: 'pdf' | 'image' = mimeType === 'application/pdf' ? 'pdf' : 'image';
  const dataBase64 = optionalText(obj.dataBase64, MAX_ATTACHMENT_BASE64_LENGTH);
  const externalUrl = optionalText(obj.externalUrl, 1000);
  if (!dataBase64 && !externalUrl) {
    return invalid('Bulletin attachment requires either uploaded file data or an external URL.');
  }
  if (externalUrl && !/^https?:\/\//i.test(externalUrl)) {
    return invalid('attachment.externalUrl must start with http:// or https://.');
  }
  return { fileName, mimeType, type, dataBase64, externalUrl };
}

export function validateCreateStudentInput(raw: unknown) {
  const data = asObject(raw, 'student');
  const displayName = requiredText(data.displayName, 'displayName', 120);
  let matricNumber: string;
  let loginEmail: string;
  try {
    matricNumber = normalizeMatricNumber(data.matricNumber);
    loginEmail = studentEmailAlias(matricNumber);
  } catch (err) {
    return invalid(err instanceof Error ? err.message : 'Enter a valid matric number.');
  }
  const password = typeof data.password === 'string' ? data.password : '';
  if (password.length < 6 || password.length > 128) {
    return invalid('Password must be between 6 and 128 characters.');
  }
  const status = oneOf(data.status, ['active', 'inactive'] as const, 'status', 'active');
  const academicStatus = oneOf(data.academicStatus, ACADEMIC_STATUSES, 'academicStatus', 'enrolled');

  return {
    displayName,
    matricNumber,
    loginEmail,
    password,
    status,
    contactEmail: optionalText(data.contactEmail, 160),
    phone: optionalText(data.phone, 40),
    icNumberMasked: optionalText(data.icNumberMasked, 32),
    programme: optionalText(data.programme, 120) ?? 'Diploma in Information Technology',
    academicStatus,
    currentSemesterId: optionalText(data.currentSemesterId, 64),
    sponsor: optionalText(data.sponsor, 160),
    guardian: parseGuardian(data.guardian),
    avatarDataUrl: parseAvatarDataUrl(data.avatarDataUrl),
  };
}

export function validateUpdateStudentProfileInput(raw: unknown) {
  const data = asObject(raw, 'studentProfile');
  const studentUid = requiredId(data.studentUid, 'studentUid');
  const fields: Record<string, unknown> = {};

  if (data.displayName !== undefined) {
    fields.displayName = requiredText(data.displayName, 'displayName', 120);
  }
  if (data.contactEmail !== undefined) fields.contactEmail = optionalText(data.contactEmail, 160);
  if (data.phone !== undefined) fields.phone = optionalText(data.phone, 40);
  if (data.icNumberMasked !== undefined) fields.icNumberMasked = optionalText(data.icNumberMasked, 32);
  if (data.programme !== undefined) fields.programme = optionalText(data.programme, 120);
  if (data.academicStatus !== undefined) {
    fields.academicStatus = oneOf(data.academicStatus, ACADEMIC_STATUSES, 'academicStatus');
  }
  if (data.currentSemesterId !== undefined) {
    fields.currentSemesterId = optionalText(data.currentSemesterId, 64);
  }
  if (data.sponsor !== undefined) fields.sponsor = optionalText(data.sponsor, 160);
  if (data.guardian !== undefined) fields.guardian = parseGuardian(data.guardian);
  if (data.avatarDataUrl !== undefined) {
    fields.avatarDataUrl = parseAvatarDataUrl(data.avatarDataUrl);
  }

  if (Object.keys(fields).length === 0) {
    return invalid('At least one profile field is required to update.');
  }

  return { studentUid, fields };
}

export function validateCreateLecturerInput(raw: unknown) {
  const data = asObject(raw, 'lecturer');
  const displayName = requiredText(data.displayName, 'displayName', 120);
  let normalizedStaffId: string;
  let loginEmail: string;
  try {
    normalizedStaffId = normalizeStaffId(data.staffId);
    loginEmail = staffEmailAlias(normalizedStaffId);
  } catch (err) {
    return invalid(err instanceof Error ? err.message : 'Enter a valid staff ID.');
  }
  const password = typeof data.password === 'string' ? data.password : '';
  if (password.length < 6 || password.length > 128) {
    return invalid('Password must be between 6 and 128 characters.');
  }
  const employmentStatus = oneOf(data.employmentStatus, EMPLOYMENT_STATUSES, 'employmentStatus', 'active');
  const accountStatus: 'active' | 'inactive' = employmentStatus === 'inactive' ? 'inactive' : 'active';
  const dateJoined = data.dateJoined ? validDateOnly(data.dateJoined, 'dateJoined') : null;

  return {
    displayName,
    staffId: normalizedStaffId.toUpperCase(),
    loginEmail,
    password,
    department: optionalText(data.department, 120) ?? 'Information Technology',
    contactEmail: optionalText(data.contactEmail, 160),
    employmentStatus,
    accountStatus,
    dateJoined,
  };
}

export function validateCourseInput(raw: unknown) {
  const data = asObject(raw, 'course');
  const courseName = requiredText(data.courseName, 'courseName', 160);
  const courseCode = optionalText(data.courseCode, 32);
  let creditHours: number | null = null;
  if (data.creditHours !== undefined && data.creditHours !== null && data.creditHours !== '') {
    const num = Number(data.creditHours);
    if (!Number.isFinite(num) || num < 0 || num > 120) {
      return invalid('creditHours must be a valid number between 0 and 120.');
    }
    creditHours = num;
  }
  const courseId = data.courseId
    ? requiredId(data.courseId, 'courseId')
    : courseCode
      ? courseCode.replace(/[^a-zA-Z0-9_-]/g, '')
      : courseName
          .toLowerCase()
          .replace(/[^a-z0-9]+/g, '-')
          .replace(/^-|-$/g, '')
          .slice(0, 64);

  if (!courseId) return invalid('Unable to derive a valid courseId.');

  return {
    courseId,
    courseCode,
    courseName,
    creditHours,
    programme: optionalText(data.programme, 120) ?? 'DIT',
    faculty: optionalText(data.faculty, 160) ?? 'Faculty of Computing & IT',
    programmeLevel: optionalText(data.programmeLevel, 64) ?? 'Diploma',
    status: oneOf(data.status, ['active', 'draft', 'archived'] as const, 'status', 'active'),
    description: optionalText(data.description, 500),
  };
}

export interface ValidatedScheduleSlot {
  scheduleDay: string;
  startTime: string;
  endTime: string;
  venue: string;
  slotStatus: 'confirmed' | 'tentative';
}

export function validateCourseOfferingInput(raw: unknown) {
  const data = asObject(raw, 'courseOffering');
  const courseId = requiredId(data.courseId, 'courseId');
  const semesterId = requiredId(data.semesterId, 'semesterId');
  const lecturerUid = requiredId(data.lecturerUid, 'lecturerUid');
  const groupId = requiredId(data.groupId, 'groupId');
  const offeringId = data.offeringId
    ? requiredId(data.offeringId, 'offeringId')
    : `${semesterId}_${courseId}_${groupId}`;

  if (!Array.isArray(data.schedule) || data.schedule.length === 0) {
    return invalid('At least one schedule slot is required.');
  }

  const schedule: ValidatedScheduleSlot[] = data.schedule.map((slotRaw) => {
    const slot = asObject(slotRaw, 'schedule slot');
    const scheduleDay = oneOf(slot.scheduleDay, VALID_DAYS, 'scheduleDay');
    const startTime = validTime24(slot.startTime, 'startTime');
    const endTime = validTime24(slot.endTime, 'endTime');
    if (endTime <= startTime) {
      return invalid('endTime must be later than startTime.');
    }
    const venue = requiredText(slot.venue, 'venue', 120);
    const slotStatus = oneOf(slot.slotStatus, ['confirmed', 'tentative'] as const, 'slotStatus', 'confirmed');
    return { scheduleDay, startTime, endTime, venue, slotStatus };
  });

  return { offeringId, courseId, semesterId, lecturerUid, groupId, schedule };
}

export interface ScheduleConflict {
  conflictingOfferingId: string;
  scheduleDay: string;
  startTime: string;
  endTime: string;
  reason: 'venue_conflict' | 'lecturer_conflict';
}

export function detectScheduleConflicts(
  candidate: {
    offeringId: string;
    lecturerUid: string;
    schedule: readonly { scheduleDay: string; startTime: string; endTime: string; venue: string }[];
  },
  existingOfferings: readonly {
    offeringId: string;
    lecturerUid: string;
    schedule: readonly { scheduleDay?: unknown; startTime?: unknown; endTime?: unknown; venue?: unknown }[];
  }[],
): ScheduleConflict[] {
  const conflicts: ScheduleConflict[] = [];
  for (const existing of existingOfferings) {
    if (existing.offeringId === candidate.offeringId) continue;
    for (const a of candidate.schedule) {
      for (const b of existing.schedule) {
        if (b.scheduleDay !== a.scheduleDay) continue;
        if (typeof b.startTime !== 'string' || typeof b.endTime !== 'string') continue;
        const overlaps = a.startTime < b.endTime && b.startTime < a.endTime;
        if (!overlaps) continue;
        if (typeof b.venue === 'string' && b.venue.trim().toLowerCase() === a.venue.trim().toLowerCase()) {
          conflicts.push({
            conflictingOfferingId: existing.offeringId,
            scheduleDay: a.scheduleDay,
            startTime: a.startTime,
            endTime: a.endTime,
            reason: 'venue_conflict',
          });
        } else if (existing.lecturerUid === candidate.lecturerUid) {
          conflicts.push({
            conflictingOfferingId: existing.offeringId,
            scheduleDay: a.scheduleDay,
            startTime: a.startTime,
            endTime: a.endTime,
            reason: 'lecturer_conflict',
          });
        }
      }
    }
  }
  return conflicts;
}

export function validateBulletinInput(raw: unknown) {
  const data = asObject(raw, 'bulletin');
  return {
    bulletinId: data.bulletinId ? requiredId(data.bulletinId, 'bulletinId') : null,
    title: requiredText(data.title, 'title', 180),
    body: requiredText(data.body, 'body', 4000),
    category: oneOf(data.category, BULLETIN_CATEGORIES, 'category', 'university'),
    audience: oneOf(data.audience, BULLETIN_AUDIENCES, 'audience', 'all_students'),
    authorLabel: optionalText(data.authorLabel, 120) ?? 'University Administration',
    status: oneOf(data.status, BULLETIN_STATUSES, 'status', 'draft'),
    publishDate: data.publishDate ? validDateOnly(data.publishDate, 'publishDate') : null,
    eventDate: optionalText(data.eventDate, 80),
    eventTime: optionalText(data.eventTime, 80),
    eventVenue: optionalText(data.eventVenue, 160),
    eventDeadline: optionalText(data.eventDeadline, 80),
    attachment: parseBulletinAttachment(data.attachment),
    removeAttachment: data.removeAttachment === true,
  };
}

export function validateCalendarEventInput(raw: unknown) {
  const data = asObject(raw, 'calendarEvent');
  const startDate = validDateOnly(data.startDate, 'startDate');
  const endDate = validDateOnly(data.endDate, 'endDate');
  if (endDate < startDate) {
    return invalid('endDate must be on or after startDate.');
  }
  return {
    eventId: data.eventId ? requiredId(data.eventId, 'eventId') : null,
    title: requiredText(data.title, 'title', 180),
    eventType: oneOf(data.eventType, CALENDAR_TYPES, 'eventType', 'academic'),
    startDate,
    endDate,
    academicSession: requiredText(data.academicSession, 'academicSession', 32),
    semesterId: optionalText(data.semesterId, 64),
    description: optionalText(data.description, 1000),
    status: oneOf(data.status, CALENDAR_STATUSES, 'status', 'draft'),
  };
}

export function academicResultDocumentId(semesterId: string, courseId: string, studentUid: string): string {
  return `${requiredId(semesterId, 'semesterId')}_${requiredId(courseId, 'courseId')}_${requiredId(studentUid, 'studentUid')}`;
}

export function validateAcademicResultInput(raw: unknown) {
  const data = asObject(raw, 'academicResult');
  const studentUid = requiredId(data.studentUid, 'studentUid');
  const semesterId = requiredId(data.semesterId, 'semesterId');
  const courseId = requiredId(data.courseId, 'courseId');
  const grade = requiredText(data.grade, 'grade', 8).toUpperCase();
  const gradePoint = Number(data.gradePoint);
  if (!Number.isFinite(gradePoint) || gradePoint < 0 || gradePoint > 4) {
    return invalid('gradePoint must be between 0.00 and 4.00.');
  }
  const status = oneOf(data.status, RESULT_STATUSES, 'status', 'draft');
  return { studentUid, semesterId, courseId, grade, gradePoint, status };
}

export function validateSupportTicketInput(raw: unknown) {
  const data = asObject(raw, 'supportTicket');
  const category = oneOf(data.category, TICKET_CATEGORIES, 'category', 'Technical');
  const description = requiredText(data.description, 'description', 2000);
  const subject = optionalText(data.subject, 160) ?? `${category} Issue`;
  const priority = oneOf(data.priority, TICKET_PRIORITIES, 'priority', 'medium');
  return { subject, category, description, priority };
}

export function validateUpdateSupportTicketInput(raw: unknown) {
  const data = asObject(raw, 'supportTicketUpdate');
  const ticketId = requiredId(data.ticketId, 'ticketId');
  const status = oneOf(data.status, TICKET_STATUSES, 'status');
  const priority = data.priority !== undefined ? oneOf(data.priority, TICKET_PRIORITIES, 'priority') : undefined;
  const resolutionNote = data.resolutionNote !== undefined ? optionalText(data.resolutionNote, 1000) : undefined;
  return { ticketId, status, priority, resolutionNote };
}

const DELETABLE_PORTAL_ENTITIES = [
  'course',
  'courseOffering',
  'bulletin',
  'calendarEvent',
  'academicResult',
] as const;

export type DeletablePortalEntity = (typeof DELETABLE_PORTAL_ENTITIES)[number];

export function validateDeletePortalRecordInput(raw: unknown): {
  entityType: DeletablePortalEntity;
  collectionName: string;
  recordId: string;
} {
  const data = asObject(raw, 'deletePortalRecord');
  const entityType = oneOf(data.entityType, DELETABLE_PORTAL_ENTITIES, 'entityType');
  const recordId = requiredId(data.recordId, 'recordId');
  const collectionByEntity: Record<DeletablePortalEntity, string> = {
    course: 'courses',
    courseOffering: 'courseOfferings',
    bulletin: 'bulletins',
    calendarEvent: 'calendarEvents',
    academicResult: 'academicResults',
  };
  return {
    entityType,
    collectionName: collectionByEntity[entityType],
    recordId,
  };
}

export function validateResetUserPasswordInput(raw: unknown): {
  targetUid: string;
  newPassword: string;
} {
  const data = asObject(raw, 'resetUserPassword');
  const targetUid = requiredId(data.targetUid, 'targetUid');
  const newPassword = typeof data.newPassword === 'string' ? data.newPassword : '';
  if (newPassword.trim().length < 6 || newPassword.length > 128) {
    return invalid('newPassword must be between 6 and 128 characters.');
  }
  return { targetUid, newPassword };
}

export function canResetTargetRole(callerRole: string, targetRole: unknown): boolean {
  if (targetRole === 'student' || targetRole === 'lecturer') {
    return callerRole === 'admin' || callerRole === 'super_admin';
  }
  if (targetRole === 'admin') {
    return callerRole === 'super_admin';
  }
  return false;
}

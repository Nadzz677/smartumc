import { randomBytes } from 'node:crypto';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { enrollmentDocumentId } from '../academics';
import { requireActiveIdentity } from '../authorization/guard';
import { recordAuditLog } from './audit';
import {
  AdminDomainError,
  academicResultDocumentId,
  detectScheduleConflicts,
  validateAcademicResultInput,
  validateBulletinInput,
  validateCalendarEventInput,
  validateCourseInput,
  validateCourseOfferingInput,
  validateDeletePortalRecordInput,
  validateSupportTicketInput,
  validateUpdateSupportTicketInput,
} from './domain';

const firestore = getFirestore();
const ADMIN_ROLES = ['admin', 'super_admin'] as const;

function rethrow(error: unknown): never {
  if (error instanceof HttpsError) throw error;
  if (error instanceof AdminDomainError) throw new HttpsError(error.code, error.message);
  throw new HttpsError('internal', 'Portal operation failed.');
}

function requiredId(value: unknown, field: string): string {
  if (typeof value !== 'string' || value.trim() === '' || value.includes('/')) {
    throw new HttpsError('invalid-argument', `${field} is required.`);
  }
  return value.trim();
}

export const upsertCourse = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateCourseInput(request.data);
    const ref = firestore.collection('courses').doc(input.courseId);
    const existing = await ref.get();
    const now = FieldValue.serverTimestamp();
    await ref.set(
      {
        courseCode: input.courseCode,
        courseName: input.courseName,
        creditHours: input.creditHours,
        programme: input.programme,
        faculty: input.faculty,
        programmeLevel: input.programmeLevel,
        status: input.status,
        description: input.description,
        confirmationStatus: input.courseCode ? 'confirmed_reference' : 'pending_confirmation',
        dataClassification: 'synthetic_demo',
        ...(existing.exists ? {} : { createdAt: now }),
        updatedAt: now,
      },
      { merge: true },
    );
    await recordAuditLog(caller, {
      action: 'upsert_course',
      targetType: 'course',
      targetId: input.courseId,
      summary: `${existing.exists ? 'Updated' : 'Created'} course ${input.courseCode ?? input.courseId} (${input.courseName})`,
    });
    return { courseId: input.courseId, created: !existing.exists };
  } catch (error) {
    return rethrow(error);
  }
});

export const upsertCourseOffering = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateCourseOfferingInput(request.data);

    const [courseDoc, semesterDoc, lecturerDoc, semesterOfferingsSnap] = await Promise.all([
      firestore.collection('courses').doc(input.courseId).get(),
      firestore.collection('semesters').doc(input.semesterId).get(),
      firestore.collection('users').doc(input.lecturerUid).get(),
      firestore.collection('courseOfferings').where('semesterId', '==', input.semesterId).get(),
    ]);

    if (!courseDoc.exists) throw new HttpsError('not-found', 'Course was not found.');
    if (!semesterDoc.exists) throw new HttpsError('not-found', 'Semester was not found.');
    if (
      !lecturerDoc.exists ||
      lecturerDoc.data()?.role !== 'lecturer' ||
      lecturerDoc.data()?.status !== 'active'
    ) {
      throw new HttpsError('failed-precondition', 'Assigned lecturer must be an active lecturer account.');
    }

    const course = courseDoc.data()!;
    const semester = semesterDoc.data()!;
    const lecturerName =
      typeof lecturerDoc.data()?.displayName === 'string'
        ? (lecturerDoc.data()!.displayName as string)
        : null;

    const existingOfferings = semesterOfferingsSnap.docs.map((doc) => ({
      offeringId: doc.id,
      lecturerUid: String(doc.data().lecturerUid ?? ''),
      schedule: Array.isArray(doc.data().schedule) ? doc.data().schedule : [],
    }));
    const conflicts = detectScheduleConflicts(
      {
        offeringId: input.offeringId,
        lecturerUid: input.lecturerUid,
        schedule: input.schedule,
      },
      existingOfferings,
    );

    const scheduleEntries = input.schedule.map((slot) => ({
      scheduleType: 'recurring_weekly',
      classDate: null,
      scheduleDay: slot.scheduleDay,
      courseCode: course.courseCode ?? null,
      courseName: course.courseName ?? input.courseId,
      groupId: input.groupId,
      startTime: slot.startTime,
      endTime: slot.endTime,
      venue: slot.venue,
      lecturerUid: input.lecturerUid,
      lecturerName,
      slotStatus: slot.slotStatus,
      attendanceStatus: null,
      notes: 'Synthetic timetable entry managed by Super Admin.',
    }));

    const ref = firestore.collection('courseOfferings').doc(input.offeringId);
    const existing = await ref.get();
    const now = FieldValue.serverTimestamp();

    await ref.set(
      {
        courseId: input.courseId,
        courseCode: course.courseCode ?? null,
        courseName: course.courseName ?? input.courseId,
        semesterId: input.semesterId,
        academicSession: semester.academicSession ?? '2026/2027',
        semesterNumber: semester.semesterNumber ?? 1,
        lecturerUid: input.lecturerUid,
        lecturerName,
        groupId: input.groupId,
        schedule: scheduleEntries,
        venue: scheduleEntries[0].venue,
        status: 'representative_synthetic',
        confirmationStatus: 'pending_official_offering',
        dataClassification: 'synthetic_demo',
        ...(existing.exists ? {} : { createdAt: now }),
        updatedAt: now,
      },
      { merge: true },
    );

    await recordAuditLog(caller, {
      action: 'upsert_course_offering',
      targetType: 'courseOffering',
      targetId: input.offeringId,
      summary: `${existing.exists ? 'Updated' : 'Created'} offering ${input.offeringId}`,
    });
    return { offeringId: input.offeringId, created: !existing.exists, conflicts };
  } catch (error) {
    return rethrow(error);
  }
});

export const assignStudentEnrollment = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const studentUid = requiredId(request.data?.studentUid, 'studentUid');
    const courseOfferingId = requiredId(request.data?.courseOfferingId, 'courseOfferingId');
    const status =
      request.data?.status === 'pending' || request.data?.status === 'enrolled'
        ? (request.data.status as 'enrolled' | 'pending')
        : 'enrolled';

    const [studentDoc, offeringDoc] = await Promise.all([
      firestore.collection('users').doc(studentUid).get(),
      firestore.collection('courseOfferings').doc(courseOfferingId).get(),
    ]);
    if (!studentDoc.exists || studentDoc.data()?.role !== 'student') {
      throw new HttpsError('not-found', 'Student account was not found.');
    }
    if (!offeringDoc.exists) {
      throw new HttpsError('not-found', 'Course offering was not found.');
    }
    const offering = offeringDoc.data()!;
    const enrollmentId = enrollmentDocumentId(courseOfferingId, studentUid);
    const ref = firestore.collection('enrollments').doc(enrollmentId);
    const existing = await ref.get();
    const now = FieldValue.serverTimestamp();

    await ref.set(
      {
        studentUid,
        courseOfferingId,
        courseId: offering.courseId,
        semesterId: offering.semesterId,
        academicSession: offering.academicSession ?? '2026/2027',
        groupId: offering.groupId,
        status,
        dataClassification: 'synthetic_demo',
        ...(existing.exists ? {} : { createdAt: now }),
        updatedAt: now,
      },
      { merge: true },
    );

    await recordAuditLog(caller, {
      action: 'assign_enrollment',
      targetType: 'enrollment',
      targetId: enrollmentId,
      summary: `Assigned student ${studentUid} to ${courseOfferingId} (${status})`,
    });
    return { enrollmentId, status, created: !existing.exists };
  } catch (error) {
    return rethrow(error);
  }
});

export const updateEnrollmentStatus = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const enrollmentId = requiredId(request.data?.enrollmentId, 'enrollmentId');
    const status = request.data?.status;
    if (status !== 'enrolled' && status !== 'pending' && status !== 'dropped' && status !== 'rejected') {
      throw new HttpsError('invalid-argument', 'status must be enrolled, pending, dropped, or rejected.');
    }
    const ref = firestore.collection('enrollments').doc(enrollmentId);
    const existing = await ref.get();
    if (!existing.exists) throw new HttpsError('not-found', 'Enrollment record was not found.');
    await ref.update({ status, updatedAt: FieldValue.serverTimestamp() });
    await recordAuditLog(caller, {
      action: 'update_enrollment_status',
      targetType: 'enrollment',
      targetId: enrollmentId,
      summary: `Updated enrollment ${enrollmentId} to ${status}`,
    });
    return { enrollmentId, status };
  } catch (error) {
    return rethrow(error);
  }
});

export const upsertBulletin = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateBulletinInput(request.data);
    const ref = input.bulletinId
      ? firestore.collection('bulletins').doc(input.bulletinId)
      : firestore.collection('bulletins').doc();
    const existing = input.bulletinId ? await ref.get() : null;
    const now = FieldValue.serverTimestamp();

    const attachmentRef = firestore.collection('bulletinAttachments').doc(ref.id);
    const existingData = existing?.exists ? existing.data() : null;

    let attachmentName = (existingData?.attachmentName as string | null) ?? null;
    let attachmentType = (existingData?.attachmentType as string | null) ?? null;
    let attachmentMimeType = (existingData?.attachmentMimeType as string | null) ?? null;
    let attachmentUrl = (existingData?.attachmentUrl as string | null) ?? null;
    let hasInlineAttachment = Boolean(existingData?.hasInlineAttachment);

    if (input.removeAttachment) {
      attachmentName = null;
      attachmentType = null;
      attachmentMimeType = null;
      attachmentUrl = null;
      hasInlineAttachment = false;
      await attachmentRef.delete().catch(() => {});
    } else if (input.attachment) {
      attachmentName = input.attachment.fileName;
      attachmentType = input.attachment.type;
      attachmentMimeType = input.attachment.mimeType;
      attachmentUrl = input.attachment.externalUrl;
      hasInlineAttachment = Boolean(input.attachment.dataBase64);
      if (input.attachment.dataBase64) {
        await attachmentRef.set(
          {
            bulletinId: ref.id,
            fileName: input.attachment.fileName,
            mimeType: input.attachment.mimeType,
            dataBase64: input.attachment.dataBase64,
            status: input.status,
            createdByUid: existing?.exists ? existingData?.createdByUid ?? caller.uid : caller.uid,
            dataClassification: 'synthetic_demo',
            ...(existing?.exists ? {} : { createdAt: now }),
            updatedAt: now,
          },
          { merge: true },
        );
      } else {
        await attachmentRef.delete().catch(() => {});
      }
    } else if (hasInlineAttachment) {
      // Keep attachment visibility in sync when a bulletin changes draft <-> published.
      await attachmentRef.set({ status: input.status, updatedAt: now }, { merge: true });
    }

    await ref.set(
      {
        title: input.title,
        body: input.body,
        category: input.category,
        audience: input.audience,
        authorLabel: input.authorLabel,
        status: input.status,
        publishDate: input.publishDate,
        eventDate: input.eventDate,
        eventTime: input.eventTime,
        eventVenue: input.eventVenue,
        eventDeadline: input.eventDeadline,
        attachmentName,
        attachmentType,
        attachmentMimeType,
        attachmentUrl,
        hasInlineAttachment,
        createdByUid: existing?.exists ? existingData?.createdByUid ?? caller.uid : caller.uid,
        dataClassification: 'synthetic_demo',
        ...(existing?.exists ? {} : { createdAt: now }),
        updatedAt: now,
      },
      { merge: true },
    );

    await recordAuditLog(caller, {
      action: 'upsert_bulletin',
      targetType: 'bulletin',
      targetId: ref.id,
      summary: `${existing?.exists ? 'Updated' : 'Created'} bulletin "${input.title}" (${input.status})`,
    });
    return { bulletinId: ref.id, status: input.status, created: !existing?.exists };
  } catch (error) {
    return rethrow(error);
  }
});

export const upsertCalendarEvent = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateCalendarEventInput(request.data);
    const ref = input.eventId
      ? firestore.collection('calendarEvents').doc(input.eventId)
      : firestore.collection('calendarEvents').doc();
    const existing = input.eventId ? await ref.get() : null;
    const now = FieldValue.serverTimestamp();

    await ref.set(
      {
        title: input.title,
        eventType: input.eventType,
        startDate: input.startDate,
        endDate: input.endDate,
        academicSession: input.academicSession,
        semesterId: input.semesterId,
        description: input.description,
        status: input.status,
        createdByUid: existing?.exists ? existing.data()?.createdByUid ?? caller.uid : caller.uid,
        dataClassification: 'synthetic_demo',
        ...(existing?.exists ? {} : { createdAt: now }),
        updatedAt: now,
      },
      { merge: true },
    );

    await recordAuditLog(caller, {
      action: 'upsert_calendar_event',
      targetType: 'calendarEvent',
      targetId: ref.id,
      summary: `${existing?.exists ? 'Updated' : 'Created'} calendar event "${input.title}" (${input.status})`,
    });
    return { eventId: ref.id, status: input.status, created: !existing?.exists };
  } catch (error) {
    return rethrow(error);
  }
});

export const upsertAcademicResult = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateAcademicResultInput(request.data);

    const [studentDoc, semesterDoc, courseDoc] = await Promise.all([
      firestore.collection('users').doc(input.studentUid).get(),
      firestore.collection('semesters').doc(input.semesterId).get(),
      firestore.collection('courses').doc(input.courseId).get(),
    ]);
    if (!studentDoc.exists || studentDoc.data()?.role !== 'student') {
      throw new HttpsError('not-found', 'Student account was not found.');
    }
    if (!semesterDoc.exists) throw new HttpsError('not-found', 'Semester was not found.');
    if (!courseDoc.exists) throw new HttpsError('not-found', 'Course was not found.');

    const course = courseDoc.data()!;
    const semester = semesterDoc.data()!;
    const resultId = academicResultDocumentId(input.semesterId, input.courseId, input.studentUid);
    const ref = firestore.collection('academicResults').doc(resultId);
    const existing = await ref.get();
    const now = FieldValue.serverTimestamp();

    await ref.set(
      {
        studentUid: input.studentUid,
        semesterId: input.semesterId,
        academicSession: semester.academicSession ?? '2026/2027',
        courseId: input.courseId,
        courseCode: course.courseCode ?? null,
        courseName: course.courseName ?? input.courseId,
        creditHours: course.creditHours ?? null,
        grade: input.grade,
        gradePoint: input.gradePoint,
        status: input.status,
        updatedByUid: caller.uid,
        dataClassification: 'synthetic_demo',
        ...(existing.exists ? {} : { createdAt: now }),
        updatedAt: now,
      },
      { merge: true },
    );

    await recordAuditLog(caller, {
      action: 'upsert_academic_result',
      targetType: 'academicResult',
      targetId: resultId,
      summary: `Recorded grade ${input.grade} (${input.status}) for ${resultId}`,
    });
    return { resultId, status: input.status, created: !existing.exists };
  } catch (error) {
    return rethrow(error);
  }
});

export const deletePortalRecord = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const { entityType, collectionName, recordId } = validateDeletePortalRecordInput(request.data);
    const ref = firestore.collection(collectionName).doc(recordId);
    const existing = await ref.get();
    if (!existing.exists) {
      throw new HttpsError('not-found', `${entityType} record was not found.`);
    }

    if (entityType === 'course') {
      const [offeringsSnap, enrollmentsSnap] = await Promise.all([
        firestore.collection('courseOfferings').where('courseId', '==', recordId).limit(1).get(),
        firestore.collection('enrollments').where('courseId', '==', recordId).limit(1).get(),
      ]);
      if (!offeringsSnap.empty || !enrollmentsSnap.empty) {
        throw new HttpsError(
          'failed-precondition',
          'Remove scheduled class slots and enrollments for this course before deleting it.',
        );
      }
    } else if (entityType === 'courseOffering') {
      const activeEnrollments = await firestore
        .collection('enrollments')
        .where('courseOfferingId', '==', recordId)
        .where('status', '==', 'enrolled')
        .limit(1)
        .get();
      if (!activeEnrollments.empty) {
        throw new HttpsError(
          'failed-precondition',
          'Drop active student enrollments for this class slot before deleting it.',
        );
      }
    }

    await ref.delete();
    if (entityType === 'bulletin') {
      await firestore.collection('bulletinAttachments').doc(recordId).delete().catch(() => {});
    }

    await recordAuditLog(caller, {
      action: `delete_${entityType}`,
      targetType: entityType,
      targetId: recordId,
      summary: `Deleted ${entityType} (${recordId})`,
    });

    return { entityType, recordId, deleted: true };
  } catch (error) {
    return rethrow(error);
  }
});

export const submitSupportTicket = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ['student', 'lecturer', 'admin', 'super_admin']);
    const input = validateSupportTicketInput(request.data);
    const ref = firestore.collection('supportTickets').doc();
    const suffix = randomBytes(2).toString('hex').toUpperCase();
    const ticketCode = `TCK-${suffix}`;
    const now = FieldValue.serverTimestamp();

    await ref.create({
      ticketCode,
      subject: input.subject,
      description: input.description,
      category: input.category,
      priority: input.priority,
      status: 'open',
      requesterUid: caller.uid,
      requesterName: typeof caller.profile.displayName === 'string' ? caller.profile.displayName : caller.uid,
      requesterRole: caller.role,
      resolutionNote: null,
      dataClassification: 'synthetic_demo',
      createdAt: now,
      updatedAt: now,
    });

    return { ticketId: ref.id, ticketCode, status: 'open' };
  } catch (error) {
    return rethrow(error);
  }
});

export const updateSupportTicket = onCall(async (request) => {
  try {
    const caller = await requireActiveIdentity(request, ADMIN_ROLES);
    const input = validateUpdateSupportTicketInput(request.data);
    const ref = firestore.collection('supportTickets').doc(input.ticketId);
    const existing = await ref.get();
    if (!existing.exists) throw new HttpsError('not-found', 'Support ticket was not found.');

    const updates: Record<string, unknown> = {
      status: input.status,
      updatedAt: FieldValue.serverTimestamp(),
    };
    if (input.priority !== undefined) updates.priority = input.priority;
    if (input.resolutionNote !== undefined) updates.resolutionNote = input.resolutionNote;

    await ref.update(updates);
    await recordAuditLog(caller, {
      action: 'update_support_ticket',
      targetType: 'supportTicket',
      targetId: input.ticketId,
      summary: `Updated support ticket ${input.ticketId} to ${input.status}`,
    });
    return { ticketId: input.ticketId, status: input.status };
  } catch (error) {
    return rethrow(error);
  }
});

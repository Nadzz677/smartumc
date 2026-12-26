import { createHash } from 'node:crypto';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { defineSecret } from 'firebase-functions/params';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { requireActiveIdentity as verifyActiveIdentity } from '../authorization/guard';
import {
  AttendanceDomainError,
  AttendanceIndicator,
  buildLocationEvidence,
  createQrToken,
  indicatorForSubmission,
  StudentHistoryRawRecord,
  StudentHistorySessionMeta,
  summarizeStudentAttendanceHistory,
  validateOccurrence,
  validateQrToken,
  validateQrMode,
  validateSessionMode,
} from './domain';

const qrSigningSecret = defineSecret('ATTENDANCE_QR_SIGNING_SECRET');
const firestore = getFirestore();

type Role = 'student' | 'lecturer';

async function requireActiveIdentity(
  request: Parameters<typeof verifyActiveIdentity>[0],
  role: Role,
): Promise<string> {
  const identity = await verifyActiveIdentity(request, [role]);
  return identity.uid;
}

function requiredString(value: unknown, field: string): string {
  if (typeof value !== 'string' || value.trim() === '' || value.includes('/')) {
    throw new HttpsError('invalid-argument', `${field} is required.`);
  }
  return value.trim();
}

function rethrow(error: unknown): never {
  if (error instanceof HttpsError) throw error;
  if (error instanceof AttendanceDomainError) throw new HttpsError(error.code, error.message);
  throw new HttpsError('internal', 'Attendance operation failed.');
}

export const createAttendanceSession = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const offeringId = requiredString(request.data?.courseOfferingId, 'courseOfferingId');
    const attendanceMode = validateSessionMode(request.data?.attendanceMode);
    const qrMode = validateQrMode(request.data?.qrMode);
    const offeringSnapshot = await firestore.collection('courseOfferings').doc(offeringId).get();
    if (!offeringSnapshot.exists) throw new HttpsError('not-found', 'Course offering was not found.');
    const offering = offeringSnapshot.data()!;
    if (offering.lecturerUid !== lecturerUid) {
      throw new HttpsError('permission-denied', 'The lecturer is not assigned to this course offering.');
    }
    if (typeof offering.semesterId !== 'string' || offering.semesterId === '') {
      throw new HttpsError('failed-precondition', 'The offering has no valid semester reference.');
    }
    const semesterSnapshot = await firestore.collection('semesters').doc(offering.semesterId).get();
    if (!semesterSnapshot.exists) throw new HttpsError('failed-precondition', 'The offering semester does not exist.');
    const occurrence = validateOccurrence(request.data?.occurrence, offering, semesterSnapshot.data()!);
    const reference = firestore.collection('attendanceSessions').doc();
    const now = FieldValue.serverTimestamp();
    await reference.create({
      courseOfferingId: offeringId,
      semesterId: offering.semesterId,
      lecturerUid,
      attendanceMode,
      qrMode,
      status: 'created',
      occurrence,
      createdAt: now,
      openedAt: null,
      closedAt: null,
      dataClassification: offering.dataClassification === 'synthetic_demo' ? 'synthetic_demo' : null,
    });
    return { sessionId: reference.id, status: 'created', occurrence };
  } catch (error) {
    return rethrow(error);
  }
});

export const openAttendanceSession = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const sessionId = requiredString(request.data?.sessionId, 'sessionId');
    const reference = firestore.collection('attendanceSessions').doc(sessionId);
    await firestore.runTransaction(async (transaction) => {
      const snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw new HttpsError('not-found', 'Attendance session was not found.');
      const session = snapshot.data()!;
      if (session.lecturerUid !== lecturerUid) throw new HttpsError('permission-denied', 'This session belongs to another lecturer.');
      if (session.status !== 'created') throw new HttpsError('failed-precondition', 'Only a newly created session can be opened.');
      transaction.update(reference, { status: 'open', openedAt: FieldValue.serverTimestamp() });
    });
    return { sessionId, status: 'open' };
  } catch (error) {
    return rethrow(error);
  }
});

export const closeAttendanceSession = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const sessionId = requiredString(request.data?.sessionId, 'sessionId');
    const reference = firestore.collection('attendanceSessions').doc(sessionId);
    await firestore.runTransaction(async (transaction) => {
      const snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw new HttpsError('not-found', 'Attendance session was not found.');
      const session = snapshot.data()!;
      if (session.lecturerUid !== lecturerUid) throw new HttpsError('permission-denied', 'This session belongs to another lecturer.');
      if (session.status !== 'open' && session.status !== 'created') {
        throw new HttpsError('failed-precondition', 'Attendance session is already closed.');
      }
      transaction.update(reference, { status: 'closed', closedAt: FieldValue.serverTimestamp() });
    });
    return { sessionId, status: 'closed' };
  } catch (error) {
    return rethrow(error);
  }
});

export const getAttendanceQr = onCall({ secrets: [qrSigningSecret] }, async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const sessionId = requiredString(request.data?.sessionId, 'sessionId');
    const snapshot = await firestore.collection('attendanceSessions').doc(sessionId).get();
    if (!snapshot.exists) throw new HttpsError('not-found', 'Attendance session was not found.');
    const session = snapshot.data()!;
    if (session.lecturerUid !== lecturerUid) throw new HttpsError('permission-denied', 'This session belongs to another lecturer.');
    if (session.status !== 'open') throw new HttpsError('failed-precondition', 'QR codes are available only for open sessions.');
    if (session.qrMode !== 'static' && session.qrMode !== 'dynamic') {
      throw new HttpsError('failed-precondition', 'Session QR configuration is invalid.');
    }
    const now = Date.now();
    const qr = createQrToken(sessionId, session.qrMode, qrSigningSecret.value(), now);
    return { sessionId, mode: session.qrMode, token: qr.token, validUntil: qr.validUntil };
  } catch (error) {
    return rethrow(error);
  }
});

export const submitAttendance = onCall({ secrets: [qrSigningSecret] }, async (request) => {
  try {
    const studentUid = await requireActiveIdentity(request, 'student');
    const sessionId = requiredString(request.data?.sessionId, 'sessionId');
    const token = request.data?.qrToken;
    if (typeof token !== 'string') throw new HttpsError('invalid-argument', 'qrToken is required.');
    const reference = firestore.collection('attendanceSessions').doc(sessionId);
    const now = Date.now();
    const secret = qrSigningSecret.value();
    const outcome = await firestore.runTransaction(async (transaction) => {
      const sessionSnapshot = await transaction.get(reference);
      if (!sessionSnapshot.exists) throw new HttpsError('not-found', 'Attendance session was not found.');
      const session = sessionSnapshot.data()!;
      if (session.status !== 'open') throw new HttpsError('failed-precondition', 'Attendance session is not open.');
      if (session.qrMode !== 'static' && session.qrMode !== 'dynamic') {
        throw new HttpsError('failed-precondition', 'Session QR configuration is invalid.');
      }
      if (!validateQrToken(token, sessionId, session.qrMode, secret, now)) {
        throw new HttpsError('permission-denied', 'QR token is invalid or expired.');
      }
      const offeringId = requiredString(session.courseOfferingId, 'courseOfferingId');
      const offeringReference = firestore.collection('courseOfferings').doc(offeringId);
      const enrollmentReference = firestore.collection('enrollments').doc(`${offeringId}_${studentUid}`);
      const recordReference = firestore.collection('attendanceRecords').doc(`${sessionId}_${studentUid}`);
      const [offeringSnapshot, enrollmentSnapshot, recordSnapshot] = await Promise.all([
        transaction.get(offeringReference),
        transaction.get(enrollmentReference),
        transaction.get(recordReference),
      ]);
      if (!offeringSnapshot.exists || offeringSnapshot.data()!.semesterId !== session.semesterId) {
        throw new HttpsError('failed-precondition', 'The session course offering is no longer valid.');
      }
      const offering = offeringSnapshot.data()!;
      if (offering.groupId !== session.occurrence?.groupId) {
        throw new HttpsError('failed-precondition', 'The session offering group no longer matches its occurrence.');
      }
      if (!enrollmentSnapshot.exists) throw new HttpsError('permission-denied', 'The student is not enrolled in this offering.');
      const enrollment = enrollmentSnapshot.data()!;
      if (
        enrollment.studentUid !== studentUid || enrollment.courseOfferingId !== offeringId ||
        enrollment.courseId !== offering.courseId || enrollment.semesterId !== session.semesterId ||
        enrollment.groupId !== offering.groupId ||
        enrollment.status !== 'enrolled'
      ) {
        throw new HttpsError('permission-denied', 'The student is not eligible for this session.');
      }
      if (recordSnapshot.exists) throw new HttpsError('already-exists', 'Attendance has already been submitted for this session.');

      const attendanceMode = validateSessionMode(session.attendanceMode);
      const locationEvidence = buildLocationEvidence(attendanceMode, request.data?.locationEvidence, now);
      transaction.create(recordReference, {
        sessionId,
        courseOfferingId: offeringId,
        semesterId: session.semesterId,
        studentUid,
        groupId: enrollment.groupId,
        submissionStatus: 'submitted',
        scanAt: FieldValue.serverTimestamp(),
        qrMode: session.qrMode,
        qrTokenDigest: createHash('sha256').update(token).digest('hex'),
        attendanceMode,
        locationEvidence,
        displayIndicator: indicatorForSubmission(attendanceMode, locationEvidence),
        lecturerJudgement: { status: 'pending', reviewedByUid: null, reviewedAt: null },
      });
      return { sessionId, submissionStatus: 'submitted', locationEvidenceStatus: locationEvidence.status };
    });
    return outcome;
  } catch (error) {
    return rethrow(error);
  }
});

export const getLecturerSessionAttendance = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const sessionId = requiredString(request.data?.sessionId, 'sessionId');
    const sessionSnapshot = await firestore.collection('attendanceSessions').doc(sessionId).get();
    if (!sessionSnapshot.exists) throw new HttpsError('not-found', 'Attendance session was not found.');
    const session = sessionSnapshot.data()!;
    if (session.lecturerUid !== lecturerUid) throw new HttpsError('permission-denied', 'This session belongs to another lecturer.');
    const offeringSnapshot = await firestore.collection('courseOfferings').doc(requiredString(session.courseOfferingId, 'courseOfferingId')).get();
    if (!offeringSnapshot.exists || offeringSnapshot.data()!.lecturerUid !== lecturerUid) {
      throw new HttpsError('permission-denied', 'The lecturer is no longer assigned to this offering.');
    }
    const offeringId = session.courseOfferingId as string;
    const enrollmentsSnapshot = await firestore.collection('enrollments')
      .where('courseOfferingId', '==', offeringId)
      .get();
    const rows = await Promise.all(enrollmentsSnapshot.docs
      .filter((document) => {
        const enrollment = document.data();
        return enrollment.status === 'enrolled'
          && enrollment.semesterId === session.semesterId
          && enrollment.groupId === offeringSnapshot.data()!.groupId
          && typeof enrollment.studentUid === 'string';
      })
      .map(async (enrollmentDoc) => {
      const enrollment = enrollmentDoc.data();
      const studentUid = enrollment.studentUid as string;
      const [recordSnapshot, profileSnapshot] = await Promise.all([
        firestore.collection('attendanceRecords').doc(`${sessionId}_${studentUid}`).get(),
        firestore.collection('users').doc(studentUid).get(),
      ]);
      const record = recordSnapshot.data();
      const profile = profileSnapshot.data();
      const recordSubmissionStatus =
        typeof record?.submissionStatus === 'string'
          ? record.submissionStatus
          : record
            ? 'submitted'
            : session.status === 'closed'
              ? 'not_submitted'
              : 'pending';
      const displayIndicator = record
        ? ((record.displayIndicator as 'green' | 'yellow' | 'red' | null) ?? null)
        : session.status === 'closed'
          ? 'red'
          : null;
      const indicatorContext = record
        ? recordSubmissionStatus === 'not_submitted'
          ? 'marked_absent_by_lecturer'
          : session.attendanceMode === 'online'
            ? 'not_applicable_online'
            : displayIndicator === null
              ? 'location_outcome_unmapped'
              : 'submitted'
        : session.status === 'closed'
          ? 'closed_without_submission'
          : 'awaiting_submission';
      return {
        studentUid,
        displayName: typeof profile?.displayName === 'string' ? profile.displayName : null,
        matricNumber: typeof profile?.matricNumber === 'string' ? profile.matricNumber : null,
        enrollmentEligible: enrollment.status === 'enrolled',
        attendanceSubmissionStatus: recordSubmissionStatus,
        scanAt: record?.scanAt?.toDate?.().toISOString() ?? null,
        locationEvidence: record?.locationEvidence ?? null,
        displayIndicator,
        indicatorContext,
        lecturerJudgement: record?.lecturerJudgement ?? null,
      };
    }));
    rows.sort((a, b) => (a.displayName ?? a.studentUid).localeCompare(b.displayName ?? b.studentUid));
    return { sessionId, status: session.status, attendanceMode: session.attendanceMode, students: rows };
  } catch (error) {
    return rethrow(error);
  }
});

export const listLecturerAttendanceSessions = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const offeringFilter =
      typeof request.data?.courseOfferingId === 'string' && request.data.courseOfferingId.trim() !== ''
        ? request.data.courseOfferingId.trim()
        : null;
    const snapshot = await firestore
      .collection('attendanceSessions')
      .where('lecturerUid', '==', lecturerUid)
      .get();

    const sessions = snapshot.docs
      .filter((doc) => !offeringFilter || doc.data().courseOfferingId === offeringFilter)
      .map((doc) => {
        const data = doc.data();
        return {
          sessionId: doc.id,
          courseOfferingId: data.courseOfferingId ?? null,
          semesterId: data.semesterId ?? null,
          attendanceMode: data.attendanceMode ?? null,
          qrMode: data.qrMode ?? null,
          status: data.status ?? null,
          occurrence: data.occurrence ?? null,
          createdAt: data.createdAt?.toDate?.().toISOString() ?? null,
          openedAt: data.openedAt?.toDate?.().toISOString() ?? null,
          closedAt: data.closedAt?.toDate?.().toISOString() ?? null,
        };
      })
      .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));

    return { sessions };
  } catch (error) {
    return rethrow(error);
  }
});

export const getLecturerOfferingStudents = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const offeringId = requiredString(request.data?.courseOfferingId, 'courseOfferingId');
    const offeringSnapshot = await firestore.collection('courseOfferings').doc(offeringId).get();
    if (!offeringSnapshot.exists) throw new HttpsError('not-found', 'Course offering was not found.');
    const offering = offeringSnapshot.data()!;
    if (offering.lecturerUid !== lecturerUid) {
      throw new HttpsError('permission-denied', 'The lecturer is not assigned to this course offering.');
    }

    const enrollmentsSnapshot = await firestore
      .collection('enrollments')
      .where('courseOfferingId', '==', offeringId)
      .get();

    const students = await Promise.all(
      enrollmentsSnapshot.docs
        .filter((doc) => {
          const data = doc.data();
          return (
            data.status === 'enrolled' &&
            data.semesterId === offering.semesterId &&
            data.groupId === offering.groupId &&
            typeof data.studentUid === 'string'
          );
        })
        .map(async (enrollmentDoc) => {
          const enrollment = enrollmentDoc.data();
          const studentUid = enrollment.studentUid as string;
          const profileSnap = await firestore.collection('users').doc(studentUid).get();
          const profile = profileSnap.data();
          return {
            studentUid,
            displayName: typeof profile?.displayName === 'string' ? profile.displayName : 'Student',
            matricNumber: typeof profile?.matricNumber === 'string' ? profile.matricNumber : '-',
            contactEmail: typeof profile?.contactEmail === 'string' ? profile.contactEmail : null,
            programme: typeof profile?.programme === 'string' ? profile.programme : 'Diploma in Information Technology',
            status: typeof profile?.status === 'string' ? profile.status : 'active',
          };
        }),
    );

    students.sort((a, b) => a.displayName.localeCompare(b.displayName));
    return { courseOfferingId: offeringId, students };
  } catch (error) {
    return rethrow(error);
  }
});

export const setLecturerStudentAttendance = onCall(async (request) => {
  try {
    const lecturerUid = await requireActiveIdentity(request, 'lecturer');
    const sessionId = requiredString(request.data?.sessionId, 'sessionId');
    const studentUid = requiredString(request.data?.studentUid, 'studentUid');
    const attended = request.data?.attended;
    if (typeof attended !== 'boolean') {
      throw new HttpsError('invalid-argument', 'attended must be a boolean.');
    }
    const rawNote = request.data?.note;
    const note =
      typeof rawNote === 'string' && rawNote.trim().length > 0
        ? rawNote.trim().slice(0, 200)
        : null;

    const sessionRef = firestore.collection('attendanceSessions').doc(sessionId);
    const result = await firestore.runTransaction(async (transaction) => {
      const sessionSnap = await transaction.get(sessionRef);
      if (!sessionSnap.exists) throw new HttpsError('not-found', 'Attendance session was not found.');
      const session = sessionSnap.data()!;
      if (session.lecturerUid !== lecturerUid) {
        throw new HttpsError('permission-denied', 'This session belongs to another lecturer.');
      }

      const offeringId = requiredString(session.courseOfferingId, 'courseOfferingId');
      const offeringRef = firestore.collection('courseOfferings').doc(offeringId);
      const enrollmentRef = firestore.collection('enrollments').doc(`${offeringId}_${studentUid}`);
      const recordRef = firestore.collection('attendanceRecords').doc(`${sessionId}_${studentUid}`);

      const [offeringSnap, enrollmentSnap, recordSnap] = await Promise.all([
        transaction.get(offeringRef),
        transaction.get(enrollmentRef),
        transaction.get(recordRef),
      ]);

      if (!offeringSnap.exists || offeringSnap.data()!.lecturerUid !== lecturerUid) {
        throw new HttpsError('permission-denied', 'The lecturer is not assigned to this course offering.');
      }
      const offering = offeringSnap.data()!;
      if (!enrollmentSnap.exists) {
        throw new HttpsError('permission-denied', 'The student is not enrolled in this course offering.');
      }
      const enrollment = enrollmentSnap.data()!;
      if (
        enrollment.studentUid !== studentUid ||
        enrollment.courseOfferingId !== offeringId ||
        enrollment.semesterId !== session.semesterId ||
        enrollment.groupId !== offering.groupId ||
        enrollment.status !== 'enrolled'
      ) {
        throw new HttpsError('permission-denied', 'The student is not eligible for this session.');
      }

      const attendanceMode = validateSessionMode(session.attendanceMode);
      const existing = recordSnap.exists ? recordSnap.data()! : null;
      const now = FieldValue.serverTimestamp();

      if (attended) {
        const preservedIndicator =
          existing?.displayIndicator === 'green' || existing?.displayIndicator === 'yellow'
            ? existing.displayIndicator
            : attendanceMode === 'online'
              ? null
              : 'green';
        const preservedEvidence = existing?.locationEvidence ?? {
          status: 'not_required',
          source: 'not_applicable',
          reliability: 'not_applicable',
        };
        const payload = {
          sessionId,
          courseOfferingId: offeringId,
          semesterId: session.semesterId,
          studentUid,
          groupId: enrollment.groupId,
          submissionStatus: 'submitted',
          scanAt: existing?.scanAt ?? now,
          qrMode: session.qrMode,
          attendanceMode,
          locationEvidence: preservedEvidence,
          displayIndicator: preservedIndicator,
          lecturerJudgement: {
            status: 'marked_present',
            reviewedByUid: lecturerUid,
            reviewedAt: now,
            note: note ?? 'Marked attended by lecturer',
          },
        };
        if (recordSnap.exists) {
          transaction.update(recordRef, payload);
        } else {
          transaction.create(recordRef, payload);
        }
        return {
          sessionId,
          studentUid,
          attended: true,
          submissionStatus: 'submitted',
          displayIndicator: preservedIndicator,
          lecturerJudgementStatus: 'marked_present',
        };
      }

      const absentPayload = {
        sessionId,
        courseOfferingId: offeringId,
        semesterId: session.semesterId,
        studentUid,
        groupId: enrollment.groupId,
        submissionStatus: 'not_submitted',
        scanAt: null,
        qrMode: session.qrMode,
        attendanceMode,
        locationEvidence: existing?.locationEvidence ?? null,
        displayIndicator: 'red',
        lecturerJudgement: {
          status: 'marked_absent',
          reviewedByUid: lecturerUid,
          reviewedAt: now,
          note: note ?? 'Marked not attended by lecturer',
        },
      };
      if (recordSnap.exists) {
        transaction.update(recordRef, absentPayload);
      } else {
        transaction.create(recordRef, absentPayload);
      }
      return {
        sessionId,
        studentUid,
        attended: false,
        submissionStatus: 'not_submitted',
        displayIndicator: 'red',
        lecturerJudgementStatus: 'marked_absent',
      };
    });

    return result;
  } catch (error) {
    return rethrow(error);
  }
});

export const getStudentAttendanceHistory = onCall(async (request) => {
  try {
    const studentUid = await requireActiveIdentity(request, 'student');
    const semesterFilter =
      typeof request.data?.semesterId === 'string' && request.data.semesterId.trim() !== ''
        ? request.data.semesterId.trim()
        : null;

    const [enrollmentsSnapshot, recordsSnapshot] = await Promise.all([
      firestore.collection('enrollments').where('studentUid', '==', studentUid).get(),
      firestore.collection('attendanceRecords').where('studentUid', '==', studentUid).get(),
    ]);

    const activeEnrollments = enrollmentsSnapshot.docs
      .map((doc) => doc.data())
      .filter(
        (enrollment) =>
          enrollment.status === 'enrolled' &&
          typeof enrollment.courseOfferingId === 'string' &&
          (!semesterFilter || enrollment.semesterId === semesterFilter),
      );

    if (activeEnrollments.length === 0) {
      return {
        summary: { verifiedCount: 0, unverifiedCount: 0, missingCount: 0 },
        records: [],
      };
    }

    const offeringIds = [...new Set(activeEnrollments.map((e) => e.courseOfferingId as string))];
    const courseIds = [...new Set(activeEnrollments.map((e) => e.courseId as string).filter(Boolean))];

    const [courseDocs, sessionSnapshots] = await Promise.all([
      Promise.all(courseIds.map((id) => firestore.collection('courses').doc(id).get())),
      Promise.all(
        offeringIds.map((offeringId) =>
          firestore.collection('attendanceSessions').where('courseOfferingId', '==', offeringId).get(),
        ),
      ),
    ]);

    const courseById = new Map<string, Record<string, unknown>>();
    for (const doc of courseDocs) {
      if (doc.exists) courseById.set(doc.id, doc.data()!);
    }

    const offeringCourseId = new Map<string, string>();
    for (const enrollment of activeEnrollments) {
      if (typeof enrollment.courseOfferingId === 'string' && typeof enrollment.courseId === 'string') {
        offeringCourseId.set(enrollment.courseOfferingId, enrollment.courseId);
      }
    }

    const enrolledSessions: StudentHistorySessionMeta[] = [];
    for (const snap of sessionSnapshots) {
      for (const doc of snap.docs) {
        const session = doc.data();
        const offeringId = typeof session.courseOfferingId === 'string' ? session.courseOfferingId : '';
        const courseId = offeringCourseId.get(offeringId) ?? '';
        const course = courseById.get(courseId);
        const occurrence = (session.occurrence ?? {}) as Record<string, unknown>;
        enrolledSessions.push({
          sessionId: doc.id,
          courseOfferingId: offeringId,
          courseCode: typeof course?.courseCode === 'string' ? course.courseCode : null,
          courseName: typeof course?.courseName === 'string' ? course.courseName : courseId || 'Course',
          semesterId: typeof session.semesterId === 'string' ? session.semesterId : '',
          groupId: typeof occurrence.groupId === 'string' ? occurrence.groupId : '',
          attendanceMode: typeof session.attendanceMode === 'string' ? session.attendanceMode : 'physical',
          status: typeof session.status === 'string' ? session.status : 'created',
          classDate: typeof occurrence.classDate === 'string' ? occurrence.classDate : '',
          startTime: typeof occurrence.startTime === 'string' ? occurrence.startTime : '',
          endTime: typeof occurrence.endTime === 'string' ? occurrence.endTime : '',
          venue: typeof occurrence.venue === 'string' ? occurrence.venue : '',
        });
      }
    }

    const rawRecords: StudentHistoryRawRecord[] = recordsSnapshot.docs.map((doc) => {
      const data = doc.data();
      const judgement = data.lecturerJudgement as Record<string, unknown> | undefined;
      return {
        sessionId: typeof data.sessionId === 'string' ? data.sessionId : '',
        displayIndicator: (data.displayIndicator as AttendanceIndicator) ?? null,
        submissionStatus: typeof data.submissionStatus === 'string' ? data.submissionStatus : 'submitted',
        scanAt: data.scanAt?.toDate?.().toISOString() ?? null,
        lecturerJudgementStatus: typeof judgement?.status === 'string' ? judgement.status : 'pending',
      };
    });

    return summarizeStudentAttendanceHistory(enrolledSessions, rawRecords);
  } catch (error) {
    return rethrow(error);
  }
});

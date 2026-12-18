const test = require('node:test');
const assert = require('node:assert/strict');
const { initializeApp, getApps, deleteApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');

const projectId = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST || '';
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST || '';
const loopback = (host) => /^(127\.0\.0\.1|localhost|\[::1\]):\d+$/.test(host);
if (projectId !== 'demo-smartumc' || !loopback(authHost) || !loopback(firestoreHost)) {
  throw new Error('Admin integration tests require local Auth and Firestore emulators on demo-smartumc.');
}
const functionsHost = process.env.SMARTUMC_FUNCTIONS_EMULATOR_HOST || '127.0.0.1:5001';
if (!loopback(functionsHost)) throw new Error('Admin tests require a loopback Functions Emulator endpoint.');

const runId = Date.now().toString();
const app = getApps()[0] ?? initializeApp({ projectId }, `smartumc-admin-${runId}`);
const auth = getAuth(app);
const db = getFirestore(app);
const password = 'Synthetic-Only-2026';

const createdUids = [];
const createdDocs = [];

async function seedIdentity(role, email, displayName, extra = {}) {
  const user = await auth.createUser({ email, password, displayName });
  await auth.setCustomUserClaims(user.uid, { role, active: true });
  await db.collection('users').doc(user.uid).set({
    role,
    status: 'active',
    email,
    displayName,
    dataClassification: 'synthetic_demo',
    ...extra,
  });
  createdUids.push(user.uid);
  return user;
}

async function signIn(email, pw = password) {
  const response = await fetch(
    `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake-api-key`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password: pw, returnSecureToken: true }),
    },
  );
  const body = await response.json();
  assert.equal(response.status, 200, JSON.stringify(body));
  return body.idToken;
}

function errorCode(error) {
  return error?.body?.error?.status?.toLowerCase().replaceAll('_', '-') ?? '';
}

async function call(name, data, token) {
  const response = await fetch(`http://${functionsHost}/${projectId}/us-central1/${name}`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: JSON.stringify({ data }),
  });
  const body = await response.json();
  if (!response.ok || body.error) {
    const error = new Error(body.error?.message ?? `Functions emulator returned HTTP ${response.status}.`);
    error.body = body;
    error.httpStatus = response.status;
    throw error;
  }
  return body.result;
}

async function firestoreGet(docPath, token) {
  const res = await fetch(
    `http://${firestoreHost}/v1/projects/${projectId}/databases/(default)/documents/${docPath}`,
    { headers: token ? { Authorization: `Bearer ${token}` } : {} },
  );
  return res.status;
}

async function firestorePatch(docPath, fields, token) {
  const res = await fetch(
    `http://${firestoreHost}/v1/projects/${projectId}/databases/(default)/documents/${docPath}`,
    {
      method: 'PATCH',
      headers: {
        'Content-Type': 'application/json',
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify({ fields }),
    },
  );
  return res.status;
}

test('Stage 4A admin, portal, attendance history callables and Firestore rules end-to-end', async (t) => {
  const semesterId = `DIT-ADMIN-${runId}-S1`;
  await db.collection('semesters').doc(semesterId).set({
    academicSession: '2026/2027',
    semesterNumber: 1,
    displayName: 'DIT Admin Test Semester 1',
    startDate: null,
    endDate: null,
    status: 'pending_official_dates',
    dataClassification: 'synthetic_demo',
  });
  createdDocs.push(['semesters', semesterId]);

  const adminUser = await seedIdentity('super_admin', `admin-${runId}@smartumc.invalid`, 'Synthetic Admin');
  const otherStudent = await seedIdentity(
    'student',
    `dit${runId.slice(-5)}9@students.smartumc.invalid`,
    'Other Synthetic Student',
    { matricNumber: `dit${runId.slice(-5)}9` },
  );

  t.after(async () => {
    for (const [col, id] of createdDocs.reverse()) {
      await db.collection(col).doc(id).delete().catch(() => {});
    }
    for (const uid of createdUids) {
      await db.collection('users').doc(uid).delete().catch(() => {});
      await auth.deleteUser(uid).catch(() => {});
    }
    await deleteApp(app).catch(() => {});
  });

  const adminToken = await signIn(adminUser.email);
  const otherStudentToken = await signIn(otherStudent.email);

  // 1. Non-admin caller is denied on Super Admin callables.
  await assert.rejects(
    () => call('getAdminDashboardOverview', {}, otherStudentToken),
    (err) => errorCode(err) === 'permission-denied',
  );

  // 2. Super Admin creates a synthetic student (with password in Auth only, no auto-enrollment).
  const newMatric = `DIT${runId.slice(-5)}1`;
  const createdStudent = await call(
    'createSyntheticStudent',
    {
      displayName: 'Aina Sofea',
      matricNumber: newMatric,
      password: 'StudentPass123!',
      contactEmail: 'aina@example.com',
      phone: '+60 12-000 0001',
      icNumberMasked: '••••••-••-0001',
      programme: 'Diploma in Information Technology',
      academicStatus: 'enrolled',
      currentSemesterId: semesterId,
      guardian: { name: 'Nadia Sofea', relationship: 'Mother' },
    },
    adminToken,
  );
  createdUids.push(createdStudent.uid);
  assert.equal(createdStudent.matricNumber, newMatric.toLowerCase());

  // Confirm password is NOT stored in Firestore users/{uid}.
  const studentDoc = (await db.collection('users').doc(createdStudent.uid).get()).data();
  assert.equal('password' in studentDoc, false);

  // Student signs in with matric alias + password and has 0 enrollments initially.
  const studentToken = await signIn(createdStudent.loginEmail, 'StudentPass123!');
  const initialProfile = await call('getStudentProfile', { studentUid: createdStudent.uid }, adminToken);
  assert.equal(initialProfile.enrollments.length, 0);

  // 3. Super Admin creates a synthetic lecturer via Staff ID.
  const staffId = `L${runId.slice(-4)}`;
  const createdLecturer = await call(
    'createSyntheticLecturer',
    {
      displayName: 'Dr. Amir Hassan',
      staffId,
      password: 'LecturerPass123!',
      department: 'Information Technology',
      contactEmail: 'amir@example.com',
    },
    adminToken,
  );
  createdUids.push(createdLecturer.uid);
  const lecturerToken = await signIn(createdLecturer.loginEmail, 'LecturerPass123!');

  // 4. Super Admin creates course, offering (with conflict detection), and assigns enrollment.
  const courseId = `ITC-${runId.slice(-4)}`;
  await call(
    'upsertCourse',
    {
      courseId,
      courseCode: 'ITC2013',
      courseName: 'Database Systems',
      creditHours: 3,
      programme: 'DIT',
      status: 'active',
    },
    adminToken,
  );
  createdDocs.push(['courses', courseId]);

  const offeringRes = await call(
    'upsertCourseOffering',
    {
      courseId,
      semesterId,
      lecturerUid: createdLecturer.uid,
      groupId: 'G01',
      schedule: [{ scheduleDay: 'Tuesday', startTime: '09:00', endTime: '11:00', venue: 'Makmal Komputer 2' }],
    },
    adminToken,
  );
  createdDocs.push(['courseOfferings', offeringRes.offeringId]);
  assert.equal(offeringRes.created, true);

  const enrollmentRes = await call(
    'assignStudentEnrollment',
    { studentUid: createdStudent.uid, courseOfferingId: offeringRes.offeringId, status: 'enrolled' },
    adminToken,
  );
  createdDocs.push(['enrollments', enrollmentRes.enrollmentId]);
  assert.equal(enrollmentRes.status, 'enrolled');

  // 5. Lecturer creates & closes an attendance session; verify listLecturerAttendanceSessions & getStudentAttendanceHistory.
  const createdSession = await call(
    'createAttendanceSession',
    {
      courseOfferingId: offeringRes.offeringId,
      attendanceMode: 'physical',
      qrMode: 'static',
      occurrence: { classDate: '2026-10-13', scheduleIndex: 0 },
    },
    lecturerToken,
  );
  createdDocs.push(['attendanceSessions', createdSession.sessionId]);
  await call('openAttendanceSession', { sessionId: createdSession.sessionId }, lecturerToken);
  await call('closeAttendanceSession', { sessionId: createdSession.sessionId }, lecturerToken);

  const lecturerSessions = await call(
    'listLecturerAttendanceSessions',
    { courseOfferingId: offeringRes.offeringId },
    lecturerToken,
  );
  assert.equal(lecturerSessions.sessions.length, 1);
  assert.equal(lecturerSessions.sessions[0].sessionId, createdSession.sessionId);

  // Student did not scan closed session -> red missingCount = 1.
  const history = await call('getStudentAttendanceHistory', { semesterId }, studentToken);
  assert.deepEqual(history.summary, { verifiedCount: 0, unverifiedCount: 0, missingCount: 1 });
  assert.equal(history.records[0].displayIndicator, 'red');

  // 6. Bulletins, Calendar Events, Academic Results, and Support Tickets + Firestore Rules verification.
  const pubBulletin = await call(
    'upsertBulletin',
    { title: 'Published Notice', body: 'Visible to all.', category: 'university', audience: 'all_students', status: 'published' },
    adminToken,
  );
  const draftBulletin = await call(
    'upsertBulletin',
    { title: 'Draft Notice', body: 'Admin only.', category: 'university', audience: 'all_students', status: 'draft' },
    adminToken,
  );
  createdDocs.push(['bulletins', pubBulletin.bulletinId], ['bulletins', draftBulletin.bulletinId]);

  assert.equal(await firestoreGet(`bulletins/${pubBulletin.bulletinId}`, studentToken), 200);
  assert.equal(await firestoreGet(`bulletins/${draftBulletin.bulletinId}`, studentToken), 403);
  assert.equal(await firestoreGet(`bulletins/${draftBulletin.bulletinId}`, adminToken), 200);
  assert.equal(
    await firestorePatch(`bulletins/${pubBulletin.bulletinId}`, { title: { stringValue: 'Hacked' } }, adminToken),
    403,
  );

  const pubEvent = await call(
    'upsertCalendarEvent',
    { title: 'Exam Week', eventType: 'examination', startDate: '2027-01-04', endDate: '2027-01-15', academicSession: '2026/2027', status: 'published' },
    adminToken,
  );
  const draftEvent = await call(
    'upsertCalendarEvent',
    { title: 'Draft Break', eventType: 'break', startDate: '2027-02-01', endDate: '2027-02-10', academicSession: '2026/2027', status: 'draft' },
    adminToken,
  );
  createdDocs.push(['calendarEvents', pubEvent.eventId], ['calendarEvents', draftEvent.eventId]);
  assert.equal(await firestoreGet(`calendarEvents/${pubEvent.eventId}`, studentToken), 200);
  assert.equal(await firestoreGet(`calendarEvents/${draftEvent.eventId}`, studentToken), 403);

  const pubResult = await call(
    'upsertAcademicResult',
    { studentUid: createdStudent.uid, semesterId, courseId, grade: 'A', gradePoint: 4.0, status: 'published' },
    adminToken,
  );
  createdDocs.push(['academicResults', pubResult.resultId]);
  assert.equal(await firestoreGet(`academicResults/${pubResult.resultId}`, studentToken), 200);
  assert.equal(await firestoreGet(`academicResults/${pubResult.resultId}`, otherStudentToken), 403);

  const ticket = await call(
    'submitSupportTicket',
    { category: 'QR Attendance', description: 'Scanner preview slow.' },
    studentToken,
  );
  createdDocs.push(['supportTickets', ticket.ticketId]);
  assert.equal(await firestoreGet(`supportTickets/${ticket.ticketId}`, studentToken), 200);
  assert.equal(await firestoreGet(`supportTickets/${ticket.ticketId}`, otherStudentToken), 403);
  assert.equal(await firestoreGet(`supportTickets/${ticket.ticketId}`, adminToken), 200);
  await call('updateSupportTicket', { ticketId: ticket.ticketId, status: 'resolved', resolutionNote: 'Fixed.' }, adminToken);

  // 7. Dashboard Overview returns real counts and self-deactivation is rejected.
  const overview = await call('getAdminDashboardOverview', {}, adminToken);
  assert.ok(overview.totalStudents >= 2);
  assert.ok(overview.totalLecturers >= 1);
  assert.ok(overview.activeCourses >= 1);

  await assert.rejects(
    () => call('updateUserStatus', { targetUid: adminUser.uid, status: 'inactive' }, adminToken),
    (err) => errorCode(err) === 'failed-precondition',
  );

  // Deactivating student blocks subsequent callable access.
  await call('updateUserStatus', { targetUid: createdStudent.uid, status: 'inactive' }, adminToken);
  await assert.rejects(
    () => call('getStudentAttendanceHistory', { semesterId }, studentToken),
    (err) => errorCode(err) === 'permission-denied',
  );
});

const test = require('node:test');
const assert = require('node:assert/strict');
const {
  AdminDomainError,
  academicResultDocumentId,
  canResetTargetRole,
  detectScheduleConflicts,
  validateAcademicResultInput,
  validateBulletinInput,
  validateCalendarEventInput,
  validateCourseInput,
  validateCourseOfferingInput,
  validateCreateLecturerInput,
  validateCreateStudentInput,
  validateDeletePortalRecordInput,
  validateResetUserPasswordInput,
  validateSupportTicketInput,
  validateUpdateStudentProfileInput,
  validateUpdateSupportTicketInput,
} = require('../lib/admin/domain');

test('validates student creation input, normalizes matric alias, and rejects short passwords', () => {
  const valid = validateCreateStudentInput({
    displayName: '  Aina Sofea  ',
    matricNumber: ' DIT2026099 ',
    password: 'DemoPassword123!',
    contactEmail: 'aina.sofea@example.com',
    phone: '+60 12-000 0001',
    icNumberMasked: '••••••-••-0001',
    programme: 'Diploma in Information Technology',
    academicStatus: 'enrolled',
    currentSemesterId: 'DIT-2026-2027-S1',
    guardian: {
      name: 'Nadia Sofea',
      relationship: 'Mother',
      phone: '+60 12-000 1001',
      email: 'nadia@example.com',
    },
  });
  assert.equal(valid.displayName, 'Aina Sofea');
  assert.equal(valid.matricNumber, 'dit2026099');
  assert.equal(valid.loginEmail, 'dit2026099@students.smartumc.invalid');
  assert.equal(valid.status, 'active');
  assert.equal(valid.guardian.name, 'Nadia Sofea');

  assert.throws(
    () => validateCreateStudentInput({ displayName: 'Aina', matricNumber: 'DIT2026099', password: '123' }),
    AdminDomainError,
  );
  assert.throws(
    () => validateCreateStudentInput({ displayName: '', matricNumber: 'DIT2026099', password: 'DemoPassword123!' }),
    AdminDomainError,
  );
});

test('validates student profile updates without allowing empty display name', () => {
  const update = validateUpdateStudentProfileInput({
    studentUid: 'student-uid-1',
    displayName: 'Aina Updated',
    academicStatus: 'on_leave',
    sponsor: 'PTPTN',
  });
  assert.equal(update.studentUid, 'student-uid-1');
  assert.equal(update.fields.displayName, 'Aina Updated');
  assert.equal(update.fields.academicStatus, 'on_leave');
  assert.equal(update.fields.sponsor, 'PTPTN');

  assert.throws(
    () => validateUpdateStudentProfileInput({ studentUid: 'student-uid-1', academicStatus: 'bogus' }),
    AdminDomainError,
  );
});

test('validates lecturer creation input and derives staff email alias', () => {
  const valid = validateCreateLecturerInput({
    displayName: 'Dr. Amir Hassan',
    staffId: ' UMC-L1021 ',
    password: 'DemoPassword123!',
    department: 'Information Technology',
    contactEmail: 'amir@example.com',
    employmentStatus: 'active',
  });
  assert.equal(valid.staffId, 'UMC-L1021');
  assert.equal(valid.loginEmail, 'umc-l1021@staff.smartumc.invalid');
  assert.equal(valid.accountStatus, 'active');

  assert.throws(
    () => validateCreateLecturerInput({ displayName: 'Dr. Amir', staffId: 'bad/id', password: 'DemoPassword123!' }),
    AdminDomainError,
  );
});

test('validates courses, course offerings, schedule slots, and detects venue/lecturer conflicts', () => {
  const course = validateCourseInput({
    courseCode: 'ITC2013',
    courseName: 'Database Systems',
    creditHours: 3,
    programme: 'DIT',
    faculty: 'Faculty of Computing & IT',
    programmeLevel: 'Diploma',
    status: 'active',
  });
  assert.equal(course.courseCode, 'ITC2013');
  assert.equal(course.creditHours, 3);

  const offering = validateCourseOfferingInput({
    courseId: 'KOM4263',
    semesterId: 'DIT-2026-2027-S1',
    lecturerUid: 'lec-1',
    groupId: 'G01',
    schedule: [
      { scheduleDay: 'Monday', startTime: '09:00', endTime: '11:00', venue: 'Makmal Komputer 2' },
    ],
  });
  assert.equal(offering.schedule.length, 1);

  assert.throws(
    () => validateCourseOfferingInput({
      courseId: 'KOM4263',
      semesterId: 'DIT-2026-2027-S1',
      lecturerUid: 'lec-1',
      groupId: 'G01',
      schedule: [{ scheduleDay: 'Monday', startTime: '11:00', endTime: '09:00', venue: 'BK A1' }],
    }),
    /endTime/,
  );

  const conflicts = detectScheduleConflicts(
    { offeringId: 'new-off', lecturerUid: 'lec-1', schedule: offering.schedule },
    [
      {
        offeringId: 'existing-off',
        lecturerUid: 'lec-2',
        schedule: [{ scheduleDay: 'Monday', startTime: '10:00', endTime: '12:00', venue: 'Makmal Komputer 2' }],
      },
    ],
  );
  assert.equal(conflicts.length, 1);
  assert.equal(conflicts[0].reason, 'venue_conflict');
});

test('validates bulletins, calendar events, academic results, and support tickets', () => {
  const bulletin = validateBulletinInput({
    title: 'Final Exam Timetable',
    body: 'Check your exam venues.',
    category: 'examination',
    audience: 'all_students',
    status: 'published',
    publishDate: '2026-12-10',
  });
  assert.equal(bulletin.status, 'published');

  const event = validateCalendarEventInput({
    title: 'Final Examination Week',
    eventType: 'examination',
    startDate: '2027-01-04',
    endDate: '2027-01-15',
    academicSession: '2026/2027',
    status: 'published',
  });
  assert.equal(event.startDate, '2027-01-04');
  assert.throws(
    () => validateCalendarEventInput({
      title: 'Invalid Range',
      eventType: 'break',
      startDate: '2027-01-20',
      endDate: '2027-01-15',
      academicSession: '2026/2027',
      status: 'draft',
    }),
    /endDate/,
  );

  const result = validateAcademicResultInput({
    studentUid: 'stu-1',
    semesterId: 'DIT-2026-2027-S1',
    courseId: 'KOM4263',
    grade: 'A',
    gradePoint: 4.0,
    status: 'published',
  });
  assert.equal(academicResultDocumentId(result.semesterId, result.courseId, result.studentUid), 'DIT-2026-2027-S1_KOM4263_stu-1');
  assert.throws(
    () => validateAcademicResultInput({
      studentUid: 'stu-1',
      semesterId: 'DIT-2026-2027-S1',
      courseId: 'KOM4263',
      grade: 'A',
      gradePoint: 4.5,
      status: 'published',
    }),
    /gradePoint/,
  );

  const ticket = validateSupportTicketInput({
    category: 'QR Attendance',
    description: 'Camera took long to focus.',
  });
  assert.equal(ticket.priority, 'medium');
  assert.throws(() => validateSupportTicketInput({ category: 'QR Attendance', description: '   ' }), AdminDomainError);

  const ticketUpdate = validateUpdateSupportTicketInput({
    ticketId: 'tck-1',
    status: 'resolved',
    resolutionNote: 'Advised student to enable autofocus.',
  });
  assert.equal(ticketUpdate.status, 'resolved');
});

test('validates student avatarDataUrl and bulletin event details + PDF/image attachments', () => {
  const validAvatar = 'data:image/jpeg;base64,' + 'A'.repeat(200);
  const created = validateCreateStudentInput({
    displayName: 'Aina Sofea',
    matricNumber: 'DIT2026001',
    password: 'DemoPassword123!',
    avatarDataUrl: validAvatar,
  });
  assert.equal(created.avatarDataUrl, validAvatar);

  const updated = validateUpdateStudentProfileInput({
    studentUid: 'stu-1',
    avatarDataUrl: validAvatar,
  });
  assert.equal(updated.fields.avatarDataUrl, validAvatar);

  assert.throws(
    () =>
      validateUpdateStudentProfileInput({
        studentUid: 'stu-1',
        avatarDataUrl: 'data:text/html;base64,PHNjcmlwdD4=',
      }),
    /avatar/i,
  );

  const bulletin = validateBulletinInput({
    title: 'Bengkel Asas Pembangunan Aplikasi',
    body: 'Semua pelajar dijemput hadir.',
    category: 'club',
    audience: 'all_students',
    authorLabel: 'KELAB TEKNOLOGI MAKLUMAT USAS',
    status: 'published',
    publishDate: '2026-12-26',
    eventDate: '19 Oktober 2026',
    eventTime: '9:00 pagi - 1:00 tengah hari',
    eventVenue: 'Makmal Komputer 1, USAS',
    eventDeadline: '16 Oktober 2026',
    attachment: {
      fileName: 'Tentatif Program.pdf',
      mimeType: 'application/pdf',
      dataBase64: 'JVBERi0xLjQK',
    },
  });
  assert.equal(bulletin.eventDate, '19 Oktober 2026');
  assert.equal(bulletin.eventVenue, 'Makmal Komputer 1, USAS');
  assert.equal(bulletin.attachment.fileName, 'Tentatif Program.pdf');
  assert.equal(bulletin.attachment.mimeType, 'application/pdf');
  assert.equal(bulletin.attachment.type, 'pdf');

  assert.throws(
    () =>
      validateBulletinInput({
        title: 'Bad Attachment',
        body: 'Should fail.',
        category: 'university',
        status: 'published',
        attachment: {
          fileName: 'malware.exe',
          mimeType: 'application/x-msdownload',
          dataBase64: 'TVqQ',
        },
      }),
    /attachment|mime/i,
  );
});

test('validates portal record deletion allowlist and role-gated password reset rules', () => {
  const del = validateDeletePortalRecordInput({
    entityType: 'bulletin',
    recordId: 'bul-001',
  });
  assert.equal(del.collectionName, 'bulletins');
  assert.equal(del.recordId, 'bul-001');

  assert.throws(
    () => validateDeletePortalRecordInput({ entityType: 'users', recordId: 'u1' }),
    AdminDomainError,
  );
  assert.throws(
    () => validateDeletePortalRecordInput({ entityType: 'course', recordId: 'bad/id' }),
    AdminDomainError,
  );

  const reset = validateResetUserPasswordInput({
    targetUid: 'stu-001',
    newPassword: 'NewPassword123!',
  });
  assert.equal(reset.targetUid, 'stu-001');
  assert.throws(
    () => validateResetUserPasswordInput({ targetUid: 'stu-001', newPassword: '123' }),
    /newPassword/,
  );

  assert.equal(canResetTargetRole('admin', 'student'), true);
  assert.equal(canResetTargetRole('admin', 'lecturer'), true);
  assert.equal(canResetTargetRole('admin', 'admin'), false);
  assert.equal(canResetTargetRole('admin', 'super_admin'), false);
  assert.equal(canResetTargetRole('super_admin', 'admin'), true);
  assert.equal(canResetTargetRole('super_admin', 'super_admin'), false);
});

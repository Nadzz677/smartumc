# Phase 4A — SmartUMC Trusted Backend & Firestore Schema Design Spec

**Date:** 2026-12-18  
**Project:** SmartUMC (Diploma in Information Technology FYP Demonstration, Session `2026/2027`)  
**Target Architecture:** All-in-Firebase Blaze (`smartumc-2cdc4`: Firebase Hosting, Authentication, Cloud Firestore, Cloud Functions Gen 2 / Node 22)  
**Stage Scope:** Stage 4A — Complete Backend (`functions/` + `firestore.rules` + unit & emulator tests)

---

## 1. Intent & Why

SmartUMC's Student Android app (Phases 1–3) is UI-complete, and the Firebase backend already has a code-verified foundation for authentication (`users/{uid}`), minimal academic fixtures (`semesters`, `courses`, `courseOfferings`, `enrollments`), and 6 attendance callables (`attendanceSessions`, `attendanceRecords`).

Per the project director's and lecturer's approved sequence:
1. **Stage 4A (this spec):** Build and verify all trusted backend Cloud Functions, the approved 11-collection Firestore schema, and least-privilege `firestore.rules` so every Student Android screen and every Super Admin / Lecturer Web Portal screen has real, role-enforced backend data.
2. **Stage 4B:** Build the shared Web Staff Login (`Super Admin | Lecturer`), Super Admin Web Portal, Lecturer Web Attendance Dashboard, and connect Student mobile screens (`AttendanceHistoryScreen`, `EventsScreen`, `AcademicCalendarScreen`, `AcademicProgressScreen`, `Report a Technical Problem`).
3. **Stage 4C:** Wire 60-second Dynamic QR rotation and Geolocation verification end-to-end (intentionally left for last per lecturer's sequence).
4. **Stage 4D:** Configure `firebase.json` Hosting + `.firebaserc` for `smartumc-2cdc4`, deploy with explicit approval, and verify live multi-device sync.

---

## 2. Goals, Non-Goals & Anti-Goals

### Goals
- Preserve all 6 existing attendance Cloud Functions (`createAttendanceSession`, `openAttendanceSession`, `closeAttendanceSession`, `getAttendanceQr`, `getLecturerSessionAttendance`, `submitAttendance`) and all existing tests without regression.
- Add `listLecturerAttendanceSessions` so Lecturer Web can list and reload their created/open/closed sessions for an offering.
- Add `getStudentAttendanceHistory` so Student Android's `AttendanceHistoryScreen` reads real attendance history without opening direct Firestore reads on `attendanceSessions` or `attendanceRecords`.
- Add `super_admin`-gated Cloud Functions to power all 10 Super Admin Web Portal sections (`Dashboard Overview`, `Student Management`, `Add New Student`, `Student Profile`, `Lecturer Management`, `Academic Management`, `Course Registration`, `Class Scheduling`, `Bulletin Management`, `Academic Calendar`, `Academic Results`, `Support & System Management`).
- Add `submitSupportTicket` so Student Android's **Report a Technical Problem** submits real tickets into `supportTickets` visible in Super Admin's **Support & System Management**.
- Enforce zero client writes (`allow create, update, delete: if false`) across all 11 collections in `firestore.rules` (authored via the `firestore-rules-author` specialist subagent).
- Verify all domain logic with Node unit tests and all callables + security rules with Firebase Emulator integration tests.

### Non-Goals (Deferred to Stages 4B–4D)
- Flutter Web / Android UI changes (Stage 4B).
- Dynamic 60-second QR countdown UI, `qr_flutter` dependency, or GPS verification UX (Stage 4C).
- Production Firebase deployment, `firebase.json` Hosting setup, or live data seeding on `smartumc-2cdc4` (Stage 4D).
- Real university or real student PII, real email delivery (SMTP/SendGrid), or automated password-reset emails.

### Anti-Goals (Failure Modes to Prevent)
- **Zero fake numbers:** `getAdminDashboardOverview` must return real counts computed from Firestore (0 when empty), never hardcoded demo numbers.
- **Zero passwords in Firestore:** Initial synthetic passwords are passed only to Firebase Auth Admin SDK (`createUser`) and never persisted to Firestore or logged.
- **Zero client-trusted roles:** Every callable verifies `request.auth`, `authUser.disabled == false`, `authUser.customClaims.active === true`, `authUser.customClaims.role`, and matching `users/{uid}` Firestore profile (`status == 'active'` and matching `role`).
- **Zero direct client reads on sensitive collections:** `attendanceSessions`, `attendanceRecords`, and `users` listing remain strictly `allow read, write: if false` / own-doc `get` only.
- **No automatic enrollment on account creation:** Creating a student account (`createSyntheticStudent`) never auto-creates enrollments or timetable entries; enrollment remains a separate trusted operation (`assignStudentEnrollment`).

---

## 3. Architectural Approaches Considered

1. **Approach 1 (Selected): Zero-Client-Write Hybrid (Callables for All Writes & Private Data + Scoped Read Rules for Published Data)**
   - Every write across all 11 collections goes through Cloud Functions Gen 2 (`onCall`).
   - Private/cross-user reads (`users` directory/profiles, `attendanceSessions`, `attendanceRecords`, dashboard overview aggregates, unpublished admin drafts) stay behind role-gated callables.
   - Scoped read-only rules in `firestore.rules` allow active authenticated users to read `status == 'published'` docs in `bulletins` and `calendarEvents`, students to read their own `status == 'published'` `academicResults` and own `supportTickets`, and `super_admin` to read non-sensitive catalog/academic collections.
   - *Why chosen:* Preserves Mission 07–08's zero-client-write security posture and `FirebaseAcademicRepository` read patterns while avoiding unnecessary cold-start latency on Student mobile read-only screens.
2. **Approach 2 (Rejected): 100% Callable-Only Reads & Writes**
   - Adds cold-start latency to simple read-only Student mobile tabs (`Events`, `Academic Calendar`, `Academic Progress`) and diverges from Mission 07's established Firestore read repository pattern.
3. **Approach 3 (Rejected): Direct Super Admin Firestore Client Writes**
   - Violates `AGENTS.md` and `docs/database-schema.md` ("All academic client writes are denied"; cross-document integrity must be validated in trusted backend code).

---

## 4. Firestore Schema (Approved 11 Flat Collections)

### A. Existing 7 Collections (Code-Verified — Preserved & Minimally Extended)

1. **`users/{uid}`** (Owner: Super Admin / Backend; Lifecycle: active <-> inactive)
   - *Existing fields:* `role` (`'student' | 'lecturer' | 'super_admin'`), `status` (`'active' | 'inactive'`), `email` (Firebase Auth synthetic login email: `<matric>@students.smartumc.invalid`, `<staffId>@staff.smartumc.invalid`, or `<name>@smartumc.invalid`), `displayName`, `matricNumber?` (lowercase normalized, students only), `createdAt`, `updatedAt`.
   - *New optional profile fields (synthetic only, no real PII):*
     - Students: `contactEmail?`, `phone?`, `icNumberMasked?` (masked display string e.g. `••••••-••-1234`, never raw national ID), `programme?` (default `'Diploma in Information Technology'`), `academicStatus?` (`'enrolled' | 'on_leave' | 'graduated' | 'withdrawn'`), `currentSemesterId?`, `sponsor?`, `guardian?` (`{ name, relationship, phone, email }`).
     - Lecturers: `staffId?` (uppercase display / lowercase normalized for login alias), `department?`, `employmentStatus?` (`'active' | 'on_leave' | 'inactive'`), `contactEmail?`, `dateJoined?` (`YYYY-MM-DD`).
   - *Access:* `users/{uid}` `get` own doc only (when active & valid role); `list` and all client writes `if false`. Super Admin reads/writes via callables only.

2. **`semesters/{semesterId}`** (Existing)
   - *Fields:* `academicSession`, `semesterNumber`, `displayName`, `startDate` (`string | null`), `endDate` (`string | null`), `status`, `dataClassification`.
   - *Access:* `get, list` for active authenticated users; all client writes `if false`.

3. **`courses/{courseId}`** (Existing + optional catalog metadata)
   - *Fields:* `courseCode` (`string | null`), `courseName`, `creditHours` (`number | null`), `programme`, `faculty?`, `programmeLevel?` (`'Diploma' | 'Bachelor (Hons)'`), `status?` (`'active' | 'draft' | 'archived'`), `confirmationStatus`, `description`, `dataClassification`.
   - *Access:* `get, list` for active authenticated users; all client writes `if false`.

4. **`courseOfferings/{offeringId}`** (Existing)
   - *Fields:* `courseId`, `semesterId`, `academicSession`, `semesterNumber`, `lecturerUid`, `groupId`, `schedule` (array of recurring weekly slots with `scheduleType`, `scheduleDay`, `startTime`, `endTime`, `venue`, `groupId`, `lecturerUid`, `courseCode`, `courseName`, `slotStatus?` `'confirmed' | 'tentative'`), `venue`, `status`, `confirmationStatus`, `dataClassification`.
   - *Access:* Existing student (enrolled `get`) and lecturer (assigned `get, list`) rules, **plus** `super_admin` `get, list`; all client writes `if false`.

5. **`enrollments/{offeringId}_{studentUid}`** (Existing)
   - *Fields:* `studentUid`, `courseOfferingId`, `courseId`, `semesterId`, `academicSession`, `groupId`, `status` (`'enrolled' | 'pending' | 'dropped' | 'rejected'`), `createdAt?`, `updatedAt?`, `dataClassification`.
   - *Access:* Existing student own `get, list`, **plus** `super_admin` `get, list`; all client writes `if false`.

6. **`attendanceSessions/{sessionId}`** (Existing)
   - *Access:* Strictly `allow read, write: if false` (callable-only).

7. **`attendanceRecords/{sessionId}_{studentUid}`** (Existing)
   - *Access:* Strictly `allow read, write: if false` (callable-only).

### B. New 4 Flat Collections (Approved for Stage 4A)

8. **`bulletins/{bulletinId}`** (Owner: Super Admin; Lifecycle: `draft` -> `scheduled` / `published` -> `archived`)
   - *Fields:* `title`, `body`, `category` (`'university' | 'club' | 'examination' | 'registration' | 'system'`), `audience` (`'all_students' | 'lecturers' | 'all_users'`), `authorLabel`, `status` (`'draft' | 'scheduled' | 'published' | 'archived'`), `publishDate` (`YYYY-MM-DD | null`), `createdByUid`, `createdAt`, `updatedAt`.
   - *Access:* Active authenticated users may `get, list` where `resource.data.status == 'published'`; `super_admin` may `get, list` all; all client writes `if false`.

9. **`calendarEvents/{eventId}`** (Owner: Super Admin; Lifecycle: `draft` -> `published` -> `archived`)
   - *Fields:* `title`, `eventType` (`'examination' | 'break' | 'public_holiday' | 'registration' | 'academic'`), `startDate` (`YYYY-MM-DD`), `endDate` (`YYYY-MM-DD`), `academicSession` (e.g. `'2026/2027'`), `semesterId?`, `description?`, `status` (`'draft' | 'published' | 'archived'`), `createdByUid`, `createdAt`, `updatedAt`.
   - *Access:* Active authenticated users may `get, list` where `resource.data.status == 'published'`; `super_admin` may `get, list` all; all client writes `if false`.

10. **`academicResults/{semesterId}_{courseId}_{studentUid}`** (Owner: Super Admin; Lifecycle: `draft` -> `published`)
    - *Fields:* `studentUid`, `semesterId`, `academicSession`, `courseId`, `courseCode`, `courseName`, `creditHours`, `grade` (e.g. `'A'`, `'A-'`, `'B+'`, `'B'`, `'C+'`, `'C'`, `'D'`, `'F'`), `gradePoint` (`0.00`–`4.00`), `status` (`'draft' | 'published'`), `updatedByUid`, `createdAt`, `updatedAt`.
    - *Access:* Students may `get, list` only where `resource.data.studentUid == request.auth.uid && resource.data.status == 'published'`; `super_admin` may `get, list` all; all client writes `if false`.

11. **`supportTickets/{ticketId}`** (Owner: Requester creates via callable, Super Admin triages via callable; Lifecycle: `open` -> `in_progress` -> `resolved`)
    - *Fields:* `ticketCode` (e.g. `TCK-1001`), `subject`, `description`, `category` (`'Account Access' | 'QR Attendance' | 'Registration' | 'User Roles' | 'Academic Results' | 'Technical' | 'Other'`), `priority` (`'low' | 'medium' | 'high'`), `status` (`'open' | 'in_progress' | 'resolved'`), `requesterUid`, `requesterName`, `requesterRole`, `resolutionNote?`, `createdAt`, `updatedAt`.
    - *Access:* Requesters may `get, list` only where `resource.data.requesterUid == request.auth.uid`; `super_admin` may `get, list` all; all client writes `if false`.

---

## 5. Cloud Functions Gen 2 Callable Contract (`functions/src/`)

All callables use `firebase-functions/v2/https` (`onCall`) and share a unified identity guard (`requireActiveIdentity(request, allowedRoles)`) that checks:
1. `request.auth != null`
2. `request.auth.token.active === true` and `parseUserRole(request.auth.token.role)` is in `allowedRoles`
3. Live Admin SDK verification: `authUser.disabled === false`, `authUser.customClaims.active === true`, `authUser.customClaims.role` matches, and `users/{uid}` exists with `status === 'active'` and matching `role`.

### Module 1: Attendance (`functions/src/attendance/`)
- **Preserved 6 callables:** `createAttendanceSession`, `openAttendanceSession`, `closeAttendanceSession`, `getAttendanceQr`, `getLecturerSessionAttendance`, `submitAttendance`.
- **`listLecturerAttendanceSessions`** (`role: 'lecturer'`)
  - *Input:* `{ courseOfferingId?: string }`
  - *Behavior:* Queries `attendanceSessions` where `lecturerUid == callerUid` (filters `courseOfferingId` in backend if provided), returns sessions sorted newest-first with `{ sessionId, courseOfferingId, semesterId, attendanceMode, qrMode, status, occurrence, createdAt, openedAt, closedAt }`.
- **`getStudentAttendanceHistory`** (`role: 'student'`)
  - *Input:* `{ semesterId?: string }`
  - *Behavior:* Queries `attendanceRecords` where `studentUid == callerUid` (joins parent `attendanceSessions` and `courses`/`courseOfferings` in backend, strips sensitive coordinates/token digests), returns `{ summary: { verifiedCount, unverifiedCount, missingCount }, records: [{ sessionId, courseOfferingId, courseCode, courseName, semesterId, groupId, classDate, startTime, endTime, venue, attendanceMode, displayIndicator, submissionStatus, scanAt, lecturerJudgementStatus }] }`. Also computes `missingCount` from closed sessions belonging to the student's enrolled offerings where the student has no record, preserving the approved green/yellow/red semantics (`green` = location traced, `yellow` = scanned without location, `red` = closed session with no scan).

### Module 2: Admin & User Provisioning (`functions/src/admin/`)
All callables below require `role: 'super_admin'`:

- **`getAdminDashboardOverview`**
  - *Input:* `{}`
  - *Output:* Real Firestore counts (never hardcoded): `{ totalStudents, activeStudents, totalLecturers, activeLecturers, activeCourses, totalOfferings, openSupportTickets, currentSemester: { semesterId, displayName, academicSession } | null, recentStudents: [...], recentActivity: [...] }`.
- **`listUsers`** (powers `Student Management` & `Lecturer Management`)
  - *Input:* `{ role: 'student' | 'lecturer', search?: string, status?: 'active' | 'inactive' }`
  - *Output:* `{ users: [...], counts: { total, active, inactive } }` (never returns passwords or raw IC numbers).
- **`getStudentProfile`** (powers `Student Profile` page)
  - *Input:* `{ studentUid: string }`
  - *Output:* Full student profile document (with `icNumberMasked`, `guardian`, `academicStatus`, `programme`, `currentSemesterId`, `status`) + their current `enrollments` list.
- **`createSyntheticStudent`** (powers `Add New Student`)
  - *Input:* `{ displayName, matricNumber, password, contactEmail?, phone?, icNumberMasked?, programme?, academicStatus?, currentSemesterId?, sponsor?, guardian?: { name?, relationship?, phone?, email? }, status?: 'active' | 'inactive' }`
  - *Behavior:* Normalizes `matricNumber`, derives Auth alias `<matric>@students.smartumc.invalid`, creates Firebase Auth user with `password` (min 6 chars, never stored in Firestore), sets claims `{ role: 'student', active: status === 'active' }`, writes `users/{uid}` with rollback on partial failure. Does **not** auto-create enrollments.
  - *Output:* `{ uid, matricNumber, loginEmail, displayName, status }`.
- **`updateStudentProfile`** (powers `Edit Profile` on Student Profile)
  - *Input:* `{ studentUid, displayName?, contactEmail?, phone?, icNumberMasked?, programme?, academicStatus?, currentSemesterId?, sponsor?, guardian? }`
  - *Behavior:* Updates allowed profile fields in `users/{uid}` (and Firebase Auth `displayName` if changed). Never allows changing `role` or `matricNumber` login binding silently.
- **`createSyntheticLecturer`** (powers `+ Add New Lecturer`)
  - *Input:* `{ displayName, staffId, password, department?, contactEmail?, employmentStatus?, dateJoined? }`
  - *Behavior:* Normalizes `staffId` to Auth alias `<staffId>@staff.smartumc.invalid`, creates Firebase Auth user, sets claims `{ role: 'lecturer', active: employmentStatus !== 'inactive' }`, writes `users/{uid}` with rollback on partial failure.
- **`updateUserStatus`** (powers activating/deactivating a Student or Lecturer)
  - *Input:* `{ targetUid: string, status: 'active' | 'inactive' }`
  - *Behavior:* Rejects self-deactivation by the calling Super Admin. Updates Firebase Auth (`disabled: status === 'inactive'`), Custom Claims (`active: status === 'active'`), and `users/{targetUid}.status` atomically (with rollback on error).

### Module 3: Academic & Portal Management (`functions/src/admin/academics.ts` & `portal.ts`)
All Super Admin callables require `role: 'super_admin'`:

- **`upsertCourse`** (powers `Academic Management` -> `+ Add Programme` / course editing)
  - *Input:* `{ courseId?, courseCode?, courseName, creditHours?, programme?, faculty?, programmeLevel?, status? }`
  - *Output:* `{ courseId, created }`.
- **`upsertCourseOffering`** (powers `Class Scheduling` -> `+ Add Class Slot`)
  - *Input:* `{ offeringId?, courseId, semesterId, lecturerUid, groupId, schedule: [{ scheduleDay, startTime, endTime, venue, slotStatus? }] }`
  - *Behavior:* Validates `courseId` exists, `semesterId` exists, `lecturerUid` is an active lecturer, and each schedule slot has valid 24h `startTime < endTime` and consistent `groupId`/`lecturerUid`. Detects venue/lecturer time conflicts and returns conflict warnings in response metadata without crashing.
- **`assignStudentEnrollment`** & **`updateEnrollmentStatus`** (powers `Course Registration`)
  - *Input (`assignStudentEnrollment`):* `{ studentUid, courseOfferingId, status?: 'enrolled' | 'pending' }`
  - *Behavior:* Validates `studentUid` is a student and `courseOfferingId` exists; uses deterministic ID `{courseOfferingId}_{studentUid}`; writes consistent `courseId`, `semesterId`, `academicSession`, `groupId`.
  - *Input (`updateEnrollmentStatus`):* `{ enrollmentId, status: 'enrolled' | 'pending' | 'dropped' | 'rejected' }`.
- **`upsertBulletin`** (powers `Bulletin Management` & Student `EventsScreen`)
  - *Input:* `{ bulletinId?, title, body, category, audience, authorLabel?, status, publishDate? }`.
- **`upsertCalendarEvent`** (powers `Academic Calendar` & Student `AcademicCalendarScreen`)
  - *Input:* `{ eventId?, title, eventType, startDate, endDate, academicSession, semesterId?, description?, status }` (validates `YYYY-MM-DD` and `endDate >= startDate`).
- **`upsertAcademicResult`** (powers `Academic Results` & Student `AcademicProgressScreen`)
  - *Input:* `{ studentUid, semesterId, courseId, grade, gradePoint, status: 'draft' | 'published' }` (uses deterministic ID `{semesterId}_{courseId}_{studentUid}`; validates `0.0 <= gradePoint <= 4.0`).
- **`submitSupportTicket`** (`role: 'student' | 'lecturer' | 'super_admin'`)
  - *Input:* `{ subject?, category, description, priority? }`
  - *Behavior:* Creates a new `supportTickets/{ticketId}` owned by `callerUid` with server-generated `ticketCode` and `status: 'open'`.
- **`updateSupportTicket`** (`role: 'super_admin'`)
  - *Input:* `{ ticketId, status: 'open' | 'in_progress' | 'resolved', priority?, resolutionNote? }`.

---

## 6. Staff ID Alias Support (Web Login Alignment)

In `functions/src/authentication/index.ts`:
- Add `normalizeStaffId(value)` and `staffEmailAlias(staffId)` -> `<normalizedStaffId>@staff.smartumc.invalid`.
- Existing `@smartumc.invalid` and `@<subdomain>.smartumc.invalid` emails continue to work unchanged (e.g., `admin@smartumc.invalid`, `lecturer1@smartumc.invalid`).

---

## 7. Security Rules & Testing Strategy

- **`firestore.rules`:** Authored/updated via the mandatory `firestore-rules-author` subagent so every new collection (`bulletins`, `calendarEvents`, `academicResults`, `supportTickets`) and updated read rule (`courseOfferings`, `enrollments` for `super_admin`) is least-privilege, zero-client-write, and catch-all denied.
- **Pure Unit Tests (`npm --prefix functions test`):**
  - Existing `authentication.test.cjs`, `academics.test.cjs`, `attendance.test.cjs` remain green.
  - New `admin.test.cjs` testing domain validators (staff ID normalization, student/lecturer payload validation, schedule slot & conflict checks, grade point bounds, calendar date bounds, ticket validation).
- **Emulator Integration Tests (`npm --prefix functions run test:emulator` & `test:rules`):**
  - Existing auth, academic, and attendance emulator tests remain green.
  - New `admin-emulator.test.cjs` covering role denial (student/lecturer calling admin callables -> `permission-denied`), `createSyntheticStudent` + sign-in with matric, `updateUserStatus` deactivation blocking subsequent calls, `assignStudentEnrollment`, `upsertBulletin`/`upsertCalendarEvent`/`upsertAcademicResult`, `submitSupportTicket` + `updateSupportTicket`, `getAdminDashboardOverview` real counts, `listLecturerAttendanceSessions`, and `getStudentAttendanceHistory` (green/yellow/red summary + no cross-student leakage).
  - Updated `verify-firestore-rules.mjs` verifying published vs. draft read isolation and client write denial on all 11 collections.

---

## 8. Builder-Check Notes (Decisions Made)
- **Deterministic IDs:** Preserved `{offeringId}_{studentUid}` for `enrollments`, `{sessionId}_{studentUid}` for `attendanceRecords`, and added `{semesterId}_{courseId}_{studentUid}` for `academicResults` to prevent duplicate grade entries per course/semester.
- **No composite indexes required initially:** Every backend query uses a single equality filter (`lecturerUid ==`, `studentUid ==`, `role ==`, `courseOfferingId ==`) with filtering/sorting in Cloud Functions so Stage 4A deploys cleanly without index-provisioning delays.
- **Existing 6 attendance callables untouched in signature:** Zero breaking changes to the Student Android QR scanner already built in Phases 1–3.

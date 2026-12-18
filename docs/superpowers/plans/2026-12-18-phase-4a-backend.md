# Phase 4A — SmartUMC Trusted Backend Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement and verify the complete Stage 4A Cloud Functions Gen 2 backend (`functions/`), 11-collection least-privilege `firestore.rules`, and Node/Firebase Emulator test suites powering Student mobile, Lecturer Web, and Super Admin Web portals.

**Architecture:** Zero-client-write hybrid backend on Firebase Functions Gen 2 (`onCall`) + Cloud Firestore. Shared identity guard (`requireActiveIdentity`) enforces live Firebase Auth + Custom Claims + `users/{uid}` status/role verification on every callable. Pure domain validation modules live separately from Firestore/Auth wiring so every validator is unit-tested before emulator integration testing. `firestore.rules` authoring is delegated to the mandatory `firestore-rules-author` subagent.

**Tech Stack:** TypeScript 5.7, Node.js (configured for Node 22), `firebase-admin` ^13, `firebase-functions` ^6 (v2 `onCall`), `node:test`, Firebase Auth / Firestore / Functions Emulators (`demo-smartumc`).

**Spec:** [2026-12-18-phase-4a-backend-design.md](file:///d:/PROJECT/smartumc/docs/superpowers/specs/2026-12-18-phase-4a-backend-design.md)

## Global Constraints
- Synthetic demonstration data only (DIT, Session `2026/2027`, 3 representative semesters); never store real student PII or passwords in Firestore.
- Preserve all 6 existing attendance callables (`createAttendanceSession`, `openAttendanceSession`, `closeAttendanceSession`, `getAttendanceQr`, `getLecturerSessionAttendance`, `submitAttendance`) and existing tests without breaking changes.
- Enforce zero client writes (`allow create, update, delete: if false`) on all 11 Firestore collections; delegate `firestore.rules` edits to `firestore-rules-author`.
- Account creation (`createSyntheticStudent`) must never auto-create enrollments or timetable records.
- Single-field Firestore queries with backend filtering/sorting (no composite indexes required for Stage 4A).
- Do not modify Firebase production configuration or deploy services in Stage 4A; do not commit/push unless explicitly requested.

## Review Focus
1. **Privilege escalation & inactive accounts:** A deactivated (`status: 'inactive'` or `disabled: true`) user or a student/lecturer holding a valid ID token calls any `super_admin` or cross-role callable — must fail with `permission-denied`.
2. **Self-deactivation lockout:** A `super_admin` calls `updateUserStatus` targeting their own UID with `status: 'inactive'` — must fail with `failed-precondition`.
3. **Partial provisioning rollback:** `createSyntheticStudent` or `createSyntheticLecturer` fails after `auth.createUser` (e.g., Firestore write error) — must roll back the Auth user so no orphaned login exists.
4. **Student attendance history privacy & missing scans:** `getStudentAttendanceHistory` must never return another student's records, must strip raw GPS coordinates/token digests, and must count closed sessions without a scan as `red` (`missingCount`).
5. **Draft leakage in Firestore rules:** A student or lecturer tries to `get` or `list` a `draft` bulletin, `draft` calendar event, `draft` academic result, or another user's `supportTickets` directly via Firestore client SDK — must be denied by `firestore.rules`.

---

### Task 1: Shared Identity Guard & Staff ID Alias Normalization

**Files:**
- Create: `functions/src/authorization/guard.ts`
- Modify: `functions/src/authentication/index.ts`
- Modify: `functions/src/attendance/index.ts`
- Test: `functions/scripts/authentication.test.cjs`

**Interfaces:**
- Consumes: `parseUserRole`, `UserRole` from `functions/src/authorization/index.ts`.
- Produces:
  - `normalizeStaffId(value: unknown): string` and `staffEmailAlias(staffId: unknown): string` in `functions/src/authentication/index.ts`.
  - `requireActiveIdentity(request: CallableRequest<unknown>, allowedRoles: readonly UserRole[]): Promise<{ uid: string; role: UserRole; profile: Record<string, unknown> }>` in `functions/src/authorization/guard.ts`.

- [ ] **Step 1: Write failing unit tests for `normalizeStaffId` and `staffEmailAlias`**

Add tests in `functions/scripts/authentication.test.cjs` asserting:
- `normalizeStaffId(' UMC-L1021 ') === 'umc-l1021'`
- `staffEmailAlias('L001') === 'l001@staff.smartumc.invalid'`
- `normalizeStaffId('bad/id')` and `normalizeStaffId('a')` throw an error.

- [ ] **Step 2: Run unit test to verify it fails**

Run: `npm --prefix functions test`
Expected: FAIL (`normalizeStaffId` is not exported).

- [ ] **Step 3: Implement `normalizeStaffId`, `staffEmailAlias`, and `requireActiveIdentity`**

- Add `normalizeStaffId` (pattern `/^[a-z0-9][a-z0-9-]{2,19}$/`) and `staffEmailAlias` (`<normalized>@staff.smartumc.invalid`) in `functions/src/authentication/index.ts`.
- Create `functions/src/authorization/guard.ts` exporting `requireActiveIdentity(request, allowedRoles)` checking `request.auth`, `token.active === true`, `allowedRoles.includes(role)`, live `getAuth().getUser(uid)` (`!disabled`, matching `customClaims`), and `users/{uid}` (`exists`, `status === 'active'`, matching `role`).
- Update `functions/src/attendance/index.ts` to reuse `requireActiveIdentity` without changing any callable behavior.

- [ ] **Step 4: Run unit tests to verify pass**

Run: `npm --prefix functions test`
Expected: PASS (all authentication, academics, and attendance unit tests green).

---

### Task 2: Attendance History & Lecturer Session List Callables

**Files:**
- Modify: `functions/src/attendance/index.ts`
- Modify: `functions/src/index.ts`
- Test: `functions/scripts/attendance.test.cjs` (domain/summary helper tests)

**Interfaces:**
- Consumes: `requireActiveIdentity` from `functions/src/authorization/guard.ts`.
- Produces:
  - `listLecturerAttendanceSessions` (`onCall`, role: `lecturer`) returning `{ sessions: [...] }`.
  - `getStudentAttendanceHistory` (`onCall`, role: `student`) returning `{ summary: { verifiedCount, unverifiedCount, missingCount }, records: [...] }`.

- [ ] **Step 1: Write failing unit tests for student attendance history aggregation**

Add unit tests in `functions/scripts/attendance.test.cjs` for a pure helper `summarizeStudentAttendanceHistory(enrolledSessions, records)` verifying:
- `green` record increments `verifiedCount`
- `yellow` record increments `unverifiedCount`
- closed session with no student record produces a `red` entry (`submissionStatus: 'not_submitted'`, `displayIndicator: 'red'`) and increments `missingCount`
- open session with no student record is not counted as `red`
- raw `locationEvidence` coordinates and `qrTokenDigest` are omitted from returned rows.

- [ ] **Step 2: Run unit test to verify it fails**

Run: `npm --prefix functions test`
Expected: FAIL (`summarizeStudentAttendanceHistory` not found).

- [ ] **Step 3: Implement `summarizeStudentAttendanceHistory`, `listLecturerAttendanceSessions`, and `getStudentAttendanceHistory`**

- Export `summarizeStudentAttendanceHistory` in `functions/src/attendance/domain.ts`.
- Implement `listLecturerAttendanceSessions` and `getStudentAttendanceHistory` in `functions/src/attendance/index.ts` using single-field equality queries (`lecturerUid ==`, `studentUid ==`, `courseOfferingId ==`) and backend joins/sorting.
- Re-export both callables in `functions/src/index.ts`.

- [ ] **Step 4: Run unit tests to verify pass**

Run: `npm --prefix functions test`
Expected: PASS.

---

### Task 3: Admin Domain Validators (Users, Academics, Portal, Support)

**Files:**
- Create: `functions/src/admin/domain.ts`
- Create: `functions/scripts/admin.test.cjs`
- Modify: `functions/package.json` (include `scripts/admin.test.cjs` in `test` script)

**Interfaces:**
- Consumes: `normalizeMatricNumber`, `studentEmailAlias`, `normalizeStaffId`, `staffEmailAlias` from `functions/src/authentication/index.ts`; `enrollmentDocumentId` from `functions/src/academics/index.ts`.
- Produces:
  - `AdminDomainError`
  - `validateCreateStudentInput(data)`
  - `validateUpdateStudentProfileInput(data)`
  - `validateCreateLecturerInput(data)`
  - `validateCourseInput(data)`
  - `validateCourseOfferingInput(data)` + `detectScheduleConflicts(newOffering, existingOfferings)`
  - `validateBulletinInput(data)`
  - `validateCalendarEventInput(data)`
  - `validateAcademicResultInput(data)` + `academicResultDocumentId(semesterId, courseId, studentUid)`
  - `validateSupportTicketInput(data)` + `validateUpdateSupportTicketInput(data)`

- [ ] **Step 1: Write failing unit tests in `functions/scripts/admin.test.cjs`**

Cover:
- Valid/invalid student creation (password < 6 rejected, matric normalized, masked IC validated, optional guardian normalized)
- Valid/invalid lecturer creation (`staffId` -> `@staff.smartumc.invalid`)
- Schedule slot validation (`startTime < endTime`, valid weekday) and venue/lecturer conflict detection
- Calendar event `endDate < startDate` rejected
- Academic result `gradePoint` outside `0.0..4.0` rejected, deterministic ID `{semesterId}_{courseId}_{studentUid}`
- Support ticket empty description rejected and status transitions validated.

- [ ] **Step 2: Run unit tests to verify they fail**

Run: `npm --prefix functions test`
Expected: FAIL (`lib/admin/domain.js` does not exist).

- [ ] **Step 3: Implement `functions/src/admin/domain.ts` and wire `admin.test.cjs` in `functions/package.json`**

Implement all pure validators and `AdminDomainError` with `HttpsError`-compatible codes (`invalid-argument`, `failed-precondition`, `permission-denied`, `not-found`, `already-exists`).

- [ ] **Step 4: Run unit tests to verify pass**

Run: `npm --prefix functions test`
Expected: PASS (all 4 unit test files green).

---

### Task 4: Super Admin User & Dashboard Overview Callables

**Files:**
- Create: `functions/src/admin/users.ts`
- Modify: `functions/src/index.ts`

**Interfaces:**
- Consumes: `requireActiveIdentity` (`functions/src/authorization/guard.ts`), `validateCreateStudentInput`, `validateUpdateStudentProfileInput`, `validateCreateLecturerInput`, `AdminDomainError` (`functions/src/admin/domain.ts`).
- Produces:
  - `getAdminDashboardOverview` (`super_admin`)
  - `listUsers` (`super_admin`)
  - `getStudentProfile` (`super_admin`)
  - `createSyntheticStudent` (`super_admin`, with Auth+Firestore rollback on failure, never stores password in Firestore, never auto-creates enrollments)
  - `updateStudentProfile` (`super_admin`)
  - `createSyntheticLecturer` (`super_admin`, with rollback on failure)
  - `updateUserStatus` (`super_admin`, blocks self-deactivation, updates Auth `disabled` + Custom Claims `active` + `users/{uid}.status` with rollback)

- [ ] **Step 1: Implement `functions/src/admin/users.ts`**

Implement the 7 callables cleanly with `rethrow(error)` mapping `AdminDomainError` -> `HttpsError`.

- [ ] **Step 2: Export all 7 callables in `functions/src/index.ts`**

- [ ] **Step 3: Build TypeScript and run unit tests**

Run: `npm --prefix functions test`
Expected: `tsc` compiles with 0 errors and all unit tests PASS.

---

### Task 5: Academic, Portal & Support Callables

**Files:**
- Create: `functions/src/admin/portal.ts`
- Modify: `functions/src/index.ts`

**Interfaces:**
- Consumes: `requireActiveIdentity`, `functions/src/admin/domain.ts`, `enrollmentDocumentId` (`functions/src/academics/index.ts`).
- Produces:
  - `upsertCourse` (`super_admin`)
  - `upsertCourseOffering` (`super_admin`, verifies `courseId`, `semesterId`, active `lecturerUid`, returns `conflicts` array)
  - `assignStudentEnrollment` (`super_admin`, deterministic `{offeringId}_{studentUid}`, verifies student role and offering consistency)
  - `updateEnrollmentStatus` (`super_admin`)
  - `upsertBulletin` (`super_admin`)
  - `upsertCalendarEvent` (`super_admin`)
  - `upsertAcademicResult` (`super_admin`, deterministic `{semesterId}_{courseId}_{studentUid}`)
  - `submitSupportTicket` (`student | lecturer | super_admin`)
  - `updateSupportTicket` (`super_admin`)

- [ ] **Step 1: Implement `functions/src/admin/portal.ts`**

- [ ] **Step 2: Export all 9 callables in `functions/src/index.ts`**

- [ ] **Step 3: Build TypeScript and run unit tests**

Run: `npm --prefix functions test`
Expected: `tsc` compiles with 0 errors and all unit tests PASS.

---

### Task 6: Least-Privilege `firestore.rules` (via `firestore-rules-author` Subagent)

**Files:**
- Modify: `firestore.rules` (MANDATORY: delegate authoring to `firestore-rules-author` subagent)
- Modify: `functions/scripts/verify-firestore-rules.mjs`

**Interfaces:**
- Enforces the exact 11-collection access matrix from Section 4 of [2026-12-18-phase-4a-backend-design.md](file:///d:/PROJECT/smartumc/docs/superpowers/specs/2026-12-18-phase-4a-backend-design.md):
  - Zero client writes (`allow create, update, delete: if false`) on all 11 collections.
  - `users/{uid}`: own `get` only; `list: if false`.
  - `attendanceSessions`, `attendanceRecords`: `allow read, write: if false`.
  - `courseOfferings`, `enrollments`: existing student/lecturer rules + `super_admin` `get, list`.
  - `bulletins`, `calendarEvents`: active users `get, list` only where `resource.data.status == 'published'`; `super_admin` `get, list` all.
  - `academicResults`: student `get, list` only where `resource.data.studentUid == request.auth.uid && resource.data.status == 'published'`; `super_admin` `get, list` all.
  - `supportTickets`: requester `get, list` only where `resource.data.requesterUid == request.auth.uid`; `super_admin` `get, list` all.
  - Catch-all `/{document=**}`: `allow read, write: if false`.

- [ ] **Step 1: Delegate `firestore.rules` update to `firestore-rules-author` subagent**

Provide the exact 11-collection matrix and current `firestore.rules`.

- [ ] **Step 2: Expand `functions/scripts/verify-firestore-rules.mjs`**

Add positive and negative rules assertions for `bulletins` (published vs draft), `calendarEvents` (published vs draft), `academicResults` (own published vs draft vs other student), `supportTickets` (own vs other user), `super_admin` reads, and client write denial on all 4 new collections.

- [ ] **Step 3: Run Firestore rules test against emulator**

Run: `npm --prefix functions run test:rules`
Expected: PASS (all rules checks green).

---

### Task 7: End-to-End Emulator Integration Tests & Documentation Update

**Files:**
- Create: `functions/scripts/admin-emulator.test.cjs`
- Modify: `functions/package.json` (include `scripts/admin-emulator.test.cjs` in `test:emulator`)
- Modify: `docs/database-schema.md` (document the code-verified 11-collection schema & callables)

**Interfaces:**
- Tests all 18 new/existing callables end-to-end against Auth, Firestore, and Functions Emulators (`demo-smartumc`).

- [ ] **Step 1: Write `functions/scripts/admin-emulator.test.cjs`**

Verify every Review Focus scenario:
1. Student & lecturer denied (`permission-denied`) on `super_admin` callables.
2. `createSyntheticStudent` creates Auth + Claims + `users/{uid}`, student signs in with matric + password, and no enrollment is auto-created.
3. `updateUserStatus` blocks self-deactivation and blocks deactivated student from calling `getStudentAttendanceHistory`.
4. `createSyntheticLecturer`, `upsertCourse`, `upsertCourseOffering` (with conflict check), `assignStudentEnrollment`, `updateEnrollmentStatus`.
5. `upsertBulletin`, `upsertCalendarEvent`, `upsertAcademicResult`, `submitSupportTicket` (by student) + `updateSupportTicket` (by admin).
6. `getAdminDashboardOverview` returns exact real Firestore counts.
7. `listLecturerAttendanceSessions` and `getStudentAttendanceHistory` (verified green, unverified yellow, closed-without-scan red, zero coordinate/cross-student leakage).

- [ ] **Step 2: Run full Functions unit + emulator + rules test suite**

Run:
- `npm --prefix functions test`
- `npm --prefix functions run test:emulator`
- `npm --prefix functions run test:rules`
Expected: All suites PASS with 0 failures.

- [ ] **Step 3: Update `docs/database-schema.md` with Stage 4A code-verified implementation**

---

## Self-Review Check
- **Spec coverage:** Every collection (11/11), every callable (23 total: 6 existing + 2 attendance + 7 user/overview + 8 academic/portal/support), Staff ID alias, and `firestore.rules` matrix from [2026-12-18-phase-4a-backend-design.md](file:///d:/PROJECT/smartumc/docs/superpowers/specs/2026-12-18-phase-4a-backend-design.md) is mapped to a task.
- **Type & name consistency:** `requireActiveIdentity`, `normalizeStaffId`, `staffEmailAlias`, `summarizeStudentAttendanceHistory`, `academicResultDocumentId`, and all callable names match across Tasks 1–7.
- **Review Focus:** All 5 failure modes are explicitly covered by unit or emulator tests in Tasks 2, 3, 6, and 7.

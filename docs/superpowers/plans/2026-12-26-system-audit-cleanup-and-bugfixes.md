# System Audit Cleanup, UX Polish, and Cross-Portal Bugfixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Eliminate cross-system bugs, dead settings, raw database IDs, and workflow friction across the SmartUMC Admin Portal, Lecturer Portal, and Student Mobile App before Stage 4C.

**Architecture:** Extends the existing Firebase Spark + Node Callable backend (`functions/`) with two audited administrative callables (`resetUserPassword` for student/lecturer support resets, and `deletePortalRecord` with enrollment-integrity checks), enriches `courseOfferings` schedule entries with `lecturerName`, wires live `FirebaseAttendanceRepository` in `StudentApplication`, fixes remaining dark-mode surfaces and interactive attendance filters on mobile, and upgrades Admin/Lecturer web tables with human-readable names, instant client-side search, grouped navigation, and 1-click session opening.

**Tech Stack:** TypeScript (Firebase Admin SDK + Cloud Functions v2 `onCall`), Flutter/Dart (Android + Web).

**Spec:** Approved inline Option 1 audit specification (2026-12-26).

## Global Constraints

- Zero new `pubspec.yaml` or `package.json` dependencies without explicit user approval.
- Synthetic demonstration data only; never store or log passwords in Firestore or audit logs.
- Enforce role hierarchy in backend callables: `admin` and `super_admin` may reset `student` and `lecturer` passwords, while only `super_admin` may reset `admin` passwords.
- All primary CTA buttons and active navigation states use solid SmartUMC primary blue (`#1A6EBF`).
- Zero em dashes in user-facing UI copy.
- Do not commit or push to Git unless explicitly asked by the user.

## Review Focus

1. Deleting a course or course offering that still has active student enrollments must fail with `failed-precondition` rather than leaving orphaned enrollments.
2. An `admin` (non-`super_admin`) calling `resetUserPassword` on an `admin` or `super_admin` UID must be rejected with `permission-denied`.
3. Searching for a student in Admin `Student Management` must never hide other students from `Course Registration` or `Academic Results` name lookups.
4. `StudentApplication` mounted without an explicit `attendanceRepository` override when Firebase is initialized must default to `FirebaseAttendanceRepository` so `AttendanceHistoryScreen` loads real records on Android.
5. `QrScannerScreen` and `AttendanceHistoryScreen` must render dark-aware surfaces in Dark Mode without hardcoded white cards.

---

### Task 1: Backend Password Reset, Safe Deletion, and Schedule Lecturer Metadata

**Files:**
- Modify: `functions/src/admin/users.ts`
- Modify: `functions/src/admin/portal.ts`
- Modify: `functions/src/admin/domain.ts`
- Modify: `functions/src/index.ts`
- Test: `functions/scripts/admin.test.cjs`

- [ ] Add `validateDeletePortalRecordInput` in `functions/src/admin/domain.ts` allowlisting `course`, `courseOffering`, `bulletin`, `calendarEvent`, and `academicResult`.
- [ ] Add `resetUserPassword` in `functions/src/admin/users.ts` (`admin` + `super_admin` for `student`/`lecturer`; `super_admin` only for `admin`).
- [ ] Enrich `upsertCourseOffering` in `functions/src/admin/portal.ts` with `lecturerName` on both the offering doc and each `schedule` entry, and add `deletePortalRecord` with active-enrollment protection.
- [ ] Export `resetUserPassword` and `deletePortalRecord` in `functions/src/index.ts` and verify `npm --prefix functions test`.

### Task 2: Core Identity & Student App Bugfixes

**Files:**
- Modify: `lib/core/authentication/auth_user.dart`
- Modify: `lib/core/academics/academic_models.dart`
- Modify: `lib/features/student/student_application.dart`
- Modify: `lib/features/student/attendance/qr_scanner_screen.dart`
- Modify: `lib/features/student/screens/student_academic_screens.dart`
- Modify: `lib/features/student/settings/student_settings_screens.dart`

- [ ] Parse optional `staffId` and `department` in `AuthUser.fromTrustedSources` and optional `lecturerName` in `TimetableEntry.fromMap`.
- [ ] Default `_attendanceRepository` to `FirebaseAttendanceRepository()` in `StudentApplication` when `Firebase.apps.isNotEmpty`.
- [ ] Fix dark-mode colors across `QrScannerScreen` (scaffold, text, camera placeholder, outcome sheet, fallback cards) and `AttendanceHistoryScreen` summary cards.
- [ ] Display `entry.lecturerName` on `_TimetableCard`, wire interactive Subject and Status filters on `AttendanceHistoryScreen`, and remove the redundant `Academic announcements` switch in `NotificationsScreen`.

### Task 3: Admin Portal Readable Names, Grouped Sidebar, Search, Password Reset & Full CRUD

**Files:**
- Modify: `lib/features/admin/admin_repository.dart`
- Modify: `lib/features/admin/super_admin_web_application.dart`
- Modify: `lib/features/admin/admin_student_views.dart`
- Modify: `lib/features/admin/admin_portal_views.dart`

- [ ] Add `resetUserPassword` and `deletePortalRecord` to `AdminRepository` and `FirebaseAdminRepository`.
- [ ] Decouple `_allStudents` from local search/status filtering in `SuperAdminWebApplication` for instant 0ms search without filtering out lookup maps, and group the Admin sidebar under `OVERVIEW`, `PEOPLE & ACADEMICS`, and `CAMPUS & GOVERNANCE`.
- [ ] Add `Reset Password` modal action on `AdminStudentProfileView` and `Lecturer Management`.
- [ ] Map raw `studentUid`, `courseId`, `courseOfferingId`, and `lecturerUid` to human-readable names across `AdminPortalSectionView`, add search filters + Edit/Delete actions, and style tables full-width with `#F8FAFC` headers.

### Task 4: Lecturer Portal Cleanup, 1-Click Open Session, and QR Course Switcher

**Files:**
- Modify: `lib/features/lecturer/lecturer_web_application.dart`
- Modify: `lib/features/lecturer/lecturer_views.dart`

- [ ] Remove the non-functional top-bar Notifications bell icon and dead local toggles/Edit button in `LecturerProfileView`, showing readable `Staff ID` and `Department` instead of raw `Account UID`.
- [ ] Add an `"Open session immediately"` toggle (default `true`) in `_createSessionDialog` so creating a session opens it in one step.
- [ ] Add a `Course Offering` dropdown alongside the `Session` dropdown on `LecturerQrSessionDetailsView`.

### Task 5: Full Verification & Live Relaunch

**Files:**
- Modify: `test/features/web_portals_test.dart`
- Modify: `test/features/polish_and_caching_test.dart`
- Modify: `test/features/student/settings/student_settings_screens_test.dart`

- [ ] Update stubs and add tests covering readable Admin lookup columns, Reset Password, 1-click Open Session, Student Attendance filters, and dark-mode QR Scanner.
- [ ] Run `npm --prefix functions test` and `flutter test --no-pub`.
- [ ] Restart `npm run dev` (32 functions) and hot-restart Chrome (plus Android phone if connected).

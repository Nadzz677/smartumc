# Student App Live Firebase Sync & End-to-End Testing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Connect all 5 remaining static Student mobile screens (`Events/Bulletins`, `Academic Calendar`, `Academic Progress/Results`, `Student Profile`, and `Help & Support`) to live Firebase Firestore streams and the `submitSupportTicket` Cloud Function, then verify cross-role real-time sync between Admin Web, Lecturer Web, and a Student Android phone on shared local Firebase Emulators.

**Architecture:** Introduce a single testable `StudentPortalRepository` interface with `FirebaseStudentPortalRepository` (real-time Firestore `snapshots()` compliant with `firestore.rules` + `submitSupportTicket` callable) and `DebugDemoStudentPortalRepository` (safe offline/test fallback). Wire the repository through `StudentApplication` into the 5 screens without altering existing `firestore.rules` or adding `pubspec.yaml` dependencies.

**Tech Stack:** Flutter/Dart, `cloud_firestore`, `cloud_functions`, Firebase Local Emulators (`demo-smartumc`), Android `adb reverse`.

**Spec:** `docs/superpowers/specs/2026-12-19-student-live-sync-design.md`

## Global Constraints

- Zero new `pubspec.yaml` dependencies.
- Zero `firestore.rules` weakenings; every query must satisfy existing least-privilege rules (`status == 'published'`, `studentUid == uid`, `requesterUid == uid`, own `users/{uid}`).
- Zero Firebase production (`smartumc-2cdc4`) modifications or deployments.
- Synthetic demonstration data only; never use real student records.
- No em dashes (`—`) in any new or edited user-facing copy; preserve light and dark themes.
- Preserve offline Debug Student Demo and all 83 existing Flutter tests.

## Review Focus

- **Bulletin category mismatch:** Admin can create bulletins with categories `'university'`, `'academic'`, `'general'`, or `'club'`. University tab must include all non-`'club'` categories so academic/general announcements never vanish silently.
- **Null/zero credit hours in GPA calculation:** `academicResults` allows nullable `creditHours`. GPA/CGPA computation must weight by positive credit hours when present and fall back to equal-weight average if all `creditHours` are null, never dividing by zero or producing `NaN`.
- **Unauthenticated or offline repository absence:** When `StudentPortalRepository` is omitted (e.g., direct widget tests or Debug Demo), every screen must render its clean empty/fallback state without throwing `FirebaseException` (`[core/no-app]`).
- **Profile field fallback:** Admin edits `contactEmail`, `phone`, `icNumber`, `programme`, `sponsor`, `guardianName`, `guardianPhone` on `users/{uid}`. Missing or empty fields must gracefully display `Not provided` (or `AuthUser.email` fallback for email) rather than blank lines or crashes.
- **Support ticket submission failure & validation:** If `submitSupportTicket` fails (e.g., network/emulator offline), `HelpSupportScreen` must show a friendly error snackbar and keep the sheet/form recoverable rather than claiming submission succeeded.

---

### Task 1: Student Portal Models, GPA Calculator & Repository Layer

**Files:**
- Create: `lib/features/student/portal/student_portal_models.dart`
- Create: `lib/features/student/portal/student_portal_repository.dart`
- Modify: `lib/features/student/demo/debug_student_demo.dart`
- Test: `test/features/student/portal/student_portal_repository_test.dart`

**Interfaces:**
- Produces in `student_portal_models.dart`:
  - `class StudentBulletin { id, title, body, category, audience, authorLabel, publishDate; bool get isClub; factory fromMap(String id, Map<String, dynamic> data); }`
  - `class StudentCalendarEvent { id, title, eventType, startDate, endDate, academicSession, description; DateTime? get startDateTime; factory fromMap(String id, Map<String, dynamic> data); }`
  - `class StudentAcademicResult { id, semesterId, academicSession, courseId, courseCode, courseName, creditHours, grade, gradePoint; factory fromMap(String id, Map<String, dynamic> data); }`
  - `class StudentGpaSummary { final double? latestSemesterGpa; final double? cgpa; final String? latestSemesterId; final int totalCredits; }`
  - `StudentGpaSummary computeStudentGpaSummary(List<StudentAcademicResult> results)`
  - `class StudentProfileDetails { displayName, matricNumber, email, contactEmail, phone, icNumber, programme, sponsor, guardianName, guardianPhone; factory fromMap(Map<String, dynamic> data); }`
  - `class StudentSupportTicket { id, ticketCode, subject, description, category, priority, status, resolutionNote; factory fromMap(String id, Map<String, dynamic> data); }`
- Produces in `student_portal_repository.dart`:
  - `abstract interface class StudentPortalRepository`:
    - `Stream<List<StudentBulletin>> watchPublishedBulletins();`
    - `Stream<List<StudentCalendarEvent>> watchPublishedCalendarEvents();`
    - `Stream<List<StudentAcademicResult>> watchPublishedResults(String studentUid);`
    - `Stream<StudentProfileDetails?> watchStudentProfile(String studentUid);`
    - `Stream<List<StudentSupportTicket>> watchSupportTickets(String studentUid);`
    - `Future<String> submitSupportTicket({required String subject, required String description, required String category, String priority = 'normal'});`
  - `class FirebaseStudentPortalRepository implements StudentPortalRepository`
  - `class EmptyStudentPortalRepository implements StudentPortalRepository` (emits empty streams / returns local ticket code for Demo)

- [ ] **Step 1: Write failing unit tests in `test/features/student/portal/student_portal_repository_test.dart`**
  - Test `StudentBulletin.fromMap` classifies `'club'` as `isClub == true` and `'university'` / `'academic'` / `'general'` as `isClub == false`.
  - Test `computeStudentGpaSummary` computes weighted GPA/CGPA accurately across semesters, handles empty list (`null` GPA/CGPA), and handles null `creditHours` without `NaN` or division-by-zero.
  - Test `StudentCalendarEvent.fromMap` parses `YYYY-MM-DD` `startDateTime` and handles missing/malformed dates safely.
  - Test `StudentProfileDetails.fromMap` maps present fields and leaves missing/blank strings null.

- [ ] **Step 2: Run test to verify it fails**
  - Run: `flutter test --no-pub test/features/student/portal/student_portal_repository_test.dart`
  - Expected: FAIL (`Target of URI doesn't exist`).

- [ ] **Step 3: Implement `student_portal_models.dart`, `student_portal_repository.dart`, and export `DebugDemoStudentPortalRepository` in `debug_student_demo.dart`**
  - `FirebaseStudentPortalRepository` uses `where('status', isEqualTo: 'published')` on `bulletins` and `calendarEvents`, `where('studentUid', isEqualTo: studentUid).where('status', isEqualTo: 'published')` on `academicResults`, `doc(studentUid)` on `users`, `where('requesterUid', isEqualTo: studentUid)` on `supportTickets`, and calls `httpsCallable('submitSupportTicket')`. Sort results client-side to avoid requiring custom Firestore composite indexes.

- [ ] **Step 4: Run test to verify it passes**
  - Run: `flutter test --no-pub test/features/student/portal/student_portal_repository_test.dart`
  - Expected: PASS (all unit tests green).

---

### Task 2: Connect Bulletins (`EventsScreen`) & Profile (`StudentProfileScreen`)

**Files:**
- Modify: `lib/features/student/screens/student_screens.dart`
- Modify: `lib/features/student/student_application.dart`
- Test: `test/features/student/portal/student_live_screens_test.dart`

**Interfaces:**
- Consumes: `StudentPortalRepository`, `StudentBulletin`, `StudentProfileDetails` from Task 1.
- Updates:
  - `EventsScreen({this.repository, super.key})`
  - `StudentProfileScreen({required this.user, required this.onOpenSettings, this.repository, super.key})`
  - `StudentApplication({..., this.portalRepository, ...})` (defaults to `FirebaseStudentPortalRepository()` when not in Debug Demo; Debug Demo injects `DebugDemoStudentPortalRepository()`).

- [ ] **Step 1: Write failing widget tests in `test/features/student/portal/student_live_screens_test.dart`**
  - Test `EventsScreen` renders University bulletins (`university`, `academic`) on the University tab, switches to Club Bulletins tab to show `club` bulletins, opens a detail sheet when tapped, and shows empty state when stream emits `[]`.
  - Test `StudentProfileScreen` renders Admin-updated `phone`, `icNumber`, `programme`, `sponsor`, and `guardianName` from `watchStudentProfile`, and falls back to `Not provided` when fields are absent.

- [ ] **Step 2: Run test to verify it fails**
  - Run: `flutter test --no-pub test/features/student/portal/student_live_screens_test.dart`
  - Expected: FAIL (`No named parameter with the name 'repository'`).

- [ ] **Step 3: Implement live `StreamBuilder` wiring in `EventsScreen`, `StudentProfileScreen`, and `StudentApplication`**
  - When `repository == null`, render the existing static fallback cleanly so standalone widget tests never require Firebase initialization.
  - Preserve dark/light theme styling and zero em dashes.

- [ ] **Step 4: Run tests to verify they pass**
  - Run: `flutter test --no-pub test/features/student/portal/student_live_screens_test.dart test/features/student/screens/student_profile_about_security_test.dart`
  - Expected: PASS.

---

### Task 3: Connect Academic Calendar & Academic Progress (`student_academic_screens.dart`)

**Files:**
- Modify: `lib/features/student/screens/student_academic_screens.dart`
- Modify: `lib/features/student/student_application.dart`
- Test: `test/features/student/portal/student_live_screens_test.dart`

**Interfaces:**
- Consumes: `StudentPortalRepository`, `StudentCalendarEvent`, `StudentAcademicResult`, `computeStudentGpaSummary` from Task 1.
- Updates:
  - `AcademicCalendarScreen({this.repository, super.key})`
  - `AcademicProgressScreen({required this.studentUid, this.repository, super.key})` (with optional `studentUid = ''` default so any existing const/no-arg test call remains source-compatible).

- [ ] **Step 1: Add failing widget tests to `test/features/student/portal/student_live_screens_test.dart`**
  - Test `AcademicCalendarScreen` highlights dates with published events and renders upcoming event cards with title, date, and type badge; shows empty state when stream emits `[]`.
  - Test `AcademicProgressScreen` renders computed GPA/CGPA, credit summary bar, and published course grade rows from `watchPublishedResults`; shows `-` / empty state when none published.

- [ ] **Step 2: Run test to verify it fails**
  - Run: `flutter test --no-pub test/features/student/portal/student_live_screens_test.dart`
  - Expected: FAIL.

- [ ] **Step 3: Implement live `StreamBuilder` wiring in `AcademicCalendarScreen` and `AcademicProgressScreen` and wire in `StudentApplication`**
  - Replace the existing `'—'` em dash in `AcademicProgressScreen` with `'-'`.
  - Add cyan dot indicator under calendar day numbers that match a published event's `startDate`.

- [ ] **Step 4: Run tests to verify they pass**
  - Run: `flutter test --no-pub test/features/student/portal/student_live_screens_test.dart test/features/student/screens/student_academic_screens_test.dart`
  - Expected: PASS.

---

### Task 4: Connect Help & Support Ticket Submission & Live Ticket List

**Files:**
- Modify: `lib/features/student/settings/student_settings_screens.dart`
- Modify: `lib/features/student/student_application.dart`
- Test: `test/features/student/portal/student_live_screens_test.dart`

**Interfaces:**
- Consumes: `StudentPortalRepository`, `StudentSupportTicket` from Task 1.
- Updates:
  - `HelpSupportScreen({required this.controller, this.onContactAdministrator, this.onOpenSecurityPassword, this.portalRepository, this.studentUid, super.key})`

- [ ] **Step 1: Add failing widget tests to `test/features/student/portal/student_live_screens_test.dart`**
  - Test submitting "Report a Technical Problem" calls `portalRepository.submitSupportTicket(...)` and shows confirmation snackbar containing returned `TCK-...` code.
  - Test error path: when `submitSupportTicket` throws, shows an error snackbar without claiming success.
  - Test **My Support Tickets** section displays live ticket code, status pill (`open` / `in_progress` / `resolved`), and Admin `resolutionNote`.

- [ ] **Step 2: Run test to verify it fails**
  - Run: `flutter test --no-pub test/features/student/portal/student_live_screens_test.dart`
  - Expected: FAIL.

- [ ] **Step 3: Wire `HelpSupportScreen` to `portalRepository.submitSupportTicket` and `watchSupportTickets`, and pass `portalRepository` + `widget.user.uid` from `StudentApplication`**
  - Keep existing `controller.recordProblemReport(...)` fallback when `portalRepository == null` so all existing settings tests remain green.

- [ ] **Step 4: Run full Flutter test suite**
  - Run: `flutter test --no-pub`
  - Expected: PASS (all existing 83 tests + new unit & widget tests passing with 0 failures).

---

### Task 5: Local Emulator Seed Data & Connected Cross-Device Testing (Chrome + Android Phone)

**Files:**
- Modify (scratch emulator seed only): `C:\Users\User\.gemini\antigravity\brain\ff1e2afd-d040-4435-b9da-28791dfe3736\scratch\seed-demo-lecturers.cjs`

- [ ] **Step 1: Extend local emulator scratch seed script**
  - Add 2 synthetic published bulletins (1 University, 1 Club), 2 synthetic published calendar events, and 2 published academic results + profile metadata (`phone`, `programme`, `sponsor`) for `DIT2026001`.
  - Re-run against local emulators (`demo-smartumc`).

- [ ] **Step 2: Configure Android USB port forwarding & launch Student App against shared Local Emulators**
  - Check connected Android device via `adb devices`.
  - Run `adb reverse tcp:9099 tcp:9099`, `adb reverse tcp:8080 tcp:8080`, `adb reverse tcp:5001 tcp:5001` so the Android phone reaches the PC's local Firebase Emulators cleanly on `127.0.0.1`!
  - Launch Student app on Android phone with `--dart-define=SMARTUMC_USE_FIREBASE_EMULATORS=true` alongside Chrome Web Portal (Super Admin `Nadzz67` & Lecturers `L101`–`L103`).

- [ ] **Step 3: Verify live cross-role sync checklist with the user**
  - Admin creates/edits a bulletin in Chrome → appears live on Student phone **Events**.
  - Admin adds a calendar event in Chrome → appears live on Student phone **Academic Calendar**.
  - Admin records & publishes a grade → updates GPA & results live on Student phone **Academic Progress**.
  - Admin updates `DIT2026001` profile → updates live on Student phone **Profile**.
  - Student submits a technical problem → appears in Admin **Support & System Management**; Admin resolves it → updates live on Student phone **Help & Support**.

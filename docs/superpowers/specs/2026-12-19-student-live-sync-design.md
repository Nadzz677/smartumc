# Student App Live Firebase Sync & End-to-End Connected Testing Design

**Date:** 2026-12-19  
**Status:** Proposed design — awaiting project director approval  
**Scope:** Connect all 5 remaining static/local Student mobile screens to the existing SmartUMC Firebase backend (`Firestore` real-time streams + `submitSupportTicket` Cloud Function) and verify live cross-role sync across Super Admin/Admin Web, Lecturer Web, and Student Android on shared local Firebase Emulators.

---

## 1. Intent & Why

SmartUMC's Admin Portal, Lecturer Portal, Firestore Security Rules (12 collections), and 28 Cloud Functions are implemented, and the Student app already reads live timetable/enrollments and attendance history. However, 5 Student screens still render static placeholders or local-only forms (`Events/Bulletins`, `Academic Calendar`, `Academic Progress/Results`, `Student Profile` metadata, and `Report a Technical Problem`). Connecting these screens to live Firebase streams completes full cross-role connectivity so edits made in Admin Web appear immediately on the Student Android phone.

## 2. Approaches Considered

1. **Approach 1 (Selected) — Wire all 5 Student screens + Test live on shared Local Firebase Emulators (Chrome Web + real Android phone via USB `adb reverse`):**
   - Zero Spark-to-Blaze billing setup needed before Stage 4C is finished; keeps production `smartumc-2cdc4` empty per `AGENTS.md`.
   - Real-time Firestore `snapshots()` and callable functions behave identically on local emulators and cloud Blaze later.
2. **Approach 2 (Deferred to Stage 4D) — Upgrade `smartumc-2cdc4` to Blaze and deploy live now:**
   - Premature before Stage 4C (Dynamic 60s QR & Geolocation) is completed.

## 3. Goals, Non-Goals & Constraints

- **Goals:**
  - Introduce a single, testable `StudentPortalRepository` interface (`FirebaseStudentPortalRepository` for real Auth/Firestore/Functions + `DebugDemoStudentPortalRepository` for Debug Student Demo so offline demo & existing widget tests remain 100% green).
  - Use Firestore real-time `snapshots()` with rules-compliant queries (`where('status', isEqualTo: 'published')`, `where('studentUid', isEqualTo: uid)`, `doc(uid)`) so Admin updates reflect immediately without restarting the Student app.
  - Wire `Report a Technical Problem` to the existing `submitSupportTicket` Cloud Function and display the student's submitted tickets & Admin resolution notes live.
  - Verify full cross-role sync with Chrome (Admin + Lecturer) and a real Android phone connected over `adb reverse` (`9099`, `8080`, `5001`) against the same emulator instance.
- **Non-Goals:**
  - No `firestore.rules` weakening (all 5 queries already satisfy the existing least-privilege rules).
  - No new `pubspec.yaml` dependencies.
  - No Firebase production deployment (`smartumc-2cdc4` remains untouched).
- **Constraints (`AGENTS.md`):**
  - Synthetic demo data only; zero real student records.
  - Keep existing Student dark/light theme, no em dashes (`—`) in UI copy, and preserve Debug Student Demo fallback.

## 4. Screen-by-Screen Connection Design

1. **Events / Bulletins (`EventsScreen`):**
   - Subscribes to `bulletins` where `status == 'published'`.
   - Splits into **University Bulletin** (`category != 'club'` / `university`, `academic`, `general`) and **Club Bulletins** (`category == 'club'`).
   - Renders clean Figma-style bulletin cards (title, category badge, publish date, author label, body preview, tap to read full details) with loading/empty/error states.
2. **Academic Calendar (`AcademicCalendarScreen`):**
   - Subscribes to `calendarEvents` where `status == 'published'`.
   - Groups/sorts chronologically by `startDate` (showing title, event type badge, date range, session, description) with loading/empty/error states.
3. **Academic Progress / Results (`AcademicProgressScreen`):**
   - Subscribes to `academicResults` where `studentUid == uid` and `status == 'published'`.
   - Computes real semester GPA and overall CGPA from published `gradePoint` and `creditHours` (shows `-` / empty state when none published — zero fake grades).
4. **Student Profile (`StudentProfileScreen`):**
   - Subscribes to own `users/{uid}` document.
   - Displays live values edited by Admin (`displayName`, `matricNumber`, `phone`, `icNumber`, `contactEmail`/`email`, `programme`, `sponsor`, `guardianName`, `guardianPhone`), falling back to `Not provided` when absent.
5. **Help & Support — Report a Technical Problem (`HelpSupportScreen`):**
   - Submitting the form calls `submitSupportTicket` (`subject`, `description`, `category`, `priority`) and returns the generated `ticketCode` (`TCK-XXXX`).
   - Shows a **My Support Tickets** list below the form subscribed to `supportTickets` where `requesterUid == uid`, reflecting live Admin status changes (`open`, `in_progress`, `resolved`) and `resolutionNote`.

## 5. End-to-End Verification Plan

1. Unit & widget tests covering `StudentPortalRepository` mapping, GPA calculation, bulletin tab filtering, profile live fields, and ticket submission.
2. Emulator seeding: add sample synthetic published bulletins, calendar events, and published results to the local emulator seed script.
3. Connected live test: run Chrome (Super Admin `Nadzz67` & Lecturers `L101`–`L103`) + Student Android phone (`DIT2026001` via `adb reverse` + `--dart-define=SMARTUMC_USE_FIREBASE_EMULATORS=true`) and verify:
   - Admin publishes a new bulletin → appears live in Student **Events**.
   - Admin adds a calendar event → appears live in Student **Academic Calendar**.
   - Admin publishes a course grade → GPA & course row appear live in Student **Academic Progress**.
   - Admin updates student phone/sponsor → updates live in Student **Profile**.
   - Student submits a technical problem → appears in Admin **Support & System Management**; Admin resolves it → resolution updates live on the Student phone.

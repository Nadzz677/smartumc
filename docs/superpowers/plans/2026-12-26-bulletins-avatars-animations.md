# Figma Bulletins + Document Preview, Admin Student Avatars & App Animations Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver Figma-accurate University & Club Bulletin cards with optional PDF/Image Document Preview, Admin Student Avatar upload syncing live to Student Profile, and smooth 60fps tab/sub-page/theme animations in the Student app.

**Architecture:** Extend `functions/src/admin/` (`domain.ts`, `users.ts`, `portal.ts`) to validate & persist `avatarDataUrl` on `users/{uid}` and optional bulletin details + `bulletinAttachments/{bulletinId}`. Update `firestore.rules` via `firestore-rules-author` and deploy rules to `smartumc-2cdc4`. Add `printing` (`^5.14.2`) to `pubspec.yaml` for inline PDF page rasterization. Build a conditional Web file picker (`lib/core/media/web_file_picker*.dart`) for Admin Web, remaster `EventsScreen` + add `DocumentPreviewScreen`, render avatars in `StudentProfileScreen`, and add smooth `AnimatedSwitcher` / `AnimatedContainer` transitions across `StudentApplication` and theme surfaces.

**Tech Stack:** Flutter/Dart, `printing` (`^5.14.2`), Cloud Firestore, SmartUMC Node Callable API (`functions/`), TypeScript.

**Spec:** `docs/superpowers/specs/2026-12-26-bulletins-avatars-animations-design.md`

## Global Constraints

- Only 1 approved new package in `pubspec.yaml`: `printing` (`^5.14.2`).
- Delegate `firestore.rules` edits strictly to the `firestore-rules-author` subagent; zero client writes anywhere.
- No em dashes (`—`) in user-facing copy; preserve light & dark modes and all existing 93 Flutter + 25 Functions tests.
- Validate all uploaded MIME types & payload sizes server-side; never expose credentials.

## Review Focus

- **Oversized or non-image/non-PDF uploads:** Reject files exceeding size limits or disallowed MIME types cleanly in both Admin Web UI and backend validation (`domain.ts`).
- **Corrupt base64 / invalid avatar data:** `StudentProfileScreen` and `DocumentPreviewScreen` must catch decode errors gracefully and show fallback icon/error state instead of throwing a red screen.
- **Draft bulletin attachments:** `bulletinAttachments/{bulletinId}` must mirror `status` (`draft` vs `published`) so students cannot read attachments of unpublished draft bulletins.
- **Android & Web compilation:** Conditional import (`dart.library.js_interop` / `web`) for Admin Web file picker must compile cleanly on Android arm64, Windows, Chrome Web, and `flutter test` VM.
- **Animation test stability:** `AnimatedSwitcher` and `AnimatedContainer` durations (180–350ms) must settle cleanly under `tester.pumpAndSettle()` with zero pending timers.

---

### Task 1: Backend Support for Student Avatars & Bulletin Details/Attachments + `firestore.rules`

**Files:**
- Modify: `functions/src/admin/domain.ts`
- Modify: `functions/src/admin/users.ts`
- Modify: `functions/src/admin/portal.ts`
- Modify: `firestore.rules` (via `firestore-rules-author` subagent)
- Test: `functions/scripts/admin.test.cjs`

- [ ] **Step 1:** Add failing unit tests in `functions/scripts/admin.test.cjs` verifying:
  - `validateCreateStudentInput` and `validateUpdateStudentProfileInput` accept valid `avatarDataUrl` (`data:image/jpeg;base64,...`) and reject oversized or non-image data URLs.
  - `validateBulletinInput` accepts optional `eventDate`, `eventTime`, `eventVenue`, `eventDeadline`, and optional `attachment` (`fileName`, `mimeType`, `dataBase64`, or `externalUrl`), rejecting disallowed MIME types and oversized base64.
- [ ] **Step 2:** Run `npm --prefix functions test` and confirm new tests fail (RED).
- [ ] **Step 3:** Implement validators in `domain.ts`, persist `avatarDataUrl` in `users.ts` (and expose in `serializeUserDoc`), persist bulletin metadata + `bulletinAttachments/{bulletinId}` in `portal.ts` (mirroring `status`), and invoke `firestore-rules-author` to add the `bulletinAttachments/{bulletinId}` read-only rule in `firestore.rules`.
- [ ] **Step 4:** Run `npm --prefix functions test` (GREEN) and deploy updated `firestore.rules` to `smartumc-2cdc4`.

---

### Task 2: Admin Web File Picker, Student Avatar Upload & Bulletin Attachment Dialog

**Files:**
- Create: `lib/core/media/web_file_picker.dart`
- Create: `lib/core/media/web_file_picker_stub.dart`
- Create: `lib/core/media/web_file_picker_web.dart`
- Modify: `lib/features/admin/admin_models.dart`
- Modify: `lib/features/admin/admin_student_views.dart`
- Modify: `lib/features/admin/admin_portal_views.dart`

- [ ] **Step 1:** Implement `pickWebAvatarDataUrl()` (picks image, resizes via Canvas to 256×256 JPEG data URI) and `pickWebBulletinAttachment()` (picks PDF or image up to 700 KB as base64 + filename + MIME type) with safe non-web stub.
- [ ] **Step 2:** Add avatar picker preview + upload/remove button to `AdminAddStudentView` and `AdminStudentProfileView` (`admin_student_views.dart`), displaying the circular avatar in Admin Student Profile too.
- [ ] **Step 3:** Enhance the Admin **Bulletin Management** create/edit dialog (`admin_portal_views.dart`) with optional `Event Date`, `Time`, `Venue`, `Deadline` fields and an optional **Attach PDF or Image** picker (plus optional external link fallback).
- [ ] **Step 4:** Run `flutter test --no-pub test/features/web_portals_test.dart` (GREEN).

---

### Task 3: Add `printing`, Remaster Figma Bulletin Cards, Document Preview & Live Student Avatar

**Files:**
- Modify: `pubspec.yaml` (add `printing: ^5.14.2`, run `flutter pub get`)
- Modify: `lib/features/student/portal/student_portal_models.dart`
- Modify: `lib/features/student/portal/student_portal_repository.dart`
- Create: `lib/features/student/screens/document_preview_screen.dart`
- Modify: `lib/features/student/screens/student_screens.dart`
- Test: `test/features/student/portal/student_live_screens_test.dart`

- [ ] **Step 1:** Add `printing: ^5.14.2` to `pubspec.yaml` and run `flutter pub get`.
- [ ] **Step 2:** Write failing tests in `test/features/student/portal/student_live_screens_test.dart` for:
  - Figma University (blue) & Club (orange/amber) bulletin cards showing organizer badge, structured event info box, and clickable attachment tile that navigates to `DocumentPreviewScreen`.
  - `DocumentPreviewScreen` rendering an inline image attachment and showing `Page 1 of N` controls / safe fallback for malformed data.
  - `StudentProfileScreen` rendering a valid base64 `avatarDataUrl` inside the circular avatar and falling back cleanly on malformed base64.
- [ ] **Step 3:** Update `StudentBulletin`, `StudentProfileDetails`, `StudentBulletinAttachment`, and `StudentPortalRepository.getBulletinAttachment(bulletinId)`.
- [ ] **Step 4:** Remaster `EventsScreen` cards to match the Figma video (`University Bulletin` blue + `Club Bulletins` orange/amber + structured detail box + attachment tile), implement `DocumentPreviewScreen` (image `InteractiveViewer` + `Printing.raster` PDF pages with `Page X of Y`), and render circular avatar in `StudentProfileScreen`.
- [ ] **Step 5:** Run `flutter test --no-pub test/features/student/portal/` (GREEN).

---

### Task 4: Smooth Interactive Navigation & Theme Animations + Full Verification & Live Relaunch

**Files:**
- Modify: `lib/features/student/student_application.dart`
- Modify: `lib/features/student/widgets/student_bottom_navigation.dart`
- Modify: `lib/features/student/widgets/student_page_scaffold.dart`
- Modify: `lib/features/student/settings/student_settings_widgets.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1:** Add directional slide + fade `AnimatedSwitcher` (240ms, `Curves.easeOutCubic`) in `StudentApplication` for bottom tab switching & sub-page push/pop transitions.
- [ ] **Step 2:** Add smooth active tab icon `AnimatedScale` + `AnimatedContainer` theme cross-fade in `StudentBottomNavigation`.
- [ ] **Step 3:** Add 350ms `themeAnimationDuration` + `Curves.easeInOutCubic` on `MaterialApp` (`lib/main.dart`) and `AnimatedContainer` (300ms) on `StudentPageScaffold`, `StudentCard`, and `SettingsSurfaceCard` for silky Light ↔ Dark transitions.
- [ ] **Step 4:** Run full verification: `npm --prefix functions test` + `flutter test --no-pub`, update 1 seeded University + 1 Club bulletin on `smartumc-2cdc4` with sample structured details & attachment so you can preview them immediately, and relaunch `npm run dev` + Android phone (`V2514`)!

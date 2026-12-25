# Figma Bulletins + Document Preview, Admin Student Avatars & App Animations Design

**Date:** 2026-12-26  
**Status:** Approved approach (Approach 1 + 1A inline PDF renderer) — awaiting plan sign-off  
**Scope:**
1. Remaster Student **University Bulletin** and **Club Bulletins** cards to match the Figma `umc---fyp` design, including optional structured event details and optional **PDF or Image attachment** that opens a Figma **Document Preview** screen.
2. Enable Admin Web (`Add New Student` & `Student Profile`) to pick/upload a **Student Profile Photo** that syncs live into the Student app's circular profile avatar.
3. Add smooth 60fps **navigation transitions** (bottom tabs & sub-pages) and **theme change cross-fade animations** (Light ↔ Dark) across the Student mobile app.

---

## 1. Approaches & Selection

- **Approach 1 + 1A (Selected — 100% Free Firebase Spark Compatible):**
  - **Student Avatars:** Admin Web picks an image via native browser file input (`web` conditional helper, zero new web packages), resizes & compresses it via HTML Canvas to 256×256 JPEG (`data:image/jpeg;base64,...`, max ~60 KB), and saves it in `users/{uid}.avatarDataUrl` through `createSyntheticStudent` / `updateStudentProfile`.
  - **Bulletin Attachments (Optional PDF or Image):** Admin Web picks an optional `.pdf` or image file (up to 700 KB) OR enters an optional external URL in **Bulletin Management**. Inline file bytes are stored in a dedicated `bulletinAttachments/{bulletinId}` Firestore document so listing `bulletins` remains lightweight and fast; `bulletins/{bulletinId}` stores only lightweight attachment metadata (`attachmentName`, `attachmentType`, `attachmentUrl`, `hasInlineAttachment`) plus optional structured event details (`eventDate`, `eventTime`, `eventVenue`, `eventDeadline`).
  - **Inline PDF Preview:** Add `printing` (`^5.14.2`, uses Android's built-in `PdfRenderer` + Web `pdf.js`) to render PDF pages inline inside our Figma `DocumentPreviewScreen` with `Page 1 of N` navigation and pinch-to-zoom `InteractiveViewer`. Image attachments render inline with `InteractiveViewer` directly.
- **Approach 2 (Deferred):** Third-party external storage (Cloudinary/Supabase) — unnecessary extra service/keys for FYP scope.

## 2. Security & Rules Alignment

- Update `firestore.rules` via the mandatory `firestore-rules-author` subagent to add a least-privilege read-only rule for `bulletinAttachments/{bulletinId}` (`isAdmin() || (authenticatedActiveUser() && resource.data.status == 'published')`; zero client writes) and deploy to `smartumc-2cdc4`.
- Validate base64 attachment MIME type (`application/pdf`, `image/png`, `image/jpeg`, `image/webp`) and maximum payload size (<= 980,000 chars base64) and avatar data URI (`data:image/...`, <= 120,000 chars) server-side in `functions/src/admin/domain.ts`.
- Keep all writes inside trusted backend callables (`upsertBulletin`, `createSyntheticStudent`, `updateStudentProfile`) with audit logging.

## 3. UI & Animation Details

- **Bulletin Cards (`EventsScreen`):**
  - University tab uses SmartUMC blue/cyan accents (`#0085B0` / `#1A6EBF`) with school icon circle; Club tab uses warm orange/amber accents (`#EA580C` / `#D97706`) with club group icon circle.
  - Full Figma card structure: circular org icon + uppercase organizer label + date, bold title, full readable body, optional structured key-value detail box (`Date`, `Time`, `Venue`, `Deadline`), and optional clickable **Attachment** tile (`PDF Document` / `Image Attachment` + chevron) that navigates to **Document Preview**.
- **Document Preview (`DocumentPreviewScreen`):**
  - Figma top bar (`<-` + `Document Preview`), centered white document card, title/type header, pinch-to-zoom image or multi-page rasterized PDF canvas, and `Page X of Y` controls (plus `Open External Link` fallback when an external URL is attached).
- **Student Profile Avatar (`StudentProfileScreen`):**
  - Renders `avatarDataUrl` (decoded `MemoryImage` or `NetworkImage`) clipped cleanly inside the 104×104 circular avatar with smooth fallback to the existing `Icons.person_outline` icon when absent.
- **Interactive Animations:**
  - `StudentApplication`: `AnimatedSwitcher` (240ms, `Curves.easeOutCubic`) with directional horizontal slide + fade when switching bottom tabs and subtle vertical slide + fade when pushing/popping sub-pages.
  - `StudentBottomNavigation`: `AnimatedContainer` (300ms) for bar theme transition + `AnimatedScale` (180ms) on active tab icons.
  - `SmartUMCBootstrapApp`, `StudentPageScaffold`, `StudentCard`, `SettingsSurfaceCard`: `themeAnimationDuration: const Duration(milliseconds: 350)`, `themeAnimationCurve: Curves.easeInOutCubic`, and `AnimatedContainer` (`300ms`) for smooth Light ↔ Dark cross-fade.

# TemuTim — Lengkapi Profil

Target: the two user-supplied Figma screenshots, top and scrolled portfolio section. Source screen 390 × 844. Native status/navigation bars are provided by Android; no fake iPhone chrome is drawn.

Implemented: fixed gradient header, original brand/robot, original prototype SVG icons rendered to local PNG assets, rounded scrolling panel, actual account name/NIM, five programme options, independent skill/interest selection, optional experience with a separate optional certificate, native file picker and PDF/JPG/PNG signature/10 MiB limit, fixed save and four-tab visual navigation with Profil active. The other three tab destinations are a later screen task, not placeholder routes.

Verified students continue from email verification. An existing account missing NIM can edit identity by tapping its name card. NIM is captured from new registrations into an app-private local draft. Passwords are never saved in drafts or Firestore.

Profile reads/writes use the default Firestore database, `users/{uid}`. The repository validates the actual Firebase session and awaits a server transaction. Local draft is retained over older remote values, cleared only after confirmed save; an unknown remote state blocks replacement and offers retry. No automated account creation, email sending, rule deployment or billing changes were made.

Optional portfolio and experience-certificate selections are real. Selected files are uploaded only on save to new private `portfolios/{uid}/{random-id}` and `certificates/{uid}/{random-id}` objects. Metadata is committed with the profile; no public download URL is created by this code. A certificate is accepted only while experience text is present. Selections remain in memory until save and must be selected again after app termination. Replaced/removed/uncommitted private objects are intentionally not automatically deleted: an ambiguous commit may still reference an uploaded object. Retention cleanup requires a later server policy.

## Cloud prerequisites not yet verified live

Default Firestore database and reviewed owner-only rules are required for profile load/save. The two `.rules` files here are candidates; **do not blindly replace live rules**. Merge after reading existing rules and run authenticated rules tests before deployment. Rules have not been deployed or emulator-tested in this change.

Cloud Storage additionally requires an enabled bucket and Firebase's Blaze billing plan. Do not upgrade or activate billing without the user's explicit choice. Without Storage, save without an optional portfolio; without Firestore, the app presents a retryable load error and does not claim a save succeeded.

UI previews use the explicitly named Nadia test fixture. They do not imply a real profile was written. Real end-to-end cloud save/upload remains pending service configuration and a signed-in, verified campus account.

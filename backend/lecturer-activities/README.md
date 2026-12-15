# Kebutuhan kegiatan dosen — Figma 21

Open Beranda Dosen → Buat kebutuhan → choose Karya ilmiah/Pengabdian → Lanjut. Complete Detail, Mahasiswa, Waktu; Tinjau kebutuhan shows a review without writing. Simpan kebutuhan writes the private brief and returns to Kegiatanmu only after server acknowledgement.

## Firebase rollout

Copy the **entire** `firestore.rules` in this folder into project `temutim-5b2f5` → Firestore Database → Rules → Publish. It includes the existing student profile, teamNeeds and lecturer registration rules plus the new lecturer activity block. No email service, Cloud Functions or paid plan is required for these Firestore records.

Records: `lecturerAccounts/{firebaseAuthUid}/activities/{activityId}`. Verified campus owner plus lecturer enrollment or existing trusted lecturer claim only. NIP remains in the private parent lecturer account. A brief does not grant admin privileges, create real invitations or add members.

Dates use UTC midnight calendar days. Two preset Mondays start at least14days ahead, with an additional real start date picker. Duration/roles/hours follow Figma by activity kind. Form retry retains the document ID; transactions preserve createdAt, increment revision for content changes and read back from server before updating Home.

Production data was not created during implementation verification. Rules were checked against a local demo Firestore emulator:34activity checks plus19registration and33team-needs regression checks. User publication and a real lecturer save remain external rollout checks.

Reference: `design/temutim-lecturer-needs-scripter.js`, `design/temutim-lecturer-needs-check.png`. Exact existing Manrope/robot/navigation assets are reused; new arrow/calendar PNGs are raster exports of the reference SVGs. Flutter goldens omit native system status/navigation indicators.

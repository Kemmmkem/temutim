# Kriteria mahasiswa dosen — kelompok peran

User-approved UX: numeric total, then editable role groups. A group contains a name, student quantity, and explicit skills. Scientific/community kinds provide different role suggestions; custom names and the full searchable skill catalog remain available for both. Suggestions never silently erase entered roles or skills.

Bounds: total1–100students;1–5groups; each group1–100students and1–6distinct known skills, with2–3recommended. All quantities must sum to the total. Reducing a total retains entered groups and shows a correction message. Type switching changes suggestions/duration/hours but retains groups. Empty students-step geometry, original Manrope/robot/header/footer/nav and input style follow the supplied screenshot.

## Firebase rollout

Publish the **entire** `firestore.rules` in this folder to project `temutim-5b2f5` → Firestore Database → Rules. It contains prior student profile/team/lecturer registration rules plus both lecturer activity schemas. The old published rules accept only fixed2/3student schema1 records; this update is required for the numeric grouped form.

New activities remain private: `lecturerAccounts/{uid}/activities/{activityId}`. Schema2 stores `roles:[{title,quantity,skillIds}]`, with server validation of count totals, allowed skills, types, fields, dates, revision and timestamps. Existing schema1 activity documents continue to decode and remain authorized. No migration or data deletion is required. Same-form retries use the original ID; UI returns to Home only after server readback.

Server checks are deliberately bounded to5role groups so the full schema validation stays within Firestore's evaluation limit. Each group can represent many students. Maximum stress case5groups ×6skills ×100students is covered by local rules checks.

No production samples/accounts/emails are created during verification. Real save verification requires a user-owned activity after rules publication.

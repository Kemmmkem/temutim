# Lecturer Time step — inline date range

User-requested references: codex-clipboard-877ca0bc-2e0c-41f3-83de-5af7c141c2c9.png (initial Time step), codex-clipboard-06ddc2d0-5c25-44a9-bfcb-c1fb52dee328.png (second month), and codex-clipboard-057f244f-5383-4aad-80fe-c47076c0dbac.png (weekly commitment/mode). Existing robot, Manrope, gradient header, lecturer icons, pinned steps, action footer and navigation are reused. Only Time receives the reference's extra spacing below the header.

Two consecutive Monday-first Indonesian calendar months appear inline. Small previous/next controls navigate the month window. Past dates cannot be selected. First tap selects a green start, second tap selects a red end; an earlier second tap starts a new range. Tapping after a completed range starts another range. Same-day and cross-year schedules are supported. The form starts with an empty range and empty hours. Review stays disabled until both dates and1–168whole hours/week are present. Type changes and backtracking retain the schedule and role groups.

New schedules serialize as schema3, retaining the private path lecturerAccounts/{uid}/activities/{id}, server timestamps, revision checks, same-ID retries, and server readback. Schema1/2 records retain their original fixed durations and hours and remain readable. Home summaries use the real selected period for schema3.

## Firebase publication

Publish the complete **RULES-JADWAL-LENGKAP.txt** (identical to firestore.rules) to the existing project temutim-5b2f5. It merges all prior profile/team/enrollment/activity rules and adds schema3 validation through activityScheduleValid. Earlier schema2 rules still reject arbitrary end dates and hours, so this publication is needed for the new schedule form. No production fixture data or accounts are written by verification.

Local rules checks:34legacy activity,28schema2 groups,26schema3 schedule,19lecturer enrollment,33team needs =140passed. Maximum5groups×6skills×100students passes for schema2 and schema3. Invalid date times, backwards dates, years after2100, hours0/169/fractional, unknown types/skills, tampered fields, wrong owners and unverified users are rejected. Redundant role checks were removed to stay within the1000-expression limit; keys()/matches()/toSet() still reject invalid container/string types, with explicit negative cases verified.

No emulator restart, project reset, Git commit/push or unrelated deployment is part of this change. A user-owned form was observed open on the old Time step, so installation must preserve it or wait until the user is ready to close it.

Final verification:202Flutter tests passed, Flutter analyze reported No issues found, Android debug build with lib/main.dart succeeded in97.8s, and scoped git diff --check passed. User confirmed rules publication and explicitly authorized closing the old unsaved form. adb install -r succeeded. Normal launcher retained the lecturer session after one retry. Native Pengabdian form verified with a local-only draft:7students/one role, inline calendars,2Nov–18Dec2026,11hours/week,Hybrid, exact values in review. Simpan kebutuhan was never tapped. Agent-created test draft was discarded and app returned to Home. No production schema3 save was performed by the agent.

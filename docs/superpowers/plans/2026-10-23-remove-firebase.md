# Complete Firebase Removal Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Ensure the delivered Flutter app and active repository backend use Supabase only.

**Architecture:** Remove Firebase initialization, packages, Android plugin/config, and active deployable backend configs after Supabase flows are verified. Keep remote Firebase resources untouched as rollback until separately approved.

**Tech Stack:** Flutter/Dart, Gradle Kotlin DSL, Supabase CLI, Flutter tests, Android debug build.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Do not enable Blaze, deploy Firebase Functions, or delete/alter remote Firebase resources.
- Preserve source-control rollback until cutover approval.
- Final app contains no Firebase SDK imports, initialization, or service calls.
- Supabase RLS and Storage policies pass before Firebase guards are removed.
- No Firebase dummy accounts, rows, or files are imported.

## Review Focus
- Clean install without Firebase config; test startup.
- Offline startup; test recoverable state.
- Android build without Google Services plugin; test debug build.
- Repository search finds no active Firebase runtime/config.
- Rollback; verify remote Firebase project remains untouched.

### Task 1: Remove client SDK
**Files:** Modify pubspec.yaml, pubspec.lock, android/app/build.gradle.kts, android/settings.gradle.kts, account_service_test.dart, account_network_error_test.dart, email_code_service_test.dart. Delete lib/firebase_options.dart and android/app/google-services.json.

- [ ] Replace Firebase test doubles with Supabase fakes.
- [ ] Remove Firebase packages, initialization, generated options and Google Services config.
- [ ] Run flutter pub get, flutter test, flutter analyze; confirm pass.

### Task 2: Remove active backend configs and refresh docs
**Files:** Modify README.md, docs/ARCHITECTURE.md, docs/FEATURE_STATUS.md and docs/FIREBASE.md; create docs/SUPABASE.md; remove or archive backend Firebase deployment configs.

- [ ] Preserve reviewed source-control history; no deployable Firebase config remains active.
- [ ] Update setup/status docs to name Supabase as the only app backend.
- [ ] Search for Firebase imports/symbols/Android plugin/deploy config; expect no active references.
- [ ] Run Flutter tests/analyzer, supabase test db, and flutter build apk --debug; confirm pass.

### Task 3: Cutover gate

- [ ] On a Supabase test project, verify student signup/confirmation/profile/upload/team, lecturer activity/invitations, Admin login/competition/report/dashboard, recovery and sign-out.
- [ ] Confirm app logs/build show no Firebase initialization or traffic.
- [ ] Present evidence and request explicit approval before deleting/disabling any remote Firebase resource.


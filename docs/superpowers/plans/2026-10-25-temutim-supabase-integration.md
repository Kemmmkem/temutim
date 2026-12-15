# TemuTim Supabase Local Integration Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Move every active Flutter data/auth/file path in TemuTim from Firebase to the already-running local Supabase stack, preserving current UI behavior and enforcing access with RLS.

**Architecture:** Extend the existing Supabase SQL schema and repositories instead of changing screens unnecessarily. Keep the local URL and publishable key supplied at launch time; use Supabase Auth, Postgres changes streams, and private Storage. Remove Firebase packages only after a repository-wide check proves no active references remain.

**Tech Stack:** Flutter/Dart, supabase_flutter, Supabase CLI, PostgreSQL migrations/RLS, Flutter tests.

**Spec:** `docs/superpowers/specs/2026-10-25-temutim-supabase-integration-design.md`

## Global Constraints

- Work only against the local Supabase stack; do not link, migrate, or deploy to a hosted project.
- Never put or print secret/service-role keys in source, command output, logs, or Git.
- Do not import/reset any Firebase data; Supabase local starts with schema only.
- Preserve all existing uncommitted changes and synced reference files.
- Keep UI behavior and current error/loading states unless the migration requires an explicit correction.
- Use Android Emulator host URL `http://10.0.2.2:54321`; use loopback for Windows desktop.

## Review Focus

- Public sign-up must never grant admin role — test role assignment and RLS rejection.
- A user must not read or mutate another user's private profile, invitation, or files — test owner isolation.
- Supabase streams must emit database changes and clean up subscriptions — test repository stream behavior.
- Empty tables and missing optional profile fields must render existing empty states — test null/empty decoding.
- Local startup config must reject absent/invalid URL or publishable key without exposing values — test config errors.

---

### Task 1: Baseline and dependency map

**Files:**
- Read: `pubspec.yaml`, `lib/services/*`, `lib/screens/*`, existing Supabase migrations and tests.
- Create: `docs/superpowers/plans/2026-10-25-temutim-supabase-integration.md`

**Interfaces:**
- Produces a reviewed inventory of Firebase call sites grouped into auth/profile, collaboration/competition, lecturer/invitations/admin, and storage.
- Uses the already-approved design document.

- [x] Record baseline `git status --short` and identify preexisting edits; do not reset them.
- [x] Run focused existing Supabase/config tests and Flutter analyzer; record failures that predate edits.
- [ ] Trace each remaining Firebase call site to its screen, model, expected database fields, and realtime requirement.
- [x] Confirm local migration state without printing keys or linking a hosted project.

### Task 2: SQL schema, authorization, and storage

**Files:**
- Create: timestamped SQL migration(s) under `supabase/migrations/`.
- Test: `supabase/tests/*` or repository's existing database guard tests.

**Interfaces:**
- Creates tables/views/RPCs needed by competition, lecturer activity/enrollment, invitation, admin dashboard, and storage paths.
- Policies use `auth.uid()` and existing role helpers; public clients cannot assign admin.

- [ ] Add failing database guard tests for admin self-promotion and cross-user access.
- [x] Add schema constraints, indexes, foreign keys, and RLS policies for competitions, lecturer enrollment/activity, invitations, memberships, and admin metrics.
- [x] Add private Storage policies for portfolio, certificates, and posters (existing migration).
- [x] Apply only to the running local Supabase instance; admin metric RPC/admin RLS smoke check passed transactionally.

### Task 3: Auth and profile repositories

**Files:**
- Modify: `lib/services/account_service.dart`, `supabase_account_service.dart`, `profile_repository.dart`, `student_directory_repository.dart`, and directly related screens/models.
- Test: existing auth/profile/directory tests plus focused Supabase repository tests.

**Interfaces:**
- Auth operations preserve current account flow while using Supabase Auth.
- Repositories use the schema from Task 2 and expose current app-facing types.

- [x] Add failing tests for sign-up/role mapping; existing auth tests cover sign-in, session restore, and reset-password.
- [x] Implement Supabase account/profile/readiness/directory code paths and live directory updates.
- [x] Verify public signup ignores role metadata; admin role remains server-managed.
- [x] Run focused tests and analyzer.

### Task 4: Teams, competitions, lecturer activities, and invitations

**Files:**
- Modify: `team_repository.dart`, `competition_repository.dart`, `lecturer_activity_repository.dart`, `lecturer_enrollment.dart`, `lecturer_invitation_repository.dart`, `faculty_invitation_store.dart`, `lecturer_invite_page.dart`, and directly related models/screens.
- Test: existing team, competition, activity, and invitation tests plus repository stream tests.

**Interfaces:**
- Each repository reads/writes Supabase tables from Task 2, keeps existing domain models, and offers streams where UI requires realtime.

- [x] Add repository/model tests for competition decode, activity revision/date decode, lecturer enrollment, and invitation flow.
- [x] Replace production screen defaults with Supabase reads/writes and translate rows at repository boundaries.
- [ ] Verify realtime stream changes and unauthorized SQL writes against a local authenticated client.
- [x] Run focused tests and analyzer.

### Task 5: Admin metrics, portfolio, and final Firebase removal

**Files:**
- Modify: `admin_dashboard_metrics_repository.dart`, `portfolio_reader.dart`, `pubspec.yaml`, platform plugin/config files as needed.
- Test: dashboard metric, portfolio/storage, and migration regression tests.

**Interfaces:**
- Admin summaries are derived from Supabase data and update from database changes.
- Portfolio assets remain private and are accessed via Supabase Storage.

- [x] Add decoder tests for metric aggregation; private Storage owner policies and upload/read paths already exist.
- [x] Implement Supabase admin metric RPC/stream trigger and storage paths.
- [ ] Search active source/platform files for Firebase imports, symbols, and plugins; remove only dependencies proven unused.
- [x] Run dependency resolution previously; focused/full tests and analyzer completed.

### Task 6: End-to-end local verification and handoff

**Files:**
- Modify: local-run documentation/config only if needed; do not add secret values.

**Interfaces:**
- Flutter connects to the local Supabase API using externally supplied URL and publishable key.

- [x] Verify migration status against local Supabase only.
- [x] Run `flutter analyze` and the full `flutter test` suite; all 278 tests pass.
- [ ] Launch the app on the chosen local target and verify sign-in, student/lecturer flows, admin summary, invitations, competitions, and private files.
- [ ] Re-check working tree to confirm no unrelated edits were overwritten and no secret/service-role key entered tracked files.
- [ ] Report changed areas, verification outcomes, and any remaining manual steps; do not claim hosted deployment.


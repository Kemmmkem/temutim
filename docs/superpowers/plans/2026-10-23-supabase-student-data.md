# Supabase Student Data Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Replace Firestore student profiles, readiness, directory, and team-needs data with Postgres.

**Architecture:** Typed tables link to Supabase Auth UUIDs. RLS enforces ownership; only allowlisted fields enter matchmaking directory reads.

**Tech Stack:** Flutter/Dart, supabase_flutter, Postgres migrations, RLS, pgTAP, Flutter tests.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Start with empty tables; import no Firebase dummy data.
- Enable RLS before exposing tables through the Data API.
- Private profiles/team needs are owner-only.
- Directory excludes email, NIM, file metadata, and private experience details.
- No Firebase SDK types remain in affected repositories.

## Review Focus
- Partial profile rejected; test validation.
- Cross-student read/write denied; test RLS.
- Empty/unknown taxonomy values; test decoding.
- Readiness deactivation removes visibility; test state.
- Concurrent team-needs edits; test conflict.

### Task 1: Schema and policies
**Files:** Create supabase/migrations/202610230002_student_data.sql and supabase/tests/database/student_data_rls_test.sql.
**Interfaces:** student_profiles, student_directory, student_readiness, team_needs owned by Auth UUID.

- [ ] Write pgTAP tests for ownership, cross-user denial, verified-email write, and directory field allowlist.
- [ ] Run supabase test db and confirm failure before schema.
- [ ] Implement columns, constraints, indexes, safe projection, and least-privilege RLS.
- [ ] Run supabase test db and confirm pass.

### Task 2: Profile repository
**Files:** Modify lib/services/profile_repository.dart and, if needed, lib/models/student_profile.dart. Test profile_test.dart, profile_draft_test.dart, profile_restore_test.dart, profile_offline_test.dart.
**Interfaces:** SupabaseProfileRepository implements ProfileRepository; local draft behavior remains.

- [ ] Test row mapping, optional fields, failed-load draft preservation, and revision-safe saves.
- [ ] Replace Firestore document transactions with Postgres row operations and updated_at.
- [ ] Preserve mergeDraftOver so failed loads cannot erase unseen server fields.
- [ ] Run profile tests and flutter analyze; confirm pass.

### Task 3: Directory, readiness and team repositories
**Files:** Modify lib/services/student_directory_repository.dart, lib/services/team_repository.dart and dependent student screens. Test student_directory_test.dart, team_need_test.dart, team_flow_regression_test.dart, readiness_calendar_test.dart.
**Interfaces:** SupabaseStudentDirectoryRepository and SupabaseTeamRepository preserve consumer contracts.

- [ ] Test ownership, visibility/readiness changes, idempotent saves, and revision conflict.
- [ ] Implement typed queries/streams and Postgres mapping.
- [ ] Ensure matching reads only approved directory projection.
- [ ] Run named tests, flutter analyze, and supabase test db; confirm pass.

**Execution order:** Requires Supabase Auth and Foundation. Admin metrics depends on these tables.


# Supabase Lecturer Collaboration Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Replace Firestore lecturer enrollment, activities, membership, rosters, and invitations with Postgres and Realtime.

**Architecture:** Lecturer role remains trusted. Multi-row activity and invitation changes use transactional Postgres functions; RLS protects ownership and permitted student participation.

**Tech Stack:** Flutter/Dart, supabase_flutter, Postgres, RLS, SQL functions, Realtime, pgTAP, Flutter tests.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Lecturer role cannot be assigned through a client-writable profile field.
- Invitation transitions are validated by the database.
- Realtime exposes only rows allowed by RLS.
- No service-role credential is shipped in Flutter.

## Review Focus
- Student creating lecturer activities; test denial.
- Lecturer editing another lecturer activity; test denial.
- Duplicate member/invitation; test uniqueness/idempotency.
- Illegal invitation terminal-state transition; test denial.
- Revoked role performing new protected write; test denial.

### Task 1: Tables and policies
**Files:** Create supabase/migrations/202610230003_lecturer_collaboration.sql and supabase/tests/database/lecturer_collaboration_rls_test.sql.
**Interfaces:** lecturer_profiles, lecturer_activities, activity_rosters, activity_members, lecturer_invitations.

- [ ] Write pgTAP tests for role-gated creation, owner-only edits, student participation, duplicates, and valid invitation transitions.
- [ ] Run supabase test db and confirm failure before schema.
- [ ] Implement tables, keys, constraints, indexes, transactional functions, and RLS.
- [ ] Run supabase test db; confirm pass.

### Task 2: Enrollment, activities and invitations
**Files:** Modify lib/services/lecturer_enrollment.dart, lecturer_activity_repository.dart, lecturer_invitation_repository.dart, faculty_invitation_store.dart and dependent screens. Test lecturer_registration_service_test.dart, lecturer_activity_test.dart, activity_membership_test.dart, lecturer_invite_test.dart, invitations_test.dart, faculty_invitation_flow_test.dart.
**Interfaces:** Supabase stores/repositories preserve screen-facing contracts and typed models.

- [ ] Test enrollment, activity CRUD/schedules, roster/member counts, send/accept/reject, retry, and duplicates.
- [ ] Replace Firestore transactions/listeners with Postgres functions and Realtime streams.
- [ ] Map database errors to current Indonesian messages without leaking SQL.
- [ ] Run named tests and flutter analyze; confirm pass.

**Execution order:** Requires Supabase Auth and Student Data plans.


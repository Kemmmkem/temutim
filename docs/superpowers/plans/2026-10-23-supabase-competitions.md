# Supabase Competitions Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Replace Firestore competition management, student discovery, audit history, and scheduled transitions.

**Architecture:** Postgres stores competition/audit rows. A transaction-safe function checks Admin role, expected revision, and valid state transition. Supabase Cron runs idempotent due-state transitions.

**Tech Stack:** Flutter/Dart, supabase_flutter, Postgres, RLS, SQL functions, Supabase Cron/pg_cron, pgTAP, Flutter tests.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Only trusted Admin mutates competitions.
- Students read only published student-targeted rows before deadline.
- Every mutation creates an immutable audit revision in the same transaction.
- Scheduled transitions are due-only and idempotent.

## Review Focus
- Deadline visibility boundary; test before/after.
- Stale expected revision; test conflict.
- Illegal state transition; test matrix.
- Audit mutation/deletion; test RLS denial.
- Repeated cron run; test idempotency.

### Task 1: Tables, policies and lifecycle
**Files:** Create supabase/migrations/202610230004_competitions.sql, supabase/tests/database/competitions_rls_test.sql, and competition_transitions_test.sql.
**Interfaces:** competitions, competition_audit_logs, save_competition(uuid,jsonb,integer), transition_due_competitions().

- [ ] Test Admin mutation, student eligibility, immutable audit, revision conflict, and transitions with pgTAP.
- [ ] Run supabase test db and confirm failure before migration.
- [ ] Implement constraints, indexes, RLS, atomic save plus audit.
- [ ] Implement idempotent transition_due_competitions; schedule publish every 15 minutes and end every 60 minutes with pg_cron.
- [ ] Verify cron definitions and database tests.

### Task 2: Flutter repository/screens
**Files:** Modify lib/services/competition_repository.dart, lib/models/competition.dart, lib/admin/admin_competitions_page.dart, competition_editor_page.dart, lib/screens/competition_explore_page.dart, competition_detail_page.dart. Test competition_explore_test.dart, competition_detail_test.dart, admin_role_test.dart.

- [ ] Test Admin watch, published student watch, revision checks, and state errors.
- [ ] Replace Firestore queries/transactions with Supabase queries/RPCs.
- [ ] Run competition tests and flutter analyze; confirm pass.

**Execution order:** Requires Supabase Auth. Admin metrics depend on these tables.


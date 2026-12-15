# Supabase Admin Realtime Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Replace Firestore Admin reports/dashboard aggregation with protected realtime Postgres summaries.

**Architecture:** Postgres triggers update a bounded summary row in the source transaction. Admin clients subscribe only to it; aggregate contains no names, NIMs, emails, or file metadata.

**Tech Stack:** Flutter/Dart, supabase_flutter Realtime, Postgres triggers/functions, RLS, pgTAP, Flutter tests.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Metrics contain counts and allowlisted categories only.
- Admin alone reads the aggregate; clients cannot write it.
- Source and aggregate changes are atomic; deletes reverse contributions once.
- Unique student totals deduplicate across teams, activities and invitations.
- No Firebase SDK remains in Admin repositories.

## Review Focus
- Update/delete delta applied once; test full mutation sequence.
- Duplicate membership; test unique count.
- Unknown taxonomy; test allowlist.
- Student/lecturer aggregate access; test RLS denial.
- Reconnect listener; test fresh snapshot and no duplicate deltas.

### Task 1: Aggregate triggers and tests
**Files:** Create supabase/migrations/202610230006_admin_metrics.sql and supabase/tests/database/admin_metrics_test.sql.
**Interfaces:** admin_dashboard_metrics singleton and triggers consume student, team, lecturer, invitation, and competition tables.

- [ ] Test insert/update/delete, deduplication, allowlist, and non-Admin denial with pgTAP.
- [ ] Run supabase test db; confirm failure before triggers.
- [ ] Implement bounded profile/program/skill/interest/readiness/activity/position/member/invitation/competition totals.
- [ ] Add triggers for each source and confirm atomic update/delete deltas.
- [ ] Run database tests and confirm pass.

### Task 2: Repository and Admin screens
**Files:** Modify lib/services/admin_dashboard_metrics_repository.dart, admin_collaboration_repository.dart, lib/models/admin_dashboard_metrics.dart, admin_collaboration_report.dart, lib/admin/admin_shell.dart, admin_dashboard_page.dart, admin_report_page.dart. Test admin_role_test.dart; create supabase_admin_metrics_test.dart.

- [ ] Test first snapshot, update, cancel/reconnect, stale timestamp, empty metrics, and non-Admin denial.
- [ ] Replace Firestore streams with Supabase Realtime and restrict publication/RLS.
- [ ] Run Admin tests, flutter analyze, supabase test db; confirm pass.

**Execution order:** Requires Auth, Student Data, Lecturer Collaboration, and Competitions plans.


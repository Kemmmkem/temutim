# Admin Lecturer Dashboard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a concise campus decision dashboard for lecturer participation, activity development, activity type, and student involvement.

**Architecture:** Extend the admin aggregate contract and Supabase RPC with anonymous counts, then render those values using existing TemuTim cards and chart components. No individual lecturer identity leaves the database.

**Tech Stack:** Flutter, Dart, Supabase/PostgreSQL

**Spec:** `docs/superpowers/specs/2026-11-19-admin-lecturer-dashboard-design.md`

## Global Constraints

- Reuse the existing TemuTim design tokens.
- Keep all data aggregate and admin-only.
- Use one focused widget test and Flutter analyzer for lean verification.

## Review Focus

- Zero lecturers must not divide by zero.
- Empty monthly data must render an honest empty state.
- Filled positions must never display above requested positions.
- Both activity types must remain visible when one has a zero value.
- Narrow screens must not overflow.

---

### Task 1: Aggregate contract

**Files:**
- Modify: `lib/models/admin_dashboard_metrics.dart`
- Create: `supabase/migrations/202611190001_admin_lecturer_decision_metrics.sql`

- [ ] Add active lecturer, active activity, monthly activity, and lecturer-only student involvement aggregates.
- [ ] Decode absent fields safely for compatibility with an older RPC.

### Task 2: Lecturer dashboard UI

**Files:**
- Modify: `lib/admin/admin_report_page.dart`
- Modify: `lib/admin/admin_charts.dart`
- Test: `test/admin_lecturer_dashboard_test.dart`

- [ ] Write and run a failing focused widget test.
- [ ] Render participation, six-month activity trend, type pie chart, and student involvement cards.
- [ ] Run the focused test and analyzer.

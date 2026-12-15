# Admin Dashboard Hero Hierarchy Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move dashboard identity into a red hero card and restyle competition management as a secondary white card.

**Architecture:** Keep both cards as private widgets in `AdminDashboardPage`. Reuse existing design tokens and competition callbacks; only presentation and ordering change.

**Tech Stack:** Flutter, Dart, flutter_test

**Spec:** `docs/superpowers/specs/2026-11-19-admin-dashboard-hero-hierarchy-design.md`

## Global Constraints

- Preserve competition creation behavior and metrics copy.
- Reuse `adminRedGradient` and `TemuTimWarmGradientArtwork` for the dashboard hero.
- Add no dependencies and make no data-layer changes.

## Review Focus

- Dashboard title and subtitle must not be duplicated.
- Red dashboard hero must remain above the white competition card in loading and loaded states.
- White competition card must retain a visible `Tambah lomba` action.
- Long competition status text must remain ellipsized on narrow devices.
- Both card surfaces must retain sufficient text contrast.

---

### Task 1: Dashboard and competition card hierarchy

**Files:**
- Modify: `test/admin_dashboard_page_test.dart`
- Modify: `lib/admin/admin_dashboard_page.dart`

**Interfaces:**
- Consumes: existing competition totals, deadlines, and `_openCompetitions` callback
- Produces: `admin-dashboard-hero` gradient card and `admin-competition-hero` white card

- [ ] **Step 1: Write failing widget assertions**

Assert one dashboard title/subtitle, a gradient `admin-dashboard-hero`, a white shadowed `admin-competition-hero`, and dashboard-before-competition ordering.

- [ ] **Step 2: Run focused test and verify failure**

Run `flutter test --no-pub test/admin_dashboard_page_test.dart`.

- [ ] **Step 3: Implement the two-card hierarchy**

Remove the standalone page header, add `_dashboardHero`, restyle `_primaryAction`, and insert both cards in loading and loaded lists.

- [ ] **Step 4: Verify focused tests and static analysis**

Run the dashboard widget tests and `flutter analyze --no-pub`.


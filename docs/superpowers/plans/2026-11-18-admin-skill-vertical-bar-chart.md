# Admin Skill Vertical Bar Chart Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show the most common student profile skills in a compact, accessible horizontal bar chart.

**Architecture:** Merge every profile skill catalog entry with `profiles.bySkill` in `AdminDashboardOverview`, then render all normalized horizontal bars inside `_skillPriorities` using Flutter layout primitives.

**Tech Stack:** Flutter, Dart, flutter_test

**Spec:** `docs/superpowers/specs/2026-11-18-admin-skill-vertical-bar-chart-design.md`

## Global Constraints

- Add no chart dependency.
- Use `profiles.bySkill`; do not infer availability from team demand or readiness.
- Keep textual values available for accessibility and automated verification.

## Review Focus

- Zero-count skills must be excluded.
- Equal counts must use deterministic skill-id ordering.
- All-empty profile skill data must hide the chart.
- Long skill labels must not overflow narrow screens.
- Bars must use one shared demand scale.

---

### Task 1: Vertical skill chart

**Files:**
- Modify: `test/admin_dashboard_page_test.dart`
- Modify: `lib/admin/admin_dashboard_page.dart`

**Interfaces:**
- Consumes: `AdminDashboardOverview.topSkillGaps`
- Produces: dashboard widgets keyed `admin-skill-bar-<skillId>` with visible student counts

- [ ] **Step 1: Write the failing widget test**

Assert that the existing dashboard fixture renders one keyed vertical bar per top skill, retains each `ready/demand` value as text, and no longer renders the old inline status copy.

- [ ] **Step 2: Run the focused test and verify it fails**

Run: `flutter test --no-pub test/admin_dashboard_page_test.dart`

- [ ] **Step 3: Implement the chart in `_skillPriorities`**

Use equal-width skill columns, a shared maximum-demand scale, stacked ready/unmet segments, clamped ratios, ellipsized two-line labels, and semantic value descriptions.

- [ ] **Step 4: Verify focused and project checks**

Run the dashboard widget tests followed by `flutter analyze --no-pub`.


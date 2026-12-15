# Student Profile Layout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove wasted fixed space from the mobile student profile while preserving profile editing and invitation access.

**Architecture:** The shared navigation derives its height from whether it hosts the floating invitation shortcut. The profile opts out of that shortcut and places its edit action inside its existing scroll view.

**Tech Stack:** Flutter, Dart, flutter_test

**Spec:** `docs/superpowers/specs/2026-11-27-student-profile-layout-design.md`

## Global Constraints

- Keep the invitation shortcut unchanged on non-profile student pages.
- Keep `edit-profile` and navigation keys stable for existing tests.
- Do not modify lecturer or admin profile pages.

## Review Focus

- Compact navigation must not clip tab labels.
- Profile must retain a working invitation entry in its header.
- Edit profile must remain reachable by scrolling on short screens.
- Pages showing the invitation shortcut must retain space for it.
- Bottom safe-area spacing must remain intact.

---

### Task 1: Responsive student navigation height

**Files:**
- Modify: `lib/widgets/student_navigation.dart`
- Test: `test/student_navigation_test.dart`

**Interfaces:**
- Consumes: `showInvitationShortcut: bool`
- Produces: navigation height of `134 * scale` with shortcut and `76 * scale` without it

- [ ] Add a widget test asserting both height modes.
- [ ] Run the focused test and confirm it fails.
- [ ] Derive the outer `SizedBox` height from `showInvitationShortcut`.
- [ ] Run the focused test and confirm it passes.

### Task 2: Compact student profile actions

**Files:**
- Modify: `lib/screens/my_profile_page.dart`
- Test: `test/profile_test.dart`

**Interfaces:**
- Consumes: existing `onEdit`, `onInvitations`, and `onNavigate` callbacks
- Produces: scrollable `edit-profile` action and compact `StudentNavigation`

- [ ] Add assertions that the profile navigation hides the floating invitation shortcut and the edit button belongs to the scrollable content.
- [ ] Run the focused test and confirm it fails.
- [ ] Move the edit button into the scroll content after identity and set `showInvitationShortcut: false` on profile navigation.
- [ ] Run profile and navigation tests and confirm they pass.
- [ ] Run `flutter analyze` on the modified files.


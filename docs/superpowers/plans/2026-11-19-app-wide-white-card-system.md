# TemuTim App-wide White Card System Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menyeragamkan seluruh card konten putih TemuTim dengan outline pink lembut, radius konsisten, dan shadow halus seperti card Ringkasan Kampus.

**Architecture:** Definisikan token dan helper card pada design system bersama, hubungkan `CardTheme` aplikasi, lalu migrasikan card putih berbasis `Container`, `Material`, dan `DecoratedBox` per area pengguna. Pengecualian visual tetap eksplisit agar form, navigasi, dialog, media, dan card gradient tidak ikut berubah.

**Tech Stack:** Flutter, Dart, Material 3, flutter_test.

**Spec:** `docs/superpowers/specs/2026-11-19-app-wide-white-card-system-design.md`

## Global Constraints

- Pertahankan seluruh business logic, data, navigasi, copy, dan layout isi.
- Jangan mengubah input, dialog, sheet, bottom navigation, app bar, page background, poster/media, button, chip, badge, skeleton, atau card gradient/berwarna.
- Surface putih; outline `Color(0xFFF1D9DF)`; shadow burgundy 8–10%; radius standard 18, compact 14, large 20–24.
- Pertahankan struktur `Material`/`InkWell`, semantics, clipping, dan touch target.
- Tidak menambah dependency.

## Review Focus

- Nested card tidak boleh terlihat lebih berat daripada parent; representative nested-card test harus memeriksa compact style.
- Card interaktif harus tetap menghasilkan `InkWell` dan callback tap; representative interaction test harus tetap lulus.
- Semantic/selected/error border tidak boleh ditimpa warna default; source audit memeriksa override tetap ada.
- Shadow tidak boleh menyebabkan overflow atau clipping pada mobile viewport; existing preview/widget tests menjadi regression gate.
- Structural white surfaces tidak boleh memperoleh shadow; source audit dan pengecualian file memastikan navigation/form tetap utuh.

---

### Task 1: Shared white-card primitives

**Files:**
- Modify: `lib/widgets/temutim_design_system.dart`
- Modify: `lib/main.dart`
- Create: `test/temutim_card_style_test.dart`

**Interfaces:**
- Produces: `temutimCardBorderColor`, `temutimCardShadows`, `temutimCompactCardShadows`, `temutimCardDecoration(...)`, `temutimCardShape(...)`.

- [ ] Write failing tests for standard/compact radius, border color, shadow, optional semantic border override, and global `CardTheme`.
- [ ] Run `flutter test test/temutim_card_style_test.dart` and confirm the new API is missing.
- [ ] Implement tokens/helpers and connect `ThemeData.cardTheme` without changing unrelated theme settings.
- [ ] Run the targeted test and confirm PASS.

### Task 2: Shared, entry, and student card migration

**Files:**
- Modify: scoped files under `lib/widgets/` and student/auth files under `lib/screens/` that contain actual white content cards.
- Test: existing account, home, profile, recommendations, competition, invitation, team, and navigation widget tests.

**Interfaces:**
- Consumes: shared primitives from Task 1.

- [ ] Inventory every explicit white surface in the scoped files and classify it as content card or exclusion.
- [ ] Add representative widget assertions for white surface, outline, and shadow where existing tests do not cover them.
- [ ] Migrate only content cards to the shared decoration/shape while retaining interaction structure and semantic borders.
- [ ] Run the scoped student/auth/widget regression tests and fix styling-only regressions.

### Task 3: Lecturer card migration

**Files:**
- Modify: lecturer and faculty files under `lib/screens/` and `lib/widgets/` containing white content cards.
- Test: existing lecturer, faculty, portfolio, readiness, and invitation widget tests.

**Interfaces:**
- Consumes: shared primitives from Task 1.

- [ ] Classify lecturer/faculty white surfaces against the exclusions.
- [ ] Add representative assertions for standard, compact/nested, and interactive lecturer cards.
- [ ] Apply shared style without changing scheduling, invitations, availability, or repository behavior.
- [ ] Run lecturer/faculty regression tests and confirm PASS.

### Task 4: Admin card migration

**Files:**
- Modify: white content cards under `lib/admin/`.
- Test: existing admin dashboard, report, navigation, and metrics tests.

**Interfaces:**
- Consumes: shared primitives from Task 1.

- [ ] Replace duplicated Ringkasan Kampus card values with shared tokens as the visual baseline.
- [ ] Migrate report, management, collaboration, competition, and chart content cards.
- [ ] Keep admin bottom navigation, hero gradients, charts, icon tiles, and controls excluded.
- [ ] Run admin regression tests and confirm PASS.

### Task 5: App-wide audit and verification

**Files:**
- Modify: `docs/superpowers/plans/2026-11-19-app-wide-white-card-system.md` checklist only.

**Interfaces:**
- Consumes: all migrated areas.

- [ ] Format every modified Dart file with `dart format`.
- [ ] Audit remaining `Card`, explicit white `BoxDecoration`, and white `Material` occurrences; document each remaining category as an intended exclusion or migrate it.
- [ ] Run all relevant targeted widget tests.
- [ ] Run `flutter analyze` and require no new issue.
- [ ] Review the diff to ensure no business logic, navigation, data, or unrelated dirty-worktree changes were overwritten.

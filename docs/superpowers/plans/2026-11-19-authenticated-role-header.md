# Authenticated Role Header Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menyamakan posisi, ukuran, warna, dan role badge header pada seluruh destination utama TemuTim setelah login.

**Architecture:** Buat satu `AuthenticatedBrandHeader` dan konstanta page inset/gap, lalu ganti header duplikat pada destination utama mahasiswa, dosen, dan admin. Detail/form tetap mempertahankan header masing-masing.

**Tech Stack:** Flutter, Dart, Material 3, flutter_test.

**Spec:** `docs/superpowers/specs/2026-11-19-authenticated-role-header-design.md`

## Global Constraints

- Main page inset: left/right 20 px, top 32 px.
- Header: logo merah 24 px, gap 8 px, TemuTim 18 px weight 750, role badge 11 px, gap konten 22 px.
- Role hanya `Mahasiswa`, `Dosen`, atau `Admin`.
- Detail, form, edit, settings, recovery, dan back-button flow dikecualikan.
- Jangan mengubah business logic, repository, navigation, atau bottom navigation.

## Review Focus

- Header ganda akibat header lama yang tidak dihapus.
- Perbedaan top inset karena nested `SafeArea` atau padding lama.
- Overflow pada lebar 320 px dan text scaling.
- Badge role salah pada destination yang dinavigasi lewat push.
- Detail/form tidak boleh memperoleh authenticated role header.

---

### Task 1: Shared authenticated header

**Files:**
- Create: `lib/widgets/authenticated_brand_header.dart`
- Create: `test/authenticated_brand_header_test.dart`

- [ ] Tulis failing widget tests untuk tiga role, ukuran logo, warna, weight 750, dan layout sempit.
- [ ] Implement enum role, shared insets/gap, dan `AuthenticatedBrandHeader`.
- [ ] Jalankan targeted test sampai PASS.

### Task 2: Student main destinations

**Files:**
- Modify: `lib/screens/student_home.dart`
- Modify: `lib/screens/competition_explore_page.dart`
- Modify: `lib/screens/my_teams_page.dart`
- Modify: `lib/screens/my_profile_page.dart`
- Test: existing student home/explore/team/profile tests.

- [ ] Tambahkan representative assertions bahwa tiap destination memakai role Mahasiswa dan inset yang sama.
- [ ] Ganti header duplikat dengan shared header tanpa mengubah isi atau navigation.
- [ ] Jalankan student regression tests.

### Task 3: Lecturer main destinations

**Files:**
- Modify: `lib/screens/lecturer_home_page.dart`
- Modify: `lib/screens/lecturer_invitations_page.dart`
- Modify: `lib/screens/lecturer_profile_page.dart`
- Test: existing lecturer home/invitations/profile tests.

- [ ] Tambahkan representative assertions role Dosen dan top inset.
- [ ] Terapkan shared header serta hapus header duplikat.
- [ ] Jalankan lecturer regression tests.

### Task 4: Admin main destinations

**Files:**
- Modify: `lib/admin/admin_dashboard_page.dart`
- Modify: `lib/admin/admin_report_page.dart`
- Modify: `lib/admin/admin_profile_page.dart`
- Modify: `lib/admin/admin_ui.dart`
- Test: existing admin dashboard/report/navigation tests.

- [ ] Ganti brand row Dashboard dan `AdminPageHeader` dengan shared role Admin header.
- [ ] Selaraskan Profile Admin tanpa mengubah hero profil.
- [ ] Jalankan admin regression tests.

### Task 5: Cross-role verification

- [ ] Format seluruh file yang diubah.
- [ ] Audit semua destination utama memiliki tepat satu authenticated header.
- [ ] Jalankan targeted tests lintas role.
- [ ] Jalankan `flutter analyze --no-pub`.
- [ ] Periksa diff agar tidak ada perubahan pada detail/form/business logic.

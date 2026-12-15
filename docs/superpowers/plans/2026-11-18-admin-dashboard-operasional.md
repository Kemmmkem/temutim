# Admin Dashboard Operasional Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengubah Beranda admin menjadi ringkasan operasional yang langsung menunjukkan kondisi kampus, perhatian mendesak, kondisi kolaborasi, skill prioritas, dan tindakan berikutnya.

**Architecture:** Turunkan presentasi dashboard dari `AdminDashboardMetrics` dan daftar `Competition` yang sudah tersedia. Logika pemilihan insight dibuat sebagai fungsi/model kecil yang dapat diuji, sedangkan `AdminDashboardPage` hanya menyusun bagian yang memiliki data dan menyediakan navigasi tindakan.

**Tech Stack:** Flutter, Dart, widget test, model/repository TemuTim yang sudah ada.

**Spec:** `docs/superpowers/specs/2026-11-18-admin-dashboard-operasional-design.md`

## Global Constraints

- Tidak mengubah skema Supabase atau menambahkan dependency.
- Tidak menggunakan data contoh atau mengubah halaman Laporan, Kelola, dan Profil.
- Nilai yang tidak tersedia tidak boleh ditampilkan sebagai nol yang menyesatkan.
- Bagian kosong disembunyikan atau diganti satu empty state yang relevan.
- Warna memakai design system warm burgundy–crimson–coral TemuTim.

## Review Focus

- Snapshot metrik `null` saat data masih dimuat harus menghasilkan skeleton/status, bukan angka nol.
- Peta undangan tanpa key `pending` harus dianggap belum ada undangan tertunda.
- Skill dengan demand sama harus memiliki urutan stabil dan maksimal tiga baris.
- Deadline yang sudah lewat tidak boleh disajikan sebagai tenggat mendatang.
- Layar sempit dan text scale besar tidak boleh overflow.

---

### Task 1: Ringkasan operasional yang dapat diuji

**Files:**
- Create: `lib/models/admin_dashboard_overview.dart`
- Create: `test/admin_dashboard_overview_test.dart`

**Interfaces:**
- Consumes: `AdminDashboardMetrics?`, `List<Competition>`, dan waktu referensi `DateTime`.
- Produces: `AdminDashboardOverview.from(...)`, `attentionCount`, `pendingInvitations`, `openPositions`, `readyStudents`, `topSkillGaps`, dan `priorityCompetitions`.

- [ ] **Step 1: Write failing model tests**

Uji snapshot lengkap, snapshot `null`, key `pending` yang hilang, maksimal tiga skill dengan urutan stabil, deadline lewat, dan pengurutan masalah publikasi sebelum deadline.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/admin_dashboard_overview_test.dart --reporter expanded`
Expected: FAIL karena `AdminDashboardOverview` belum ada.

- [ ] **Step 3: Implement the overview model**

Tambahkan factory `AdminDashboardOverview.from({required AdminDashboardMetrics? metrics, required List<Competition> competitions, required DateTime now})` dan value types untuk gap skill serta prioritas.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/admin_dashboard_overview_test.dart --reporter expanded`
Expected: PASS.

### Task 2: Susun ulang Beranda admin

**Files:**
- Modify: `lib/admin/admin_dashboard_page.dart`
- Create: `test/admin_dashboard_page_test.dart`

**Interfaces:**
- Consumes: `AdminDashboardOverview` dari Task 1 dan callback/navigasi yang sudah ada.
- Produces: kartu dengan key `admin-campus-summary`, `admin-attention-summary`, `admin-collaboration-summary`, `admin-skill-priorities`, dan `admin-priority-list`.

- [ ] **Step 1: Write failing widget tests**

Uji urutan bagian, angka dari data nyata, maksimal tiga prioritas, ketiadaan grafik kosong, partial metrics, serta tidak ada overflow pada ukuran `360×800` dengan text scale `1.3`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/admin_dashboard_page_test.dart --reporter expanded`
Expected: FAIL karena key dan susunan baru belum ada.

- [ ] **Step 3: Implement the operational layout**

Pertahankan kartu ringkasan atas, tambahkan kartu perhatian dan kolaborasi, tampilkan maksimal tiga skill, pindahkan aksi cepat ke bawah insight, serta render daftar prioritas maksimal tiga item.

- [ ] **Step 4: Hide empty analytics**

Jangan render grafik musiman, gap skill, atau insight mahasiswa saat datanya kosong; tampilkan hanya satu empty state relevan bila semua insight tidak tersedia.

- [ ] **Step 5: Run widget tests**

Run: `flutter test test/admin_dashboard_page_test.dart --reporter expanded`
Expected: PASS tanpa exception/overflow.

### Task 3: Verifikasi regresi admin

**Files:**
- Modify only if required by failures: `test/admin_dashboard_metrics_test.dart`

**Interfaces:**
- Consumes: seluruh perubahan Task 1–2.
- Produces: bukti bahwa parsing metrik lama dan alur dashboard tetap bekerja.

- [ ] **Step 1: Format changed Dart files**

Run: `dart format lib/models/admin_dashboard_overview.dart lib/admin/admin_dashboard_page.dart test/admin_dashboard_overview_test.dart test/admin_dashboard_page_test.dart`
Expected: semua file terformat.

- [ ] **Step 2: Run focused tests**

Run: `flutter test test/admin_dashboard_metrics_test.dart test/admin_dashboard_overview_test.dart test/admin_dashboard_page_test.dart --reporter expanded`
Expected: PASS.

- [ ] **Step 3: Run static analysis**

Run: `flutter analyze`
Expected: No issues found.

- [ ] **Step 4: Inspect the dashboard on a phone-sized viewport**

Pastikan ringkasan, perhatian, kolaborasi, dan tindak lanjut terbaca sebelum bagian tambahan; tidak ada angka contoh atau kartu kosong.

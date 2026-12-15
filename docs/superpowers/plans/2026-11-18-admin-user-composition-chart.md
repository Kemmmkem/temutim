# Admin User Composition Chart Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengganti KPI mahasiswa/dosen dengan donut chart komposisi pengguna pada dashboard admin.

**Architecture:** `AdminDashboardPage` merender widget komposisi privat yang memakai `CustomPainter`. Data tetap berasal dari `AdminDashboardMetrics`; tidak ada perubahan repository atau Supabase.

**Tech Stack:** Flutter, Dart, flutter_test

**Spec:** `docs/superpowers/specs/2026-11-18-admin-user-composition-chart-design.md`

## Global Constraints

- Tidak menambah dependency chart.
- Jangan menggambar proporsi jika salah satu nilai belum tersedia.
- Lomba aktif dan kebutuhan tim tetap KPI terpisah.

## Review Focus

- Nilai mahasiswa jauh lebih besar daripada dosen tetap menghasilkan arc valid.
- Nilai nol untuk kedua kategori tidak membagi dengan nol.
- Data dosen `null` tidak divisualisasikan sebagai nol.
- Label tetap terbaca pada lebar 360 px dan text scale 1.3.
- Painter memiliki semantics yang menyebut kedua jumlah.

---

### Task 1: Donut chart komposisi pengguna

**Files:**
- Modify: `lib/admin/admin_dashboard_page.dart`
- Test: `test/admin_dashboard_page_test.dart`

**Interfaces:**
- Consumes: `AdminProfileMetrics.total` dan `AdminLecturerMetrics.total`.
- Produces: widget bernilai key `admin-user-composition` dan painter key `admin-user-composition-chart`.

- [ ] Tulis tes widget gagal untuk total, legenda, painter, serta KPI tersisa.
- [ ] Jalankan tes dan pastikan gagal karena chart belum ada.
- [ ] Implementasikan widget dan painter minimal.
- [ ] Jalankan tes dashboard dan analisis statis.
- [ ] Jalankan aplikasi pada emulator Android dan verifikasi visual.


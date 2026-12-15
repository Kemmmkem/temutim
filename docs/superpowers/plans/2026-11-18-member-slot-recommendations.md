# Member-slot Recommendations Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menghasilkan rekomendasi kandidat yang dihitung terpisah untuk kebutuhan skill setiap posisi anggota.

**Architecture:** Tambahkan proyeksi kebutuhan per posisi pada model `TeamNeed`. Halaman rekomendasi memilih posisi aktif dan memakai proyeksi itu untuk filter, skor, alasan, serta halaman detail, sementara repository Supabase tetap menyediakan kandidat unik yang eligible.

**Tech Stack:** Flutter, Dart, flutter_test, Supabase

**Spec:** `docs/superpowers/specs/2026-11-18-member-slot-recommendations-design.md`

## Global Constraints

- Kandidat nyata harus tetap profil mahasiswa terverifikasi dan aktif di `student_directory`.
- Satu kandidat tidak boleh diduplikasi sebagai dua orang.
- Algoritme kompatibilitas skill yang ada tidak diubah.

## Review Focus

- Kebutuhan dua posisi berbeda menghasilkan urutan/skor berbeda.
- Posisi tanpa kandidat relevan menampilkan keadaan kosong yang benar.
- Tim lama tanpa `memberSkills` tetap memakai `skills` sebagai fallback.
- Detail kandidat mempertahankan ID kebutuhan tim agar undangan nyata tetap valid.
- Perubahan tab tidak mereset filter atau menyebabkan overflow pada layar kecil.

---

### Task 1: Project kebutuhan per posisi

**Files:**
- Modify: `lib/models/team_need.dart`
- Test: `test/team_need_test.dart`

**Interfaces:**
- Produces: `TeamNeed forMember(int index)` dengan indeks anggota berbasis satu.

- [ ] Tulis tes gagal yang membuktikan proyeksi Anggota 1 dan Anggota 2 hanya memuat skill masing-masing, mempertahankan identitas kebutuhan, dan fallback untuk data lama.
- [ ] Jalankan tes dan pastikan gagal karena `forMember` belum ada.
- [ ] Implementasikan `TeamNeed forMember(int index)` secara minimal.
- [ ] Jalankan tes model dan pastikan lulus.

### Task 2: UI rekomendasi per posisi

**Files:**
- Modify: `lib/screens/candidate_recommendations_page.dart`
- Test: `test/recommendations_test.dart`

**Interfaces:**
- Consumes: `TeamNeed.forMember(int index)` dari Task 1.

- [ ] Tulis tes widget gagal untuk tab posisi, skor/alasan yang berubah menurut posisi, dan penghapusan ringkasan lintas-posisi.
- [ ] Jalankan tes dan pastikan gagal karena tab belum tersedia.
- [ ] Implementasikan posisi aktif dan gunakan kebutuhan terfokus di filter, sortir, kartu, serta detail kandidat.
- [ ] Jalankan tes rekomendasi dan pastikan lulus.
- [ ] Jalankan analisis statis dan suite terkait.


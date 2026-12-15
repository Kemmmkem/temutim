# Verification Success Hero Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengubah state verifikasi berhasil menjadi success hero TemuTim dengan maskot terpusat, gradasi merah–coral, countdown tiga detik, dan redirect aman ke halaman Masuk.

**Architecture:** Pertahankan proses verifikasi yang sudah ada di `AccountSessionPage`, lalu tambahkan state countdown hanya setelah verifikasi sukses. Tampilan berhasil tetap berada di halaman yang sama dan menggunakan callback kembali ke Masuk yang sudah ada, sehingga tidak membuat rute akun baru atau login otomatis.

**Tech Stack:** Flutter, Dart, widget tests, aset lokal TemuTim.

**Spec:** `docs/superpowers/specs/2026-11-29-verification-success-hero-design.md`

## Global Constraints

- Tidak mengubah form atau perilaku verifikasi sebelum kode dinyatakan benar.
- Countdown dimulai dari 3 detik dan berakhir dengan kembali ke halaman Masuk.
- Tombol manual `Kembali ke Masuk` tetap tersedia.
- Timer wajib dibatalkan ketika widget ditutup atau transisi manual dijalankan.
- Tidak menambah dependency, tidak mengubah `main.dart`, dan tidak mengakses Supabase untuk preview.

## Review Focus

- Widget ditutup ketika countdown aktif: tidak boleh terjadi callback setelah dispose.
- Tombol manual ditekan bersamaan dengan tick terakhir: hanya satu transisi yang boleh diproses.
- Kegagalan verifikasi: countdown dan success hero tidak boleh muncul.
- Text scaling besar: pesan, countdown, dan tombol harus tetap dapat digulir tanpa overflow.
- Android dan web: gradasi dan aset lokal harus dirender tanpa API khusus platform.

---

### Task 1: Countdown dan redirect state berhasil

**Files:**
- Modify: `test/verification_design_test.dart`
- Modify: `lib/screens/account_session.dart`

**Interfaces:**
- Consumes: `EmailCodeService.verify(String code)` dan alur kembali ke Masuk yang sudah dimiliki `AccountSessionPage`.
- Produces: state countdown integer mulai dari `3`, timer satu detik, dan transisi idempotent ke halaman Masuk.

- [ ] **Step 1: Tambahkan tes gagal untuk countdown dan redirect**

Tambahkan widget test yang memasukkan `123456`, menyelesaikan verifikasi, memastikan teks `Kembali ke Masuk dalam 3 detik…`, memajukan waktu tiga detik, lalu memastikan halaman `Masuk ke TemuTim` tampil.

- [ ] **Step 2: Jalankan tes untuk memastikan RED**

Run: `flutter test test/verification_design_test.dart --plain-name "Verifikasi berhasil menghitung mundur lalu kembali ke Masuk"`

Expected: FAIL karena countdown dan redirect otomatis belum tersedia.

- [ ] **Step 3: Implementasikan timer dan transisi idempotent**

Di state `AccountSessionPage`, tambahkan timer periodik satu detik, nilai countdown awal `3`, guard agar callback kembali hanya dipanggil sekali, serta pembatalan timer pada tombol manual dan `dispose()`.

- [ ] **Step 4: Tambahkan tes kondisi balapan tombol manual**

Pastikan menekan `Kembali ke Masuk` sebelum countdown selesai langsung membuka halaman Masuk dan pemajuan waktu berikutnya tidak menghasilkan exception atau transisi kedua.

- [ ] **Step 5: Jalankan seluruh tes verifikasi**

Run: `flutter test test/verification_design_test.dart`

Expected: seluruh tes PASS tanpa warning atau exception.

### Task 2: Success hero dan arah visual TemuTim

**Files:**
- Modify: `test/verification_design_test.dart`
- Modify: `lib/screens/account_session.dart`
- Inspect/reuse: `assets/temutim/`

**Interfaces:**
- Consumes: state verifikasi berhasil dan countdown dari Task 1.
- Produces: success hero terpusat dengan key stabil untuk hero, maskot, pesan, countdown, dan tombol.

- [ ] **Step 1: Tambahkan assertions visual yang gagal**

Saat verifikasi berhasil, pastikan ada key `verification-success-hero`, `verification-success-mascot`, teks `Email berhasil diverifikasi`, countdown mulai dari `3`, dan tombol `Kembali ke Masuk`.

- [ ] **Step 2: Jalankan tes untuk memastikan RED**

Run: `flutter test test/verification_design_test.dart --plain-name "Verifikasi berhasil menampilkan success hero TemuTim"`

Expected: FAIL karena hero dan key visual belum tersedia.

- [ ] **Step 3: Implementasikan success hero**

Gunakan aset maskot lokal paling ekspresif yang sesuai konteks berhasil. Pusatkan dan perbesar maskot; gunakan header gradasi merah tua ke coral, aksen sinar diagonal lembut, indikator centang/perayaan ringan, serta panel putih melengkung yang memuat pesan, countdown abu-abu, dan tombol manual.

- [ ] **Step 4: Verifikasi text scaling dan state gagal**

Tambahkan assertions bahwa hero tetap scrollable pada text scale `1.6`, sedangkan kode salah tidak menampilkan success hero atau countdown.

- [ ] **Step 5: Jalankan regresi akun dan preview**

Run: `flutter test test/verification_design_test.dart test/account_ui_test.dart`

Expected: seluruh tes PASS.

- [ ] **Step 6: Format dan analisis**

Run: `dart format lib/screens/account_session.dart test/verification_design_test.dart lib/verification_preview.dart`

Run: `flutter analyze --no-fatal-infos --no-fatal-warnings`

Expected: tidak ada error analyzer baru.

### Task 3: Pemeriksaan emulator

**Files:**
- Reuse: `lib/verification_preview.dart`

**Interfaces:**
- Consumes: success hero final dari Task 2.
- Produces: bukti pemeriksaan manual pada ukuran emulator pengguna.

- [ ] **Step 1: Jalankan preview di emulator**

Run: `flutter run -d emulator-5554 -t lib/verification_preview.dart`

- [ ] **Step 2: Periksa alur visual dan interaksi**

Masukkan kode `123456`; pastikan maskot berada di tengah, gradasi menyerupai referensi, countdown terbaca tetapi tidak dominan, tombol manual bekerja, dan redirect otomatis kembali ke halaman Masuk setelah tiga detik.


# Arsitektur TemuTim

Dokumen ini menjelaskan struktur source aktual tanpa menambahkan komponen yang belum tersedia.

## Gambaran umum

TemuTim adalah aplikasi Flutter berfokus Android. Entry point berada di `lib/main.dart`. Pada startup, `AccountStartupPage` menginisialisasi Firebase, mencoba memulihkan sesi, lalu mengarahkan pengguna ke onboarding/login atau area pengguna sesuai kondisi akun.

```text
Flutter UI
  ├── admin    ── shell, dashboard, lomba, laporan, kolaborasi, dan profil Admin
  ├── screens  ── alur halaman mahasiswa, dosen, profil, tim, dan invitation
  ├── widgets  ── komponen tampilan yang digunakan kembali
  ├── models   ── struktur data aplikasi
  └── services ── autentikasi, Firestore, Storage, Functions, dan state lokal
                         │
                         └── Firebase dan material backend di backend/
```

## Bagian aplikasi

### `lib/screens`

Berisi halaman aplikasi dan pengaturan navigasi, termasuk startup akun, autentikasi, profil, kebutuhan tim, rekomendasi, invitation, aktivitas, serta area mahasiswa dan dosen. Beberapa halaman merupakan UI atau alur parsial; lihat `FEATURE_STATUS.md` sebelum menganggapnya selesai.

### `lib/admin`

Mode Admin berada di dalam aplikasi yang sama dan memakai satu navbar berisi Dashboard, Laporan, dan Profil. `AccountSession` hanya membuka `AdminShell` setelah email kampus terverifikasi dan custom claim `admin` atau `role=admin` terbaca dari token. Dashboard membuka alur sekunder pengelolaan lomba dan pemantauan kolaborasi.

### `lib/widgets`

Berisi komponen tampilan yang digunakan oleh beberapa layar, misalnya navigasi mahasiswa, komponen invitation dosen, pilihan peran, rentang tanggal, verifikasi, dan preview portofolio.

### `lib/models`

Berisi bentuk data seperti profil mahasiswa, kebutuhan tim, kandidat, kompetisi, invitation, aktivitas, dan membership. Model hanya menggambarkan data; keberadaannya bukan bukti backend atau alur end-to-end telah selesai.

### `lib/services`

Berisi batas akses ke Firebase atau penyimpanan lokal:

- `account_service.dart` untuk Authentication dan akun;
- `profile_repository.dart` untuk profil, Firestore, dan Storage;
- `team_repository.dart` untuk kebutuhan tim;
- repository invitation dan aktivitas untuk alur terkait;
- `competition_repository.dart` untuk transaksi lomba dan audit Admin;
- `admin_collaboration_repository.dart` untuk agregasi baca-saja kebutuhan tim, kegiatan Dosen, roster, anggota, dan undangan;
- `email_code_service.dart` untuk Cloud Functions verifikasi email;
- service preferensi atau preview yang menyimpan state lokal sesuai kebutuhan UI/test.

### `backend`

Berisi Security Rules, indexes, Functions, serta material backend yang dikembangkan per domain. Folder ini belum merupakan bukti bahwa seluruh konfigurasi telah digabung dan dideploy pada environment produksi. Hosting yang ditemukan tetap berstatus rencana/eksperimen.

## Alur data tingkat tinggi

1. Aplikasi memulai Flutter dan menginisialisasi Firebase.
2. Service akun memulihkan atau membuat sesi Authentication.
3. Layar memanggil service/repository sesuai tindakan pengguna.
4. Repository membaca atau menulis Firestore/Storage/Functions jika integrasi tersedia. Perubahan lomba Admin ditulis bersama audit revision dalam satu transaksi.
5. Model memindahkan data dari service ke UI.
6. UI menampilkan hasil, state kosong, atau pesan masalah.

Realtime Database belum memiliki dependency atau pemanggilan yang dapat diverifikasi pada baseline ini. Python juga belum memiliki modul aplikasi dalam repository.

## Penanganan masalah

Source memiliki sejumlah pemetaan masalah akun dan tampilan error pada startup. Namun, kualitas penanganan error setiap fitur harus dinilai melalui test dan penggunaan aktual; dokumen ini tidak mengklaim seluruh kondisi jaringan, izin Firebase, atau data tidak valid sudah tertangani.

## Batas platform

Repository membawa proyek Android karena itulah platform yang tersedia pada source aktual. Dukungan iOS, web, desktop, APK final, signing release, dan deployment Hosting tidak diklaim tersedia.

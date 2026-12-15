# TemuTim

TemuTim adalah aplikasi kolaborasi mahasiswa, dosen, dan pengelola kampus untuk membantu pengguna membuat profil, mencatat kebutuhan kolaborasi, menemukan kandidat, mengelola undangan tim, dan menerbitkan informasi lomba.

Repository dibuat sebelum aplikasi selesai agar perubahan dapat dilacak dengan Git. Keberadaan suatu layar atau class tidak otomatis berarti alurnya telah berfungsi secara penuh.

## Status saat ini

| Area | Status |
|---|---|
| Supabase Auth foundation | Aktif pada alur utama; membutuhkan URL dan publishable key lokal |
| Membuat dan mengedit profil | Selesai |
| Input kebutuhan kolaborasi | Selesai |
| AI/matchmaking | UI saja |
| Alasan rekomendasi | UI saja |
| Mengirim invitation | Sebagian |
| Accept/reject invitation | Sebagian |
| Update status invitation | Sebagian |
| Cari Lagi | Belum tersedia |
| Mode Admin dan dashboard | Selesai secara lokal; menunggu deployment backend |
| Pengelolaan informasi lomba | Selesai secara lokal; menunggu deployment backend |
| Laporan kolaborasi Admin | Selesai secara lokal; menunggu rules gabungan |
| Backend aplikasi Flutter | Supabase Auth, Postgres, Realtime, dan Storage; tidak memakai Firebase SDK |
| Data Firebase jarak jauh | Tetap utuh dan tidak disentuh oleh migrasi lokal |
| APK Android lokal | Debug dan release build tersedia; release masih memakai debug signing |

Penjelasan batas tiap status tersedia di [docs/FEATURE_STATUS.md](docs/FEATURE_STATUS.md).

## Teknologi

- Flutter dan Dart untuk aplikasi Android.
- Android Studio, Android SDK, Gradle, dan Java 17 untuk pengembangan Android.
- Alur utama memakai Supabase Auth, Postgres, Realtime, dan Supabase Storage.
- Aplikasi Flutter tidak lagi memakai Firebase SDK. Artefak backend Firebase lama dipertahankan sebagai arsip; data Firebase jarak jauh tidak disentuh.
- Python disebut untuk kebutuhan tertentu, tetapi belum ada script Python aplikasi yang tersedia di source aktual.

## Struktur repository

```text
android/       proyek Android dan konfigurasi Gradle
assets/        gambar dan font yang digunakan aplikasi
backend/       rules, indexes, Functions, dan artefak backend Firebase
docs/          status fitur, setup, Firebase, arsitektur, dan verifikasi
lib/           source Flutter/Dart
  models/      bentuk data aplikasi
  screens/     halaman dan alur antarmuka
  services/    akses akun, data, storage, dan preferensi
  widgets/     komponen UI yang digunakan ulang
test/          test Flutter/Dart yang tersedia
```

Detailnya tersedia di [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Menjalankan aplikasi

Pastikan Flutter, Android Studio, Android SDK, Java 17, perangkat atau emulator, Docker Desktop, dan Supabase CLI tersedia. Jalankan `supabase start` dari folder proyek terlebih dahulu.

```powershell
flutter doctor
flutter pub get
flutter run --dart-define=SUPABASE_URL=http://10.0.2.2:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_LOCAL_PUBLISHABLE_KEY
```

`10.0.2.2` dipakai oleh Android Emulator untuk mengakses Supabase yang berjalan di Windows. Untuk target Windows/Chrome, gunakan `http://127.0.0.1:54321`. Ambil hanya publishable key dari `supabase status`; jangan gunakan atau masukkan secret/service-role key ke aplikasi.

Konfigurasi Supabase ada di [docs/SUPABASE.md](docs/SUPABASE.md) dan [docs/SETUP.md](docs/SETUP.md). Jangan masukkan service-role key ke aplikasi.

## Pemeriksaan

```powershell
flutter analyze
flutter test
```

Hasil baseline aktual dicatat di [docs/VERIFICATION.md](docs/VERIFICATION.md). Repository ini tidak mengklaim pemeriksaan Flutter lulus ketika toolchain tidak tersedia pada environment verifikasi.

## Build dan deployment

- APK debug dan release lokal berhasil dibuat; lihat `docs/VERIFICATION.md`.
- Konfigurasi signing release belum final.
- Proyek ini tidak menjalankan Firebase Hosting; backend aplikasi Flutter menggunakan Supabase.
- Remote Git belum disetel oleh proses pembuatan repository ini.

Jika nanti sudah memiliki repository remote resmi:

```powershell
$repositoryUrl = Read-Host 'Masukkan URL repository resmi'
git remote add origin $repositoryUrl
git push -u origin main
```

Gunakan hanya URL dan akun yang telah disetujui pemilik proyek.

## Dokumentasi

- [Status fitur](docs/FEATURE_STATUS.md)
- [Cara menjalankan](docs/SETUP.md)
- [Konfigurasi Supabase](docs/SUPABASE.md)
- [Arsitektur](docs/ARCHITECTURE.md)
- [Panduan screenshot](docs/screenshots/README.md)
- [Baseline verifikasi](docs/VERIFICATION.md)

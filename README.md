# TemuTim

Aplikasi Flutter untuk kolaborasi mahasiswa dan dosen. Target yang saat ini dijalankan dan diperiksa adalah Android.

## Menjalankan proyek

Versi pengembangan yang terakhir dipakai: Flutter 3.47.7 stable / Dart 3.13.5. Kebutuhan SDK Dart tercantum di `pubspec.yaml`; dependensi dikunci oleh `pubspec.lock`.

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

Untuk menjalankan Android, siapkan Android SDK, perangkat atau emulator, dan Java yang kompatibel dengan Gradle proyek:

```sh
flutter devices
flutter run
```

## Alur yang tersedia

- Onboarding, pilihan peran, pendaftaran dan masuk melalui Firebase Authentication.
- Profil mahasiswa dan kebutuhan tim pribadi tersimpan di Cloud Firestore.
- Beranda, jelajahi lomba, detail lomba, bentuk tim, dan daftar tim.
- Rekomendasi serta detail kandidat menggunakan data contoh. Skor, portofolio, dan undangan diberi label simulasi. Simulasi undangan tidak mengirim pesan atau menambahkan anggota.

## Pengerjaan melalui Codex Cloud

Hubungkan repository ini ke environment privat, lalu siapkan Flutter dan jalankan pemeriksaan di atas. Tes widget dapat berjalan tanpa login akun Firebase atau deployment backend. Beberapa tes gambar memakai acuan PNG dari pengembangan Windows; perbedaan rasterisasi font di sistem lain perlu ditinjau sebelum memperbarui gambar acuan.

Menjalankan tes di cloud tidak mengubah aplikasi yang sudah terpasang di laptop. Perubahan kode perlu disinkronkan kembali, lalu aplikasi dijalankan ulang untuk diperiksa di emulator Android lokal.

## Firebase dan email

Konfigurasi SDK klien Firebase termasuk dalam proyek untuk menjalankan aplikasi. Izin data tetap ditentukan oleh autentikasi dan security rules. Berkas aturan berada di `backend/profile/` dan `backend/team-needs/`; jangan menerapkan atau melonggarkan aturan sebagai bagian dari setup lingkungan pengembangan.

Backend verifikasi kode email enam digit di `backend/email-verification/` masih belum di-deploy. Build normal memakai alur tautan email yang sudah tersedia. SMTP, billing, deployment, dan pengiriman email nyata memerlukan penyiapan tersendiri; baca README pada folder tersebut.

Jangan masukkan akun layanan, kunci privat, password SMTP, berkas `.env`, atau keystore ke Git. Cadangan lokal, hasil build, cache dan konfigurasi khusus komputer dikecualikan melalui `.gitignore`.

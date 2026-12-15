# Menjalankan TemuTim selama migrasi Supabase

## Yang dibutuhkan

- Flutter SDK dan Android Studio/Android SDK.
- Project Supabase pengembangan kosong.
- URL project dan public publishable key dari Supabase.

## Menjalankan aplikasi

Dari PowerShell pada folder repository:

```powershell
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

Ganti `YOUR_PROJECT` dan `YOUR_PUBLIC_KEY` dengan nilai publik project pengembanganmu. Jangan memakai atau membagikan secret/service-role key. Kalau kedua nilai belum tersedia, aplikasi akan menampilkan panduan konfigurasi dan tidak mencoba memakai Firebase untuk login.

## Status migrasi

Saat ini Supabase Auth menjadi jalur startup dan autentikasi yang sedang dikerjakan. Beberapa layar dan repository data masih memakai Firebase, jadi alur aplikasi belum seluruhnya bisa digunakan hanya dengan konfigurasi Supabase. Ikuti [SUPABASE.md](SUPABASE.md) untuk status setup database. Project Firebase jarak jauh tidak diubah selama pengerjaan.

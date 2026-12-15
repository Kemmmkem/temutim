# Paket Presentasi TemuTim — 18 November 2026

## Berkas utama

- `TemuTim-demo-debug.apk` — APK debug yang sudah memuat konfigurasi Supabase test.
- `temutim-demo-flow.mp4` — video cadangan alur Beranda → Tim Saya → Inbox → Beranda.
- `temutim-configured-23s.png` — bukti aplikasi berhasil terbuka dengan konfigurasi Supabase.

## Urutan demo yang aman

1. Nyalakan emulator dengan **Cold Boot**.
2. Tunggu sekitar 30 detik pada pembukaan pertama; hasil QA menunjukkan cold start sekitar 26 detik.
3. Buka akun Aji dan tunjukkan Beranda.
4. Buka **Tim → Tim saya** untuk menunjukkan tim `ABC` dan status 1/2 anggota.
5. Buka **Undangan** untuk menunjukkan struktur Inbox.
6. Jika layanan live bermasalah, putar `temutim-demo-flow.mp4`.

## Batas bukti saat ini

- Login akun `ajihdyt57@upi.edu`, profil, tim `ABC`, rekomendasi kandidat, dan Inbox berhasil dibuka pada emulator.
- Pengiriman undangan live ke kandidat Fikhry ditolak Supabase dengan kode `P0002`.
- Uji dua akun (kirim → terima → anggota muncul) **belum lulus** dan tidak boleh diklaim selesai saat presentasi.
- APK memakai debug signing dan application ID `com.example.temutim`; gunakan hanya untuk demo internal.

## Checklist sebelum berangkat

- [ ] Pastikan emulator dapat Cold Boot dan internet stabil.
- [ ] Buka aplikasi satu kali minimal 10 menit sebelum presentasi.
- [ ] Pastikan folder ini, source code, dan Android Studio tersedia offline.
- [ ] Uji video cadangan dapat diputar beserta audionya (video ini memang tanpa narasi).
- [ ] Jika ingin mendemokan undangan live, siapkan login akun kandidat aktif dan perbaiki error `P0002` lebih dulu.

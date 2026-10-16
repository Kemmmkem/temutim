# Kode email enam digit TemuTim — belum di-deploy

Kode server dan Android disiapkan untuk ditinjau. Backend belum aktif dan belum mengirim email. Akun Firebase dan alur tautan yang sudah bekerja tetap tersedia pada build normal.

## Kebutuhan pengaktifan

- Cloud Functions harus diaktifkan pada proyek `temutim-5b2f5`. Deployment membutuhkan paket Blaze dan billing. Tidak ada upgrade atau billing yang dilakukan oleh agen.
- Buat database Firestore terpisah bernama `temutim-otp` pada region yang sesuai. Terapkan `firestore.otp.rules` dan `firestore.otp.indexes.json` hanya pada database ini; jangan menimpa aturan database aplikasi. Seluruh akses SDK klien ditolak, dan server mengakses lewat identitas Admin SDK. Pastikan kebijakan TTL pada `emailCodes.deleteAfter` aktif sebelum peluncuran: tantangan dijadwalkan dihapus setelah2jam, penghitung harian setelah akhir hari berikutnya. Penghapusan TTL tidak langsung; masa berlaku kode5menit selalu diperiksa server terlepas dari waktu penghapusan.
- Sediakan SMTP yang dapat mengirim ke alamat `@upi.edu`. Pengguna belum punya penyedia. Pilihan penyedia, domain pengirim, batas penggunaan, dan biaya harus diputuskan sebelum deployment.
- Simpan konfigurasi SMTP lewat Secret Manager bernama `TEMUTIM_SMTP`, berbentuk JSON dengan kunci `host`, `port` (465 atau587), `user`, `pass`, `from`. Jangan masukkan password SMTP ke kode, aplikasi Android, atau percakapan.
- Simpan minimal32byte acak dalam base64 sebagai secret `TEMUTIM_OTP_SECRET`. Jangan memakai kata sandi Firebase pengguna sebagai secret OTP.
- Login/deployment CLI memerlukan akses pemilik proyek; proses login/izin belum dilakukan.

## Perilaku dan pengujian

Target email diambil dari pengguna Firebase yang terautentikasi. Input klien tidak dapat mengubah penerima atau UID. Kode acak6digit dibuat server, disimpan sebagai HMAC, dan berlaku5menit. Action code Firebase disimpan terenkripsi AES-GCM; saat OTP cocok, server memakai action code asli Firebase untuk memverifikasi alamat yang tepat. Hak dosen tidak ditambahkan.

Maksimal5percobaan untuk setiap kode, kirim ulang setelah60detik,5pengiriman peralamat perjam, dan100pengiriman perproyek perhari. Pembatasan ini mengurangi penyalahgunaan; maxInstances dan kuota email tidak menjamin batas tagihan cloud. Aktifkan pemantauan biaya serta proteksi tambahan sesuai lingkungan produksi sebelum peluncuran publik.

Jalankan `npm test` pada `functions/` untuk pengujian lokal. Pengujian menggunakan penyimpanan dan pengiriman pengganti; tidak membuktikan pengiriman email cloud. Setelah konfigurasi dan persetujuan deployment terpenuhi, deploy fungsi dan aturan database khusus, lalu uji akun milik pengguna. Build Android dengan `--dart-define=TEMUTIM_EMAIL_CODE=true` hanya setelah fungsi dan SMTP siap. Tidak ada kode verifikasi tetap atau bypass pada aplikasi.

Referensi: [Cloud Functions](https://firebase.google.com/docs/functions/get-started), [Secrets](https://firebase.google.com/docs/functions/config-env), [Email action links](https://firebase.google.com/docs/auth/admin/email-action-links).

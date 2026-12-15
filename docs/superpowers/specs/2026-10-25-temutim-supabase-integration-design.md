# Rancangan: Integrasi Flutter TemuTim penuh ke Supabase

Tanggal: 2026-10-25

## Tujuan

Aplikasi Flutter TemuTim menggunakan Supabase untuk autentikasi, data realtime, dan file. Firebase tidak lagi menjadi backend aplikasi. Pengembangan dan penerapan migrasi dilakukan terhadap Supabase lokal yang sudah berjalan di komputer pengguna.

## Kondisi sekarang

- Supabase CLI lokal aktif; migrasi `auth_roles`, `student_data`, dan `private_storage` sudah diterapkan.
- Skema lokal mencakup role pengguna, profil/kesiapan/direktori mahasiswa, kebutuhan tim, dan bucket privat.
- Flutter sudah memiliki bootstrap/config Supabase serta beberapa implementasi Supabase untuk akun, profil, tim, direktori, dan portfolio.
- Dua belas berkas Dart masih bergantung pada Firebase Auth, Firestore, atau Storage. Fitur terkait kompetisi, aktivitas dosen, pendaftaran/enrollment, undangan, metrik admin, dan beberapa jalur profil/akun belum sepenuhnya pindah.
- Folder kerja memiliki banyak perubahan lokal yang belum disimpan. Semua perubahan itu harus dipertahankan.

## Pendekatan yang dipilih

1. **Uji alur Supabase yang sudah tersedia saja.** Paling cepat, tetapi fitur yang belum dipindahkan tetap menggunakan Firebase. Tidak sesuai tujuan pengguna untuk meninggalkan Firebase sepenuhnya.
2. **Migrasi penuh ke Supabase.** Ganti seluruh pemanggilan Firebase pada Flutter, lengkapi skema dan kebijakan RLS, lalu arahkan aplikasi ke Supabase lokal. Dipilih karena pengguna sebelumnya meminta perpindahan penuh.

## Cakupan

- Autentikasi: pendaftaran, masuk/keluar, pemulihan akun, pemulihan sesi, verifikasi email, dan pemetaan peran.
- Data dan realtime: profil/kesiapan mahasiswa, tim dan keanggotaan, kompetisi, aktivitas dosen/enrollment, undangan, direktori/rekomendasi, serta data yang diperlukan dashboard admin.
- File privat: portofolio, sertifikat, dan gambar/poster yang saat ini menggunakan Firebase Storage; aturan storage harus membatasi akses berdasarkan pemilik/peran.
- Skema SQL dan RLS untuk fitur yang belum tercakup; indeks, constraint, dan relasi mengikuti model Flutter yang ada.
- Bootstrap Flutter menggunakan `SUPABASE_URL` dan publishable key melalui konfigurasi saat menjalankan aplikasi; tidak menaruh key rahasia/service-role di source, argumen permanen, log, atau Git.
- Untuk Android Emulator, URL lokal memakai alamat host emulator yang sesuai; untuk Windows, gunakan loopback lokal. Tidak menautkan atau men-deploy ke proyek hosted.
- Setelah seluruh referensi Firebase dihapus dari kode aktif, rapikan dependensi/plugin Firebase yang tidak lagi dipakai.

## Bukan cakupan

- Menghapus akun atau data dari Firebase hosted, menautkan proyek hosted, mengunggah migrasi, atau melakukan deploy.
- Memindahkan data dummy Firebase; pengguna telah memilih reset seluruh data dummy.
- Menerbitkan aplikasi atau menaruh service-role key di klien.

## Keamanan dan data

- RLS wajib menjadi batas keamanan utama untuk tabel yang diakses klien.
- Mahasiswa tidak dapat menetapkan peran admin sendiri; penetapan admin tidak boleh dilakukan dari pendaftaran publik.
- File privat tetap privat dan aksesnya harus diverifikasi server-side melalui kebijakan storage.
- Supabase lokal saat ini kosong selain skema; perubahan database dilakukan melalui file migrasi yang dapat ditinjau.

## Urutan implementasi

1. Petakan setiap dependensi Firebase ke kontrak Supabase yang sesuai, tanpa mengubah layar yang tidak terkait.
2. Lengkapi migrasi skema/RLS untuk kompetisi, aktivitas/enrollment, undangan, dan data admin yang dibutuhkan.
3. Ganti repository/service Flutter agar membaca dan menulis melalui Supabase; pertahankan perilaku UI dan error state yang ada.
4. Pastikan realtime memakai stream Supabase untuk data yang memang harus diperbarui langsung.
5. Hapus pemakaian dan dependensi Firebase setelah semua jalur aktif berpindah.
6. Jalankan aplikasi terhadap Supabase lokal dan verifikasi alur yang tercakup. Tidak ada operasi hosted/deploy.

## Keputusan yang perlu disetujui

Setujui rancangan migrasi penuh ini. Secara terpisah, izinkan penambahan dan pelaksanaan tes otomatis serta analisis Flutter selama verifikasi; langkah tersebut membantu memastikan penggantian backend tidak merusak alur yang ada.

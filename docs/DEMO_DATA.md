# Data simulasi video demo TemuTim

Target: proyek aktif `cbuhcfezsheyixdlzffn`, bukan proyek baru. Paket ini menambah data dengan label `[DEMO]` dan batch unik, tanpa mengganti data atau hak akses akun asli. Akun mahasiswa/dosen demo dibuat melalui Supabase Auth Admin API, bukan INSERT langsung ke tabel Auth. Tidak ada email undangan/konfirmasi dikirim oleh proses provisioning.

## Isi batch

| Data | Jumlah tambahan |
|---|---:|
| Akun mahasiswa/profil lengkap | 20 |
| Akun dosen/profil dosen | 3 |
| Ketersediaan aktif / tidak aktif | 16 / 4 |
| Lomba lintas tanggal/status/kategori | 15 |
| Kegiatan dosen, tersebar pada 6 bulan pencatatan | 12 |
| Kebutuhan tim mahasiswa | 6 |
| Undangan dosen / undangan tim | 36 / 18 |
| Status undangan diterima / menunggu / ditolak | 18 / 18 / 18 |
| Anggota kegiatan dosen / anggota tambahan tim | 12 / 6 |

Riwayat waktu sepenuhnya simulasi, bukan bukti penggunaan selama enam bulan. Seluruh grafik admin bercampur dengan data asli proyek: angka di tabel adalah TAMBAHAN, bukan total dashboard yang dijanjikan. Beberapa grafik personal dosen hanya terisi bila masuk sebagai dosen demo pemilik kegiatan. Akun asli tidak otomatis menjadi pemilik data ini. Mahasiswa demo dapat melihat profil sendiri, lomba contoh, kebutuhan/undangan sesuai akun, dan kandidat.

Tidak menambahkan komponen grafik baru. Database mewajibkan profil tersimpan berisi skill/minat; batch ini tidak memalsukan profil tidak lengkap untuk membuat grafik kelengkapan berbeda. Tidak membuat sertifikat, file portofolio palsu, atau mengubah RLS.

## Menyiapkan dan menjalankan

Jalankan dari root repository menggunakan Node.js yang telah tersedia:

```powershell
node --test tool/demo_seed.test.mjs
.\tool\demo_seed.ps1 plan
.\tool\demo_seed.ps1 provision
```

`plan` hanya membuat rencana lokal. `provision` meminta key administratif proyek dan password akun demo melalui input tersembunyi. Ambil key melalui pengaturan API proyek menggunakan akun pengelola; jangan kirim key/password ke percakapan, screenshot, Git, atau argumen perintah. Key hanya berada pada environment proses selama script berjalan dan dibersihkan setelahnya. Jangan mengubah URL target ke proyek lain tanpa peninjauan.

Provisioning membuat 23 akun Auth baru dengan email khusus batch di domain kampus yang diterima aplikasi, nama `[DEMO]`, dan metadata `simulated`. Alamat adalah identitas sintetis; jangan memakai fasilitas kirim ulang verifikasi atau reset password ke alamat tersebut. Password demo dipilih sendiri dan tidak ditulis ke file. Gunakan `work/temutim-demo/accounts.md` untuk daftar login; kata sandi semua akun adalah yang dimasukkan saat provisioning.

Setelah provisioning selesai, buka Supabase SQL Editor pada proyek ini. Salin isi **work/temutim-demo/seed.sql**, lalu jalankan. SQL memakai transaksi: jika skema tidak sesuai atau ada constraint gagal, seluruh perubahan data publik dibatalkan. SQL tidak menonaktifkan constraint/RLS. Akun Auth yang sudah dibuat tetap ada apabila seed publik gagal; simpan manifest dan laporkan error SQL, jangan menjalankan batch baru untuk menutupinya.

Seed menandai dosen demo di `app_user_roles`, menambahkan profil serta data relasional. Referensi creator/editor lomba memakai salah satu admin proyek yang sudah ada; akun/role admin itu tidak diubah. Jangan menjalankan seed dua kali: guard menghentikan penimpaan batch yang sudah ada. Jika provisioning terputus, jalankan `provision` lagi menggunakan manifest yang sama; UID yang sudah tersimpan dilewati tanpa perubahan password/akun.

## Cek setelah pemasangan

1. Pastikan SQL commit berhasil; kueri penutup menampilkan 20 profil dan 12 kegiatan batch.
2. Masuk sebagai admin asli dan buka kategori Mahasiswa, Dosen, Kolaborasi, dan Lomba pada Laporan kampus. Muat ulang data bila diperlukan.
3. Pada Lomba, bandingkan 30 hari dan 90 hari. Tambahan batch masing-masing 6 dan 9 lomba; angka akhir juga mencakup data asli.
4. Buka Profil Admin → Unduh laporan Excel. Ekspor memakai semua waktu, sehingga cocokkan dengan laporan Semua waktu.
5. Masuk memakai akun mahasiswa demo pertama untuk kebutuhan tim dan Inbox; masuk memakai dosen demo pertama untuk 4 kegiatan miliknya. Untuk demo respons gunakan undangan yang masih pending.
6. Sebutkan pada video bahwa grafik diisi data simulasi. Angka tidak boleh dilaporkan sebagai capaian organisasi aktual.

## Penghapusan setelah demo

Simpan `manifest.json` dan `cleanup.sql` batch. `cleanup.sql` hanya menghapus data publik milik batch, menghentikan proses bila ditemukan pengguna asli yang bergabung/berinteraksi pada data tersebut. Tinjau dan jalankan hanya setelah demo selesai serta data simulasi memang akan dihapus. Tidak ada penghapusan otomatis saat membuat data.

Akun Auth dan profil dosen demo tetap disimpan oleh cleanup publik untuk menghindari penghapusan identitas tanpa pemeriksaan. Bila akun tidak diperlukan lagi, pengelola dapat meninjau email/marker batch di Authentication dan menghapus hanya akun yang sesuai melalui proses terpisah. Jangan memakai pencarian nama saja untuk menghapus akun.

## Status penyiapan

### Tambahan akun admin demo khusus

```powershell
.\tool\demo_seed.ps1 admin
```

Perintah ini membuat SATU akun baru: `<batch>.admin@upi.edu`, memverifikasi marker akun lewat API administratif, lalu menetapkan serta membaca ulang role `admin` pada `app_user_roles`. Akun admin asli tidak diubah. Masukkan key administratif dan password admin demo melalui prompt tersembunyi. Jika ingin password sama dengan mahasiswa/dosen demo, masukkan kembali password yang sama; script tidak mengetahuinya.

Tidak perlu menempel SQL tambahan atau menjalankan ulang seed. Email admin disimpan di `work/temutim-demo/admin-account.md`; password tidak disimpan. Ini akun dengan hak ADMIN PENUH pada proyek aktif (dapat mengelola lomba dan membaca laporan), bukan mode read-only atau sandbox. Bagikan kredensial hanya kepada penguji yang dipercaya. Percobaan ulang tidak mereset password dan tidak mengambil alih akun dengan email yang sudah ada. Jika pembuatan akun tidak pasti, script berhenti dan meminta pemeriksaan Authentication.

Script ditulis berdasarkan migrasi dan parser aplikasi lokal. Tes generator offline tidak menggantikan verifikasi skema live atau keberhasilan pemasangan. Sampai provisioning dan seed.sql dijalankan dengan akses pengelola, data di server belum berubah.

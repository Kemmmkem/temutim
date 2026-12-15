# Dashboard Pemangku Kepentingan dan Laporan TemuTim

## Maksud
Dashboard kampus memberi stakeholder ringkasan yang bisa ditindaklanjuti tentang mahasiswa, dosen, kebutuhan kolaborasi, dan kalender lomba. Laporan menyediakan rincian terpisah per ranah agar analisis tidak dipadatkan ke dashboard.

## Tujuan
- Gabungkan ringkasan mahasiswa, dosen, kolaborasi, dan lomba dalam satu Dashboard.
- Tampilkan distribusi minat/skill mahasiswa, jumlah dosen dan aktivitas dosen, kebutuhan posisi, serta jadwal event lomba.
- Pisahkan Laporan menjadi Mahasiswa, Dosen, Kolaborasi, dan Lomba dengan filter yang relevan.
- Gunakan grafik berlabel dan angka; kosong atau data belum tersedia harus jelas.
- Lindungi profil pribadi: Dashboard mengambil agregat aman melalui RPC admin.

## Batas Data
- Profil dosen saat ini hanya mencatat identitas; belum ada taksonomi keahlian dosen. Laporan Dosen hanya melaporkan jumlah dosen, jenis/jumlah aktivitas dosen, dan partisipasi aktivitas yang tercatat. Jangan menyebut jenis aktivitas sebagai keahlian pribadi.
- Belum ada tabel pendaftaran hasil lomba atau tim mahasiswa yang terbentuk. Jangan menyimpulkan peserta lomba, prestasi, atau jumlah tim terbentuk. Gunakan posisi kolaborasi yang terisi dan mahasiswa terlibat pada kegiatan dosen sebagai metrik yang benar-benar tercatat.
- Tanggal mulai lomba (`event_start`) opsional. Grafik musim lomba hanya menghitung data dengan tanggal mulai yang tercatat dan menjelaskan cakupannya.
- Perbandingan kebutuhan skill dengan kesiapan mahasiswa adalah indikator arah, bukan rasio pemenuhan posisi: satu mahasiswa bisa mencantumkan beberapa skill dan kebutuhan tim belum menentukan skill-per-posisi.

## Pendekatan yang Dipilih
1. Satu Dashboard lintas ranah dan selector jenis laporan di tab Laporan. Ini mempertahankan navigasi Admin yang ada, sambil memisahkan detail laporan. Menambah halaman/tab top-level akan mengubah navigasi global dan memakan ruang layar.
2. Reuse metrik agregat dan chart native Flutter. Perluas RPC agregat admin untuk jumlah dosen, aktivitas dosen, skill mahasiswa siap, dan permintaan skill; jangan baca baris profil mentah dari klien.
3. Hitung musim lomba dari `event_start` historis, bukan waktu record dibuat atau tenggat pendaftaran.

## Rancangan Layar
- Dashboard: KPI mahasiswa, dosen, lomba aktif, dan iklan kebutuhan tim; grafik jadwal mulai lomba 12 bulan; peta kebutuhan skill tim vs mahasiswa siap; tindak lanjut dan aksi cepat.
- Laporan Mahasiswa: jumlah dan kelengkapan profil, program studi, skill, minat, kesiapan aktivitas.
- Laporan Dosen: jumlah dosen, jumlah dan jenis kegiatan, mahasiswa yang tercatat di kegiatan dosen; tanpa klaim kepakaran.
- Laporan Kolaborasi: iklan kebutuhan tim, kegiatan dosen, posisi kegiatan dosen yang diminta/terisi/terbuka, undangan, dan indikator kebutuhan skill vs kesiapan.
- Laporan Lomba: status dan kategori menurut periode input laporan, plus distribusi jadwal event berdasarkan `event_start`.

## Keputusan Implementasi
- Pertahankan Flutter Material, token warna Admin, chart yang sudah ada, dan tanpa dependency baru.
- RPC baru tetap memverifikasi akun admin dan mengembalikan agregat saja.
- Periode laporan kompetisi memfilter daftar lomba; snapshot mahasiswa/dosen tetap kondisi terkini dan diberi label terpisah.
- Data belum tersedia ditampilkan sebagai belum tercatat, tidak diganti dengan angka nol yang menyesatkan.

## Persetujuan
Pengguna meminta revisi sesuai catatan dosen dan menyetujui penerapan pada 2026-11-09.

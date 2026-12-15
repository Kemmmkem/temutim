# Rancangan Dashboard Operasional Admin TemuTim

## Tujuan

Beranda admin harus memberi gambaran kondisi TemuTim dalam beberapa detik dan membantu admin menentukan tindakan berikutnya. Dashboard tidak boleh sekadar mengulang halaman laporan atau menampilkan kartu kosong.

## Informasi utama

1. **Ringkasan kampus**: jumlah mahasiswa, dosen, lomba aktif, dan kebutuhan tim terbuka.
2. **Perlu perhatian**: lomba dengan tenggat maksimal tujuh hari, data publikasi bermasalah, dan undangan yang masih tertunda bila datanya tersedia.
3. **Kondisi kolaborasi**: posisi yang masih kosong dan jumlah mahasiswa yang siap bergabung.
4. **Skill paling dibutuhkan**: maksimal tiga skill dengan kebutuhan tertinggi, dibandingkan dengan jumlah mahasiswa yang siap.
5. **Tindak lanjut prioritas**: maksimal tiga item yang dapat langsung dibuka oleh admin.

## Tata letak

- Bagian atas tetap memakai kartu warm gradient TemuTim untuk ringkasan kampus.
- Setelah ringkasan, tampilkan kartu **Perlu perhatian** yang ringkas dan berorientasi tindakan.
- Berikutnya tampilkan ringkasan kolaborasi dan maksimal tiga skill penting.
- Aksi cepat ditempatkan setelah insight, bukan mendominasi bagian atas.
- Grafik atau bagian yang tidak memiliki data disembunyikan dan diganti dengan satu empty state yang relevan bila diperlukan.
- Seluruh konten tetap berada dalam satu halaman yang dapat digulir, tanpa menambah tab navigasi.

## Perilaku data

- Semua angka berasal dari `AdminDashboardMetrics` dan data lomba yang sudah tersedia; tidak menggunakan data contoh.
- Nilai yang belum tersedia ditampilkan sebagai status belum tersedia, bukan angka nol yang menyesatkan.
- Item prioritas diurutkan berdasarkan urgensi: kesalahan publikasi, tenggat terdekat, lalu undangan tertunda.
- Kartu tetap aman pada lebar layar kecil dan text scale yang lebih besar.

## Pendekatan yang dipertimbangkan

- **Operasional** — dipilih karena paling membantu admin mengambil tindakan harian.
- **Laporan kampus** — tidak dipilih karena grafik mendalam sudah lebih tepat di halaman Laporan.
- **Gabungan penuh** — tidak dipilih karena membuat Beranda terlalu panjang dan mengulang halaman lain.

## Batasan

- Tidak mengubah skema Supabase atau menambahkan metrik yang belum tersedia.
- Tidak merombak halaman Laporan, Kelola, atau Profil.
- Tidak menampilkan grafik kosong dan tidak membuat klaim insight tanpa data.

## Kriteria selesai

- Informasi penting dapat dipahami dari bagian awal layar.
- Admin dapat mengenali masalah dan membuka tindakan terkait.
- Tidak ada kartu statistik atau grafik kosong yang menghabiskan ruang.
- Tampilan konsisten dengan design system warm burgundy–crimson–coral TemuTim.
- Widget test mencakup kondisi data tersedia, data kosong, dan data sebagian tersedia.

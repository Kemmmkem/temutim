# Rencana Implementasi Dashboard Stakeholder TemuTim

## Cakupan
1. Tambah field metrik agregat dosen, jenis aktivitas, keterlibatan mahasiswa, skill kesiapan, dan permintaan skill; pertahankan kompatibilitas parser bila agregat baru belum dipasang.
2. Tambahkan migrasi Supabase RPC admin yang aman, trigger penyegaran untuk perubahan profil/peran dosen, serta agregat kebutuhan skill.
3. Tambahkan grafik kolom 12 bulan berdasarkan `event_start` dan grafik banding kebutuhan skill dengan kesiapan mahasiswa.
4. Ubah Dashboard menjadi ringkasan gabungan stakeholder dan tindak lanjut.
5. Pecah Laporan dengan pemilih ranah Mahasiswa, Dosen, Kolaborasi, Lomba. Pertahankan periode khusus lomba dan label snapshot realtime.
6. Jalankan formatter dan analyzer yang relevan. Tidak menjalankan test suite sesuai instruksi sesi.

## Batasan
- Jangan menyentuh data sumber atau melakukan deploy migrasi.
- Jangan menyatakan jumlah tim terbentuk, jumlah peserta lomba, atau kepakaran dosen sebab data tersebut belum ada.
- Repo utama memiliki banyak perubahan lokal dan file baru yang tidak terkait. Jangan men-stash, menghapus, me-reset, atau meng-commit perubahan tersebut.

## File Utama
- `lib/models/admin_dashboard_metrics.dart`
- `lib/services/supabase_admin_dashboard_metrics_repository.dart`
- `lib/admin/admin_charts.dart`
- `lib/admin/admin_dashboard_page.dart`
- `lib/admin/admin_report_page.dart`
- `supabase/migrations/202611090001_admin_stakeholder_reports.sql`

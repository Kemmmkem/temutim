# Admin User Composition Chart Design

## Intent

Ringkasan kampus harus memperlihatkan perbandingan jumlah mahasiswa dan dosen secara visual, tanpa mencampurkan metrik yang bukan kategori pengguna.

## Design

- Ganti KPI Mahasiswa dan Dosen dengan satu donut chart `Komposisi pengguna`.
- Bagian tengah menampilkan total pengguna.
- Legenda menampilkan jumlah mahasiswa dan dosen.
- Mahasiswa memakai crimson; dosen memakai warm amber.
- KPI Lomba aktif dan Kebutuhan tim tetap berupa dua kartu sejajar di bawah chart.
- Jika salah satu jumlah belum tersedia, jangan membuat proporsi; tampilkan status data belum tersedia.
- Jika keduanya nol, tampilkan cincin netral dan total nol.

## Approach

Gunakan `CustomPainter` Flutter tanpa dependency baru. Painter menerima jumlah mahasiswa dan dosen, menggambar track serta dua arc proporsional, dan dibungkus Semantics untuk aksesibilitas.


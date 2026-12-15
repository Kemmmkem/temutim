# Authenticated Role Header Design

## Intent

Menyatukan header seluruh destination utama setelah pengguna masuk ke TemuTim. Header harus berada pada posisi vertikal dan horizontal yang sama seperti Dashboard Admin, menampilkan identitas TemuTim serta badge role yang sesuai dengan akun aktif.

## Scope

- Mahasiswa: Beranda, Lomba, Tim, Profil.
- Dosen: Beranda, Undangan, Profil.
- Admin: Dashboard, Laporan, Profil.

Halaman detail, form, edit profil, pengaturan, recovery, dialog, serta flow yang membutuhkan tombol kembali tidak termasuk scope.

## Shared layout

- Dibungkus oleh `SafeArea` milik screen/shell yang sudah ada.
- Padding halaman utama: horizontal 20 px dan top 32 px.
- Brand header:
  - logo link TemuTim 24 × 24 px, ditint merah TemuTim;
  - jarak logo ke teks 8 px;
  - teks `TemuTim` 18 px, hitam, weight variable 750;
  - badge role di kanan: `Mahasiswa`, `Dosen`, atau `Admin`;
  - badge 11 px weight 600, teks merah pada background pink, padding horizontal 10 dan vertikal 6, radius 12.
- Jarak brand header ke konten utama berikutnya: 22 px.
- Header tidak ikut scroll secara terpisah dari page content; ia menjadi bagian paling atas dari scroll utama masing-masing destination.

## Component

Tambahkan `AuthenticatedBrandHeader` pada shared widget layer dengan parameter role enum/string yang terbatas pada mahasiswa, dosen, dan admin. Komponen tidak menerima padding eksternal internal selain ukuran elemen; setiap main destination memakai shared page inset yang sama agar posisinya identik.

## Page behavior

- Judul page tetap mengikuti konteks masing-masing.
- Dashboard Admin mempertahankan judul di hero merah.
- Laporan/Profile/Admin dan destination mahasiswa/dosen mempertahankan judul atau hero masing-masing setelah jarak 22 px.
- Header lama yang menduplikasi logo/TemuTim/badge dihapus dari main destination agar tidak muncul dua kali.
- Business logic, navigation state, bottom navigation, repository, dan content layout selain inset atas tidak berubah.

## Responsive and accessibility

- Badge role tetap berada di kanan menggunakan `Spacer`.
- Teks TemuTim tidak boleh terpotong pada lebar minimum 320 px.
- Logo bersifat dekoratif dan dikeluarkan dari semantics; badge role tetap terbaca.
- Text scaling tidak boleh menyebabkan overflow pada header.

## Approach

1. Menyalin header ke setiap screen: ditolak karena posisi dan style mudah kembali berbeda.
2. Shared `AuthenticatedBrandHeader` dan shared main-page inset: dipilih karena satu perubahan menjaga semua role tetap konsisten.

## Verification

- Widget test komponen untuk ketiga role.
- Representative tests untuk satu destination utama setiap role yang memeriksa posisi top-left header sama.
- Existing navigation and screen tests tetap lulus.
- `flutter analyze` tidak menambah issue.

## Acceptance criteria

- Semua destination utama dalam scope menampilkan logo merah, teks TemuTim, dan badge role yang benar.
- Semua header memiliki ukuran, warna, dan posisi yang sama.
- Tidak ada header role pada halaman detail/form yang dikecualikan.
- Tidak ada perubahan business logic atau navigasi.

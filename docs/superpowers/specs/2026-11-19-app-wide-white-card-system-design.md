# TemuTim App-wide White Card System

## Intent

Menyatukan tampilan seluruh card konten putih di aplikasi TemuTim agar mengikuti referensi card Ringkasan Kampus: permukaan putih, outline merah muda tipis, sudut membulat, dan shadow lembut. Sistem berlaku untuk area mahasiswa, dosen, dan admin tanpa menghilangkan identitas gradient hangat TemuTim pada hero atau card yang memang bersifat menonjol.

## Goals

- Semua card konten putih memakai satu sumber style yang konsisten.
- Outline dan shadow terlihat halus, tidak membuat layar terasa penuh kotak.
- Radius tetap proporsional pada card utama dan card kecil/nested.
- Interaksi, data, layout, dan navigasi yang sudah ada tidak berubah.
- Style baru mudah dipakai pada halaman berikutnya tanpa menyalin `BoxDecoration`.

## Non-goals

- Tidak mengubah hero/card gradient, card status berwarna, poster, atau media.
- Tidak memberi shadow card pada input, search field, dropdown, chip, dialog, bottom navigation, app bar, maupun background halaman.
- Tidak merancang ulang isi, hierarchy, copy, atau alur setiap halaman.
- Tidak memaksakan satu radius untuk semua ukuran komponen.

## Visual specification

### Shared tokens

- Surface: `Colors.white`.
- Outline: pink-merah sangat lembut, berdasarkan referensi `Color(0xFFF1D9DF)`.
- Shadow: burgundy dengan opacity sekitar 8–10%, blur lembut, dan offset vertikal kecil.
- Standard radius: 18 px.
- Compact/nested radius: 14 px.
- Large/feature radius: 20–24 px bila ukuran dan hierarchy card memang membutuhkan.

Nilai ini menjadi token terpusat di design system, bukan raw value yang disalin ke setiap screen.

### Component behavior

- Card biasa memakai style standard.
- Card kecil di dalam card lain memakai compact style agar hierarchy tetap terbaca.
- Card interaktif mempertahankan `Material`/`InkWell`, clipping, ripple, semantics, dan hit target yang sudah ada.
- Card yang memiliki border semantik khusus (error, selected, pending) mempertahankan warna semantiknya; hanya surface, radius, dan shadow dasar yang diselaraskan bila aman.
- Shadow tidak boleh terpotong oleh parent clip dan tidak boleh mengubah ukuran layout.

## Scope and exclusions

Migrasi mencakup card konten putih pada seluruh aplikasi mahasiswa, dosen, dan admin, termasuk card ringkasan, rekomendasi, profil, informasi, list item, statistik, laporan, kebutuhan tim, undangan, dan empty-state yang secara visual berfungsi sebagai card.

Elemen berikut dikecualikan:

- input/form control dan container dekoratif yang menjadi bagian field;
- dialog, sheet, tooltip, toast, dan overlay;
- app bar, bottom navigation, page background, dan structural surface;
- poster, image frame, avatar, icon tile, chip, badge, dan tombol;
- hero/card gradient atau card berwarna yang membawa hierarchy/semantic state;
- skeleton/loading placeholder yang memiliki aturan visual tersendiri.

## Implementation approach

### Considered approaches

1. **Global `CardTheme` saja.** Cepat, tetapi tidak mencakup banyak card TemuTim yang dibuat dengan `Container`, `Material`, atau `DecoratedBox`.
2. **Shared tokens/helper plus systematic migration.** Dipilih. Tambahkan API style card pada `temutim_design_system.dart`, hubungkan `CardTheme`, lalu migrasikan card putih aktual secara terkontrol.
3. **Mechanical replacement seluruh white `Container`.** Ditolak karena akan ikut mengubah field, navigation, dialog, media frame, dan structural surface.

### Selected structure

- Tambahkan token warna, radius, shadow, dan helper `BoxDecoration`/`ShapeBorder` yang dapat dipakai oleh `Container` maupun `Material`.
- Selaraskan `ThemeData.cardTheme` untuk widget `Card` yang tidak memiliki override khusus.
- Migrasikan file per area: shared/auth/onboarding, mahasiswa, dosen, lalu admin.
- Hapus hanya duplikasi style yang benar-benar sudah digantikan helper; jangan menyentuh layout atau business logic.

## Verification

- Tambahkan unit/widget tests untuk token dan representative cards pada setiap area pengguna.
- Jalankan formatter, targeted widget tests, kemudian `flutter analyze`.
- Audit source memastikan card putih yang termasuk scope menggunakan shared style atau punya pengecualian yang jelas.
- Visual QA minimum pada ukuran mobile utama untuk memastikan shadow tidak terpotong, teks tidak overflow, dan nested card tetap memiliki hierarchy.

## Risks and controls

- **Scope luas:** perubahan dilakukan per kelompok screen dan diverifikasi bertahap.
- **Nested cards terlalu berat:** compact variant memakai shadow lebih ringan dan radius lebih kecil.
- **Regression interaksi:** struktur `Material`/`InkWell` tidak diganti hanya demi styling.
- **Kontras outline lemah:** warna outline mengikuti referensi, sementara teks dan state tetap memakai token semantik lama.
- **Hot reload behavior:** perubahan source normal tetap hot-reloadable; perubahan theme/root widget tertentu mungkin membutuhkan hot restart, tetapi tidak memerlukan rebuild dependency.

## Acceptance criteria

- Card konten putih di seluruh aplikasi terlihat satu keluarga dengan card Ringkasan Kampus.
- Semua card yang masuk scope memiliki background putih, outline lembut, radius konsisten, dan shadow lembut.
- Elemen yang dikecualikan tidak ikut berubah.
- Tidak ada perubahan pada data, navigasi, action, atau business logic.
- Tests terkait lulus dan analyzer tidak menambah error/warning baru.

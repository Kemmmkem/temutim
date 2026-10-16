# Perluasan skill dan perbaikan izin kebutuhan tim — 16 Oktober 2026

Pengguna meminta pilihan skill lebih dari tiga, dan melaporkan akses Firebase masih ditolak meski sudah menekan Publish.

Penyebab akses terkonfirmasi dari kode aturan aktif yang dikirim pengguna: hanya ada izin dokumen profil `/users/{uid}`. Tidak ada aturan untuk subkoleksi `/users/{uid}/teamNeeds/{competitionId}`. Konfigurasi Android dan Flutter sama-sama memakai proyek **temutim-5b2f5**, paket **com.example.temutim**.

## Pilihan skill

Katalog berisi 26 skill lintas bidang, berlaku pada ketiga lomba contoh. Tiga skill awal tetap muncul lebih dulu sebagai saran, dengan dua pilihan awal seperti sebelumnya. Pilihan baru meliputi desain UI/UX, analisis data, visualisasi data, statistika, pengembangan mobile, frontend/backend, penulisan, metodologi penelitian, manajemen proyek, keuangan, pemasaran, editing video, dan lainnya.

Pengguna bisa memilih 1–10 skill unik, mencari nama skill, mengosongkan pencarian, dan melihat jumlah pilihan. Filter hanya mengubah chip yang ditampilkan; pilihan yang tersembunyi tetap tersimpan. Isian dan pilihan tetap ada ketika permintaan simpan gagal. Data kebutuhan tim lama yang berisi 3 skill atau kurang tetap valid. Jumlah anggota dan pilihan peran tidak berubah.

## Memperbarui aturan Firebase

`firestore.rules` adalah berkas **lengkap**, mencakup aturan profil yang dikirim pengguna, izin kebutuhan tim pribadi, dan katalog 26 skill terbaru. Isi profil tidak diubah. Berkas juga tersedia di proyek Flutter: `backend/team-needs/firestore.rules`.

1. Buka proyek **temutim-5b2f5**, **Firestore Database → Rules**.
2. Pilih seluruh kode editor aturan, lalu ganti dengan seluruh isi `firestore.rules` ini. Jangan memakai berkas lama di `backend/profile/` karena berkas itu hanya mengatur profil.
3. Tekan **Publish**, lalu pada aplikasi tekan **Muat ulang kebutuhan** atau buka ulang Bentuk tim.
4. Isi nama dan skill, kemudian **Simpan kebutuhan**. Pesan berhasil menunggu konfirmasi Firebase.

Aturan membatasi baca/tulis ke pemilik akun dengan email UPI terverifikasi. Pengguna lain tidak mendapat akses. Penyimpanan memakai transaksi dan revisi pada satu dokumen per pemilik/lomba. Tidak ada publikasi tim ke mahasiswa lain, anggota tambahan otomatis, undangan, atau pendaftaran lomba.

## Pemeriksaan

- Regresi awal gagal karena 5 skill lintas bidang pada Business ditolak oleh model lama; sesudah perubahan diterima dan tetap utuh saat diserialisasi.
- **86 tes Flutter lolos**, analyzer tidak menemukan masalah.
- **33 pemeriksaan aturan tim + 38 regresi aturan profil** lolos di emulator Firestore lokal terisolasi demo-temutim-profile-review, port8799.
- Peninjauan kode independen tidak menemukan penghalang: katalog aplikasi dan aturan sama persis, pilihan pencarian terjaga, default tetap 2 skill, batas 1–10 konsisten, data lama kompatibel, dan aturan profil tidak berubah.
- SHA256 berkas aturan: `194C26C7C5E9D356671B00A708C208272B4FC478BB1E1CBED7C233AAA112342E`.

Hasil pemasangan dan uji Android langsung ditambahkan setelah selesai. Aturan cloud tidak dipublikasikan oleh agen; pengguna diminta memublikasikan berkas terbaru. Tidak ada kebutuhan tim percobaan yang dikirim ke akun asli.


Pemasangan Android: APK debug berhasil dibangun dalam 71.4 detik dan dipasang tanpa menghapus data akun. Uji emulator langsung lolos untuk pencarian data, tampilan Analisis data/Visualisasi data, pemilihan Analisis data, serta pengosongan pencarian yang mempertahankan pilihan3/10. Screenshot native-expanded-skills.png diperiksa. Tidak menekan Simpan atau menulis data percobaan ke cloud. Emulator Firestore lokal dihentikan setelah tes.

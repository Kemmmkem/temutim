# Undangan Tim Nyata — Desain

## Intent

Mengganti alur undangan anggota tim mahasiswa yang saat ini hanya berupa simulasi lokal menjadi alur nyata berbasis Supabase. Undangan yang dikirim Aji harus muncul pada Inbox akun Fikhry, dapat diterima atau ditolak oleh Fikhry, dan penerimaan harus benar-benar menambahkan Fikhry sebagai anggota tim Aji.

## Goals

- Pengelola kebutuhan tim dapat mengundang mahasiswa hasil rekomendasi.
- Undangan tersimpan di Supabase dan terlihat pada tab **Masuk** milik penerima.
- Pengirim dapat melihat status undangan pada tab **Terkirim**.
- Penerima dapat memilih **Terima** atau **Tolak**.
- Penerimaan undangan menambahkan penerima ke anggota tim secara atomik.
- Tim tidak dapat menerima anggota melebihi `additional_members`.
- Undangan ganda, undangan kepada diri sendiri, dan manipulasi identitas ditolak oleh database.
- Halaman **Tim saya** menampilkan anggota yang benar-benar telah menerima undangan.

## Non-goals

- Percakapan/chat di dalam undangan.
- Pembatalan anggota atau keluar dari tim.
- Mengundang akun yang belum memiliki profil mahasiswa.
- Push notification sistem operasi; Inbox di dalam aplikasi menjadi sumber utama MVP.
- Mengubah alur undangan dosen yang sudah memakai `faculty_invitations`.

## Constraints

- Supabase tetap menjadi sumber data utama untuk akun mahasiswa, kebutuhan tim, undangan, dan keanggotaan.
- Email kampus harus terverifikasi dan peran akun harus `student`.
- NIM, email, sertifikat, dan metadata portofolio tidak boleh disalin ke tabel undangan.
- Operasi sensitif dilakukan melalui fungsi `security definer`, bukan update langsung dari Flutter.
- UI tetap mengikuti design system TemuTim dan struktur tab Inbox yang sudah ada.
- Data simulasi lama boleh dipertahankan hanya untuk widget preview/test, tetapi aplikasi yang masuk dengan akun nyata harus memakai data Supabase.

## Approaches

### Dipilih: undangan dan keanggotaan nyata

Tambah tabel undangan dan anggota, RPC untuk mengirim serta memutuskan undangan, dan repository Flutter yang membaca data sesuai akun. Pendekatan ini sedikit lebih besar, tetapi menghasilkan alur MVP yang benar-benar selesai.

### Ditolak: Inbox nyata tanpa keanggotaan

Lebih cepat, tetapi tombol Terima tidak menghasilkan anggota tim. Alur ini menyesatkan pengguna dan tidak cukup untuk MVP.

### Ditolak: memperluas simulasi lokal

Tidak dapat menghubungkan dua akun/perangkat dan hilang saat sesi aplikasi berakhir.

## Data Model

### `team_invitations`

- `id uuid` primary key.
- `team_need_id uuid` mengacu ke `team_needs.id`.
- `sender_user_id uuid` dan `recipient_user_id uuid` mengacu ke akun.
- Snapshot aman untuk Inbox: nama pengirim, nama penerima, nama tim, kompetisi, peran/skill yang dicari.
- `status`: `pending`, `accepted`, atau `rejected`.
- `created_at`, `updated_at`, dan `decided_at`.
- Unique `(team_need_id, recipient_user_id)` agar kandidat yang sama tidak mendapat undangan ganda.

### `team_members`

- `team_need_id uuid` mengacu ke `team_needs.id`.
- `user_id uuid` mengacu ke akun penerima.
- Snapshot aman nama dan program studi untuk tampilan tim.
- `invitation_id uuid` mengacu ke undangan yang diterima.
- `joined_at`.
- Primary key `(team_need_id, user_id)`.

Pemilik kebutuhan tim tetap dianggap anggota pertama secara implisit. `team_members` menyimpan anggota tambahan yang telah menerima undangan.

## Server Operations

### Mengirim undangan

`send_team_invitation(p_competition_id, p_recipient_user_id)`:

1. Memastikan pengirim adalah mahasiswa UPI terverifikasi.
2. Mengambil `team_needs` milik pengirim untuk kompetisi tersebut.
3. Menolak undangan kepada diri sendiri, akun nonmahasiswa, profil yang tidak tersedia, anggota yang sudah bergabung, tim penuh, atau undangan duplikat.
4. Menyimpan snapshot aman dan status `pending`.

### Memutuskan undangan

`decide_team_invitation(p_invitation_id, p_decision)`:

1. Hanya penerima undangan yang dapat memutuskan.
2. Hanya undangan `pending` yang dapat berubah.
3. Untuk `accepted`, fungsi mengunci kebutuhan tim dan undangan terkait, mengecek kapasitas kembali, memasukkan `team_members`, lalu mengubah status undangan dalam satu transaksi.
4. Untuk `rejected`, fungsi hanya mengubah status dan waktu keputusan.

## Access Control

- Pengirim dan penerima dapat membaca undangan yang melibatkan dirinya.
- Pemilik tim dan anggota terkait dapat membaca daftar anggota aman.
- Insert/update/delete langsung pada undangan dan anggota ditolak; perubahan hanya lewat RPC.
- Realtime diaktifkan untuk `team_invitations` dan `team_members` agar Inbox dan Tim Saya dapat diperbarui tanpa restart.

## Flutter Flow

1. `CandidateDetailPage` memanggil store nyata ketika pengguna menekan konfirmasi undangan.
2. `InvitationsPage` menggunakan stream undangan masuk/terkirim berdasarkan UID akun aktif.
3. Kartu undangan menampilkan pengirim, tim, kompetisi, skill/peran yang dibutuhkan, status, dan tombol keputusan.
4. Setelah Terima, Inbox memperbarui status dan `MyTeamsPage` memuat anggota nyata.
5. Kesalahan skema, koneksi, tim penuh, dan undangan duplikat ditampilkan dengan pesan spesifik serta tombol coba lagi jika relevan.

## Success Criteria

- Aji mengundang Fikhry dan undangan muncul pada Inbox akun Fikhry setelah login/refresh atau lewat realtime.
- Fikhry menekan Terima dan muncul sebagai anggota tim Aji.
- Aji melihat status `Diterima` pada tab Terkirim.
- Menekan Terima dua kali tidak menggandakan anggota.
- Kandidat tidak dapat menerima undangan untuk tim yang sudah penuh.
- Akun lain tidak dapat membaca atau mengubah undangan tersebut.


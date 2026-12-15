# Konfigurasi Firebase

Dokumen ini mencatat integrasi Firebase yang dapat dilihat pada source TemuTim saat repository dibuat. Status di sini tidak berarti seluruh alur aplikasi sudah selesai.

## Integrasi yang dapat diverifikasi

| Layanan | Bukti di repository | Catatan |
|---|---|---|
| Firebase Authentication | Dependency `firebase_auth` dan `FirebaseAuth` pada service akun | Dipakai oleh alur login dan sesi pengguna. |
| Cloud Firestore | Dependency `cloud_firestore`, repository data, rules, dan indexes | Dipakai oleh profil, kebutuhan tim, direktori, aktivitas, dan sebagian invitation. |
| Firebase Storage | Dependency `firebase_storage`, profile repository, dan portfolio reader | Dipakai untuk berkas profil atau portofolio. |
| Cloud Functions | Dependency `cloud_functions` dan fungsi verifikasi email di `backend/email-verification/functions` | Dipakai oleh dukungan kode verifikasi email. |
| Realtime Database | Tidak ada dependency `firebase_database` atau pemanggilan `FirebaseDatabase` dalam source saat ini | Termasuk stack yang dikonfirmasi untuk proyek, tetapi penggunaan aktualnya belum dapat diverifikasi dari repository ini. |
| Firebase Hosting | Terdapat artefak konfigurasi/eksperimen pada backend verifikasi email | Status resmi proyek masih **direncanakan**; belum dinyatakan sebagai deployment aktif. |

## Konfigurasi aplikasi

Aplikasi memanggil `Firebase.initializeApp` melalui `lib/screens/account_startup.dart` dengan opsi dari `lib/firebase_options.dart`. Proyek Android juga memakai `android/app/google-services.json`.

Kedua file tersebut adalah konfigurasi klien, bukan kredensial administrator. Konfigurasi klien tetap harus digunakan hanya untuk Firebase project yang telah diizinkan oleh tim dan harus dilindungi oleh Authentication, Firebase Security Rules, serta pembatasan API yang sesuai.

Jika repository dipakai dengan Firebase project lain:

1. buat atau pilih Firebase project yang memang boleh digunakan;
2. daftarkan aplikasi Android dengan application ID yang sesuai;
3. perbarui konfigurasi FlutterFire dan `google-services.json` menggunakan akses resmi tim;
4. aktifkan layanan yang benar-benar diperlukan;
5. tinjau rules dan indexes sebelum deployment; dan
6. uji dengan akun serta data nonproduksi terlebih dahulu.

Jangan mengarang atau menyalin konfigurasi dari project Firebase yang tidak dikuasai tim.

## Backend dan aturan keamanan

Material backend tersimpan di `backend/`:

- `backend/profile/` — rules Firestore dan Storage untuk profil;
- `backend/team-needs/` — rules kebutuhan kolaborasi;
- `backend/faculty-invitations/` — rules dan indexes invitation;
- `backend/lecturer-*` — rules untuk kebutuhan, aktivitas, jadwal, dan registrasi dosen;
- `backend/email-verification/` — Functions, rules OTP, indexes, serta artefak Hosting yang belum dinyatakan aktif.
- `backend/admin-mode/` — schema/rules/indexes lomba, audit log immutable, scheduled lifecycle Functions, emulator rules test, dan provisioning custom claim Admin.

## Schema Admin

`competitions/{competitionId}` menyimpan schema version, judul, penyelenggara, kategori, tingkat, deskripsi, URL resmi, poster opsional, tenggat, tanggal kegiatan opsional, jadwal publikasi, status, target audiens, UID pembuat/editor, server timestamps, waktu terbit, dan revision. Status yang diterima adalah `draft`, `scheduled`, `published`, `ended`, dan `archived`.

`adminAuditLogs/{competitionId}_{revision}` menyimpan pelaku, objek, tindakan, revision, dan server timestamp. Klien wajib menulis perubahan lomba dan audit pasangannya dalam transaksi yang sama. Audit tidak dapat diperbarui atau dihapus.

Admin membaca kebutuhan kolaborasi yang sudah ada dari `users/*/teamNeeds`, `lecturerAccounts/*/activities` beserta `roster` dan `members`, serta `lecturerInvitations`. Akses ini bersifat baca-saja.

Hak Admin berasal dari Firebase Authentication custom claim yang dipasang server. Contoh provisioning ada di `backend/admin-mode/scripts/set-admin-claim.mjs`; script menggunakan Application Default Credentials dan tidak menyimpan private key.

Beberapa rules berada pada paket terpisah karena dikembangkan per alur. Jangan melakukan deployment massal tanpa meninjau cara penggabungan rules dan target database yang digunakan. Konfigurasi yang tersimpan bukan bukti bahwa rules tersebut sudah aktif di environment produksi.

Rules pada `backend/admin-mode/firestore.rules` sengaja dapat diuji secara terisolasi. Sebelum deployment, gabungkan blok Admin dengan rules Student, Dosen, tim, profil, dan invitation yang aktif. Men-deploy file terisolasi secara langsung akan menolak path aplikasi lain.

## Data yang tidak boleh masuk Git

Jangan commit:

- service account JSON;
- Firebase Admin SDK credential;
- private key atau signing key;
- file `.env` yang berisi rahasia;
- token CI/CD;
- password atau API secret backend; dan
- backup data pengguna.

`.gitignore` repository telah mencakup pola umum untuk file tersebut. Tetap periksa `git status` dan diff sebelum setiap commit.

## Firebase Hosting

Folder Hosting yang ditemukan diperlakukan sebagai artefak pengembangan untuk alur verifikasi email. Repository ini tidak mengklaim Hosting sudah dipublikasikan, memiliki domain aktif, atau siap digunakan sebagai deployment final. Deployment baru boleh dicatat sebagai selesai setelah environment tujuan, hasil deploy, URL resmi, dan pengujiannya telah diverifikasi.

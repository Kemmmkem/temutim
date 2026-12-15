# Status Fitur TemuTim

Dokumen ini adalah sumber status resmi repository pada saat baseline dibuat. Status berasal dari konfirmasi kondisi proyek, bukan kesimpulan berdasarkan nama file, jumlah test, atau keberadaan sebuah layar.

## Arti status

- **Selesai** — alur utama fitur telah dikonfirmasi selesai pada kondisi proyek saat ini.
- **Sebagian** — sebagian alur atau integrasi tersedia, tetapi belum lengkap secara end-to-end.
- **UI saja** — tampilan atau prototipe tersedia, tetapi logika utama belum dikonfirmasi berfungsi.
- **Belum tersedia** — fitur belum dibuat pada baseline ini.
- **Direncanakan** — masuk rencana pengembangan, tetapi belum dinyatakan selesai atau aktif.

## Selesai

| Fitur | Batas status |
|---|---|
| Login dan authentication | Alur autentikasi utama telah dikonfirmasi selesai. |
| Membuat profil | Pengguna dapat mengisi profil sesuai alur yang telah dikonfirmasi. |
| Mengedit profil | Perubahan profil telah dikonfirmasi tersedia. |
| Input kebutuhan kolaborasi | Form dan penyimpanan kebutuhan kolaborasi telah dikonfirmasi selesai. |
| Mode Admin lokal | Login berbasis custom claim, shell tiga menu, dashboard, pengelolaan lomba, laporan, pemantauan kolaborasi, dan profil telah diimplementasikan. Aktivasi produksi menunggu rules gabungan dan provisioning akun. |
| Informasi lomba untuk Mahasiswa | Lomba berstatus `published` dibaca dari koleksi yang sama; draft, ditarik, berakhir, dan arsip tidak ditampilkan. |

Status “selesai” tidak berarti aplikasi sudah memiliki APK final, deployment produksi, atau seluruh test selalu lulus pada setiap lingkungan.

## Sebagian

| Fitur | Batas status |
|---|---|
| Mengirim invitation | Sebagian alur tersedia; belum dianggap lengkap untuk seluruh kondisi pengguna. |
| Accept/reject invitation | Sebagian respons tersedia; konsistensi end-to-end belum dikonfirmasi penuh. |
| Update status invitation | Sebagian pembaruan tersedia; sinkronisasi seluruh alur belum dikonfirmasi penuh. |

## UI saja

| Fitur | Batas status |
|---|---|
| AI/matchmaking | Layar rekomendasi tidak membuktikan adanya algoritma AI atau matchmaking aktif. |
| Alasan rekomendasi | Teks atau tampilan alasan belum membuktikan alasan dihasilkan oleh sistem rekomendasi aktual. |

## Belum tersedia

| Fitur | Status |
|---|---|
| Cari Lagi | Belum tersedia. |
| APK produksi bertanda tangan resmi | Build release lokal tersedia, tetapi masih memakai debug signing dan belum layak didistribusikan sebagai rilis produksi. |

## Direncanakan

| Fitur | Status |
|---|---|
| Firebase Hosting | Direncanakan; keberadaan konfigurasi atau artefak eksperimen tidak dianggap sebagai deployment aktif. |

## Checklist QA dan pekerjaan tersisa — 18 November 2026

Legenda: `[x]` terverifikasi pada QA ini, `[~]` tersedia tetapi belum lulus verifikasi end-to-end, `[ ]` belum selesai atau belum dapat diverifikasi.

### P0 — wajib sebelum MVP dinyatakan berjalan

- [ ] **Undangan mahasiswa tersimpan di Supabase.** Runtime live 18 November berhasil membuka rekomendasi kandidat, tetapi pengiriman ke Fikhry ditolak RPC dengan kode `P0002`; tab Terkirim tetap kosong. Backend mensyaratkan profil pengirim dan kandidat aktif, sehingga data live kandidat/pengirim masih perlu diperbaiki dan diuji ulang.
- [x] **Integrasi Flutter undangan → Inbox → terima/tolak terverifikasi secara otomatis.** Store produksi diteruskan dari area mahasiswa ke Beranda, Lomba, Inbox, dan Tim Saya; rangkaian regression terfokus lulus. Verifikasi dua akun live tetap dicatat terpisah di bawah.
- [~] **Penerimaan undangan tampil sebagai anggota nyata di Tim Saya.** `my_teams_page.dart` sekarang membaca undangan diterima dan `team_members` melalui `TeamInvitationStore`; regression test untuk tim milik sendiri dan tim yang diikuti lulus. Perilaku terhadap schema live belum diuji dengan dua akun nyata.
- [ ] **Uji dua akun nyata:** akun A mengirim, akun B menerima/menolak, status sinkron pada kedua akun, dan anggota terlihat setelah aplikasi dibuka ulang.
- [~] **Tes database undangan.** pgTAP 17 assertion tersedia di `supabase/tests/database/team_invitations_test.sql`, mencakup RLS, self-invite, duplikasi, kapasitas, keputusan, dan membership atomik. Belum dieksekusi karena Supabase CLI/`npx` tidak tersedia pada environment QA ini.
- [x] **Hilangkan sumber data contoh dari jalur pengguna terautentikasi** untuk Inbox, status undangan, kandidat, jumlah slot, anggota, dan Tim Saya. Preview tetap tersedia hanya saat mode/store preview dipakai eksplisit.
- [x] **Autentikasi, pendaftaran, dan verifikasi email terverifikasi secara otomatis.** Kontrak metadata `verification_proof`, pendaftaran mahasiswa/dosen, kirim ulang konfirmasi, pemisahan peran, dan alur verifikasi lulus pada full suite. Uji layanan live tetap termasuk pemeriksaan Supabase test di bawah.
- [~] **Seluruh P0 harus diuji ulang pada build yang memakai konfigurasi Supabase test**, bukan hanya widget preview. Build terkonfigurasi berhasil dipasang dan login akun Aji terbuka, tetapi alur invitation live belum lulus.

### P1 — stabilitas dan konsistensi produk

- [x] **Bersihkan static analysis.** `flutter analyze` proyek penuh menghasilkan `No issues found` setelah kompatibilitas metrik schema-v1, deprecation warna, async mounted guard, import, dan dead code dibersihkan.
- [x] **Pulihkan test suite.** Full suite final lulus 266 dari 266 tes tanpa mode pembaruan golden.
- [x] **Perbarui golden setelah inspeksi UI aktual.** Loader font test kini memuat Manrope dan Inter agar snapshot tidak merender judul sebagai balok; snapshot yang berubah diperbarui lalu seluruh suite dijalankan ulang tanpa `--update-goldens`.
- [x] **Verifikasi responsivitas dan aksesibilitas otomatis.** Skenario layar 320×568, text scale 1,8, keyboard, detail lomba, form kebutuhan dosen, jadwal, editor peran, rekomendasi, onboarding, dan tim lulus. Pemeriksaan visual manual pada perangkat fisik tetap disarankan sebelum rilis.
- [ ] **Verifikasi alur rekomendasi/matchmaking dengan data nyata.** Saat ini status resminya tetap UI saja.
- [ ] **Verifikasi Admin, publikasi lomba, poster, laporan, dosen, portofolio, dan recovery** terhadap project Supabase test yang sama.
- [x] **Perbarui dokumentasi status berdasarkan QA otomatis terbaru.** Status yang memerlukan runtime/database live tetap tidak dinaikkan sebelum buktinya tersedia.

### P2 — kesiapan distribusi

- [x] **APK debug dapat dibangun.** `flutter build apk --debug` berhasil dan menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`.
- [x] **Smoke launch Android untuk build tanpa konfigurasi live.** Setelah cold boot AVD, APK terbaru berhasil dipasang, proses `com.example.temutim` hidup, `MainActivity` aktif, fallback konfigurasi tampil benar, dan tombol `Coba lagi` tidak lagi menghasilkan unhandled exception. Alur akun/live tetap memerlukan dart-define Supabase test.
- [ ] **Build release stabil pada environment pengembang.** Percobaan QA gagal karena Gradle daemon dihentikan saat JVM GC thrashing dengan batas heap 512 MB.
- [ ] **Signing release resmi.** Build release masih dikonfigurasi memakai debug signing.
- [ ] **Application ID resmi.** Nilai masih `com.example.temutim`.
- [ ] **Perbaiki peringatan kompatibilitas build**, termasuk plugin `pdfx` yang masih menerapkan Kotlin Gradle Plugin lama.
- [ ] **Audit keamanan dan RLS live**, termasuk isolasi sender/recipient, self-invite, duplikasi, kapasitas tim, dan perubahan status ilegal.
- [ ] **Rapikan working tree dan pisahkan perubahan terkait** sebelum membuat rilis atau pull request; repository saat QA memiliki banyak file modified dan untracked.

### Bukti QA 17 November 2026

| Pemeriksaan | Hasil |
|---|---|
| `flutter pub get` | Lulus; 24 package memiliki versi lebih baru yang tidak kompatibel dengan constraint saat ini. |
| `flutter analyze` | Lulus; `No issues found`. |
| `flutter test --reporter compact` | Lulus; 266 dari 266 tes setelah perbaikan retry runtime. Log final tersimpan di `build/qa-full-test-runtime-fix.log`. |
| Regression undangan + Tim Saya + mode preview + metrik Admin | Lulus; 24 dari 24 tes. |
| `flutter build apk --debug` | Lulus setelah seluruh perubahan dan QA; menghasilkan `build/app/outputs/flutter-apk/app-debug.apk`. |
| `flutter build apk --release` | Gagal; Gradle daemon berhenti karena JVM garbage collector thrashing. |
| ADB launch | Lulus untuk fallback tanpa konfigurasi live; APK terpasang, proses hidup, `MainActivity` fokus, tampilan tervalidasi melalui screenshot, dan tidak ada `FATAL EXCEPTION`/`E/flutter` setelah retry. |
| Tes SQL lokal Supabase | pgTAP khusus invitation tersedia (17 assertion), tetapi belum dijalankan karena Supabase CLI/`npx` tidak tersedia. |
| APK terkonfigurasi Supabase test | Lulus build, install, dan launch; Supabase terinisialisasi. Cold start emulator sekitar 26 detik. |
| Login/profile/tim live | Akun `ajihdyt57@upi.edu` terbuka; profil Aji dan tim `ABC` (1/2 anggota) tampil. |
| Invitation live | Gagal pada RPC `send_team_invitation` dengan kode `P0002`; Inbox/Terkirim tetap kosong, sehingga uji dua akun belum dapat dilanjutkan. |

## Aturan pembaruan status

Ubah status hanya setelah implementasi dan integrasi terkait diperiksa. Sertakan bukti berupa hasil test, perilaku pada perangkat/emulator, atau deployment yang dapat diverifikasi. Jangan menaikkan status hanya karena file, mock data, atau halaman baru telah ditambahkan.

# Baseline Verifikasi Repository

**Tanggal:** 21 Oktober 2026

**Lingkungan:** Windows, PowerShell, branch `main`

**Git:** `2.53.0.windows.1`

Laporan ini mencatat pemeriksaan yang benar-benar dijalankan saat repository pertama kali dibuat. `Tidak dijalankan` tidak berarti gagal pada source; label tersebut berarti tool yang diperlukan tidak tersedia pada environment verifikasi ini.

## Ringkasan

| Pemeriksaan | Hasil | Keterangan |
|---|---|---|
| Struktur source terkurasi | Lulus | File inti Flutter, Android, aset, backend, dan test tersedia. |
| File sementara/sensitif terlacak | Lulus | Tidak ditemukan build, cache, log, dump, `node_modules`, preview test, atau konfigurasi mesin lokal dalam `git ls-files`. |
| Pola kredensial administratif | Lulus | Tidak ditemukan private key, service account, client email administratif, atau Firebase Admin SDK credential. |
| Status fitur di dokumentasi | Lulus | Label selesai, sebagian, UI saja, belum tersedia, dan direncanakan sesuai baseline yang dikonfirmasi. |
| Remote Git | Lulus | Tidak ada remote rekaan; `git remote -v` kosong. |
| `flutter pub get` | Tidak dijalankan | Perintah `flutter` tidak tersedia pada `PATH` environment ini. |
| `flutter analyze` | Tidak dijalankan | Perintah `flutter` tidak tersedia pada `PATH` environment ini. |
| `flutter test` | Tidak dijalankan | Perintah `flutter` tidak tersedia pada `PATH` environment ini. |
| Build APK final | Tidak dijalankan | APK final berada di luar baseline repository ini. |
| Firebase Hosting deploy | Tidak dijalankan | Hosting masih berstatus direncanakan. |

## Pemeriksaan Git dan keamanan

Pemeriksaan berikut dijalankan dari root repository:

```powershell
git status --short
git ls-files
git remote -v
rg -n --hidden 'private_key|client_email|firebase-adminsdk|service[_-]?account' .
```

Hasilnya:

- worktree bersih sebelum laporan ini dibuat;
- tidak ada file terlarang yang terlacak;
- tidak ada pola kredensial administratif yang terdeteksi; dan
- tidak ada remote yang dikonfigurasi.

Konfigurasi klien `lib/firebase_options.dart` dan `android/app/google-services.json` tetap disertakan karena aplikasi aktual menggunakannya. Keduanya bukan pengganti Firebase Security Rules dan tidak boleh diberi hak administratif.

## Verifikasi Flutter yang masih diperlukan

Jalankan kembali pada komputer yang memiliki Flutter sesuai `pubspec.yaml`:

```powershell
flutter --version
dart --version
flutter doctor
flutter pub get
flutter analyze
flutter test
```

Perbarui dokumen ini dengan output aktual. Jangan mengubah status menjadi `Lulus` hanya berdasarkan log lama dari folder sumber atau keberhasilan di komputer lain.

## Batas klaim

Repository lokal dan dokumentasinya telah dibuat serta diperiksa. Laporan ini tidak menyatakan aplikasi telah lulus analisis Flutter, seluruh test telah lulus, APK final telah dibuat, atau Firebase Hosting telah dideploy.

## Verifikasi mode Admin — 22 Oktober 2026

- `flutter analyze --no-pub`: lulus, tanpa issue.
- Regression test non-golden: 198 test lulus. Golden suite penuh tidak dijadikan syarat lulus karena file baseline PNG pada `test/previews/` tidak tersedia di checkout ini.
- Test khusus role, lifecycle lomba, agregasi laporan, agregasi kolaborasi, shell Admin, satu navbar, dan layout 360×740, 390×844, serta 430×932: 18 test lulus dan termasuk dalam regression run.
- Test integrasi Student membuktikan lomba published muncul dari stream yang sama dan hilang setelah unpublish.
- Firestore Emulator rules: 6 test lulus, mencakup penolakan write pengguna biasa, transaksi Admin dan audit, visibilitas lomba published, penyembunyian draft, validasi field/timestamp, serta monitoring kolaborasi baca-saja.
- APK debug berhasil dibuat di `build/app/outputs/flutter-apk/app-debug.apk`.
- APK release berhasil dibuat di `build/app/outputs/flutter-apk/app-release.apk`.
- Build release masih memakai debug signing sesuai `android/app/build.gradle.kts`; artefak tersebut belum merupakan paket distribusi produksi.
- Smoke test fisik/emulator tidak dijalankan dari sesi ini.
- Firebase production tidak dideploy karena project ID tujuan dan otorisasi deployment belum dikonfirmasi.

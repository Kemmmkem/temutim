# Konfirmasi email TemuTim lintas perangkat

## Tujuan
Membuat link verifikasi signup selalu berakhir di halaman TemuTim yang dapat dibuka dari perangkat mana pun, termasuk browser komputer tanpa aplikasi terpasang. Signup dan kirim ulang harus memakai callback yang sama; pemulihan kata sandi tetap memakai callback aplikasi yang sudah ada.

## Batasan
- Tidak memakai domain berbayar.
- Tidak memasukkan secret/service-role key ke aplikasi atau fungsi.
- Halaman callback hanya menampilkan instruksi setelah Supabase mengarahkan pengguna kembali.
- Redirect produksi harus diizinkan di konfigurasi URL Supabase Auth.

## Pendekatan dipilih
Gunakan Supabase Edge Function publik sebagai halaman konfirmasi HTTPS. Ini menghindari localhost dan tidak perlu hosting/domain lain. Alternatifnya adalah membeli domain dan memakai hosting statis, atau memakai deep link aplikasi saja; keduanya tidak dipilih karena pengguna ingin link tetap berfungsi di browser tanpa aplikasi.

## Implementasi
Arahkan signup dan resend ke `/functions/v1/email-verified`; kirim `emailRedirectTo` juga pada pemanggilan resend. Tambahkan callback ke redirect allowlist. Fungsi merender halaman ringan tanpa key rahasia atau dependensi eksternal.

## Yang masih perlu dilakukan
Deploy fungsi ke proyek Supabase dan tambahkan URL fungsi ke Authentication → URL Configuration → Redirect URLs. Email template harus tetap menggunakan `{{ .ConfirmationURL }}` agar Supabase memverifikasi token sebelum redirect.
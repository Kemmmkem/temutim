# Rencana implementasi: callback verifikasi email

1. Arahkan signup dan resend ke satu callback HTTPS Supabase; jangan ubah callback pemulihan kata sandi.
2. Tambahkan Edge Function publik yang menampilkan halaman selesai verifikasi untuk browser tanpa aplikasi.
3. Tambahkan callback ke allowlist lokal Supabase dan matikan pemeriksaan JWT hanya untuk halaman publik tersebut.
4. Deploy fungsi, atur URL Redirect di dashboard, lalu uji signup dan resend dari browser/perangkat berbeda.

Catatan: jangan menjalankan atau menambah test otomatis kecuali diminta; lakukan pemeriksaan statis/diff saja.
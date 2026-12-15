# Verification Success Hero Design

## Intent

Membuat state verifikasi email berhasil terasa sebagai momen pencapaian yang jelas, konsisten dengan identitas visual TemuTim, lalu mengarahkan pengguna kembali ke halaman Masuk untuk memasukkan email dan kata sandi.

## Goals

- Menjadikan maskot sebagai fokus utama dan berada di tengah layar.
- Menggunakan gradasi merah tua ke coral dengan aksen sinar diagonal seperti referensi visual pengguna.
- Menampilkan pesan keberhasilan yang ringkas dan mudah dipahami.
- Menampilkan countdown kecil berwarna abu-abu selama tiga detik.
- Setelah countdown selesai, kembali ke halaman Masuk.
- Menyediakan tombol manual untuk kembali tanpa menunggu.
- Mencegah navigasi ganda dan membatalkan timer ketika widget ditutup.

## Non-goals

- Tidak mengubah tampilan form verifikasi sebelum kode dinyatakan benar.
- Tidak mengubah proses pengiriman atau validasi kode.
- Tidak melakukan login otomatis setelah verifikasi.
- Tidak mengubah `main.dart`, Supabase, atau alur akun lain.

## Selected approach

Success hero penuh dipilih dibanding perbaikan ringan. State berhasil akan memiliki header gradasi merah tua–coral, maskot ekspresif yang diperbesar dan dipusatkan, indikator centang/perayaan ringan, serta panel putih melengkung berisi pesan sukses, countdown, dan tombol kembali ke Masuk.

Pendekatan ini dipilih karena memberi hierarki visual yang lebih kuat dan paling dekat dengan referensi kedua, dengan tetap menggunakan komponen dan aset lokal agar ringan di Android dan web.

## Interaction

1. Kode enam digit berhasil diverifikasi.
2. UI berpindah ke success hero.
3. Countdown tampil sebagai `Kembali ke Masuk dalam 3 detik…`, lalu 2 dan 1.
4. Ketika countdown selesai, halaman mengeksekusi alur kembali ke Masuk yang sudah dimiliki `AccountSessionPage`.
5. Tombol `Kembali ke Masuk` dapat digunakan kapan saja tanpa menunggu.
6. Hanya transisi pertama yang diproses; timer dibatalkan saat tombol ditekan atau widget ditutup.

## Visual direction

- Merah tua dominan di bagian atas dan bertransisi ke coral hangat di bagian bawah.
- Aksen sinar diagonal dibuat lembut agar tidak mengganggu teks.
- Maskot berada di tengah dan menjadi elemen terbesar pada hero.
- Centang dan aksen perayaan mendukung konteks berhasil tanpa memenuhi layar.
- Panel konten putih menggunakan lengkungan atas yang halus.
- Countdown memakai ukuran kecil dan warna abu-abu sekunder.

## Verification

- Widget test memastikan state berhasil menampilkan maskot, pesan, dan countdown mulai dari tiga.
- Widget test memajukan waktu tiga detik dan memastikan pengguna kembali ke halaman Masuk.
- Widget test memastikan tombol manual tidak menyebabkan navigasi ganda.
- Existing verification tests tetap dijalankan untuk memastikan input, kirim ulang, dan teks besar tidak rusak.

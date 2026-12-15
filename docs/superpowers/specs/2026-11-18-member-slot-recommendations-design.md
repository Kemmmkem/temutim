# Member-slot Recommendations Design

## Intent

Rekomendasi anggota harus menjawab kebutuhan skill setiap posisi anggota, bukan menggabungkan seluruh skill tim dan menyimpulkan satu kandidat mewakili beberapa orang.

## Goals

- Anggota 1, Anggota 2, dan posisi berikutnya memiliki daftar rekomendasi serta skor masing-masing.
- Kandidat dinilai hanya terhadap skill posisi yang sedang dipilih.
- Kandidat yang cocok dengan beberapa posisi boleh muncul di tiap posisi sampai undangan dikirim, tetapi tetap satu orang.
- Detail kandidat dan alasan kecocokan menggunakan konteks posisi aktif.
- Kandidat nyata tetap berasal dari profil mahasiswa terverifikasi yang aktif di `student_directory`.

## Non-goals

- Tidak menggandakan satu kandidat menjadi dua orang.
- Tidak menampilkan akun Auth yang belum melengkapi profil dan belum mengaktifkan kesiapan pencarian.
- Tidak mengubah algoritme kompatibilitas skill atau skema undangan pada perubahan ini.

## Approach

Gunakan satu hasil kandidat dari RPC Supabase, lalu buat `TeamNeed` terfokus untuk setiap posisi anggota di aplikasi. Tab posisi memilih kebutuhan terfokus tersebut; filter, skor, alasan, dan detail semuanya memakai kebutuhan posisi aktif. Pendekatan ini mempertahankan privasi/eligibility Supabase serta menghindari duplikasi data kandidat.

## UX

- Tampilkan tab `Anggota 1`, `Anggota 2`, dan seterusnya di atas filter.
- Tampilkan ringkasan skill untuk posisi aktif.
- Kartu hanya menjelaskan kecocokan untuk posisi aktif; bagian “mendukung beberapa anggota” dihapus.
- Jika tidak ada kandidat relevan, tampilkan keadaan kosong yang menyebut posisi aktif.


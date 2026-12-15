# Undangan kegiatan dosen

Paket ini berisi **rules Firestore lengkap**, bukan potongan yang perlu ditambahkan ke rules lama. `RULES-UNDANGAN-LENGKAP.txt` identik dengan `firestore.rules`. Gunakan dua berkas itu sebagai acuan, bukan `faculty.rules.inc` yang merupakan catatan penyusunan.

## Publikasi

1. Pastikan proyek Firebase adalah `temutim-5b2f5`. Simpan salinan rules yang sedang aktif.
2. Buka `RULES-UNDANGAN-LENGKAP.txt`, Ctrl+A, Ctrl+C. Di editor Firestore Rules, Ctrl+A, Ctrl+V, lalu Publish. Pastikan tidak ada banner merah. Jumlah baris dan SHA256 ada di `CHECKSUMS.txt`.
3. Di Firestore → Indexes → Composite, buat dua indeks pada collection `lecturerInvitations`, query scope Collection:
   - `lecturerUid` Ascending, `createdAt` Descending.
   - `studentUid` Ascending, `createdAt` Descending.
   Tunggu keduanya berstatus Enabled. Definisi yang sama tersedia di `firestore.indexes.json`.

Belum ada publikasi produksi otomatis dari pengerjaan ini. Config `firebase.json` sengaja menggunakan emulator lokal; pengujian memakai proyek demo, bukan data produksi.

## Pemakaian setelah publikasi

1. Mahasiswa masuk dengan akun UPI terverifikasi, buka Profil → Kesiapan kegiatan dosen. Isi jenis kegiatan, skill, tanggal tersedia, jam per minggu, dan metode; tinjau data yang dibagikan lalu simpan.
2. Dosen membuat kebutuhan kegiatan. Rekomendasi hanya memuat mahasiswa yang mengizinkan profil tampil dan sesuai peran/jadwal/metode/jam. Dosen meninjau profil dan mengirim undangan.
3. Mahasiswa membuka Undangan → Dosen, membaca brief dan jadwal, lalu Terima atau Tolak.
4. Status pada kedua akun mengikuti Firebase. Penerimaan mengisi posisi sekaligus; jika posisi terakhir telah diambil orang lain, tidak ada penerimaan semu.

Profil lama tidak diterbitkan otomatis. NIM, email mahasiswa, dan file portofolio privat tidak masuk direktori. Menonaktifkan kesiapan menghapus rekomendasi baru; undangan yang sudah dikirim tetap menjadi riwayat peserta.

## Validasi dan batasannya

`rules.test.cjs` memeriksa akses peserta, opt-in, pemalsuan identitas/snapshot, pengiriman ulang, keputusan terminal, slot/member/roster atomik, revisi usang, penguncian edit setelah penerimaan, dan dua penerimaan bersamaan pada posisi terakhir. Jalankan dari folder ini dengan Node dan Java 21:

```
node node_modules/firebase-tools/lib/bin/firebase.js emulators:exec --only firestore --project demo-temutim-invitations "node --test --test-concurrency=1 rules.test.cjs"
```

Tes rules menggunakan SDK JavaScript di emulator lokal. Tes widget Flutter menggunakan repository memori. Ini bukan bukti pengujian langsung dua akun pada proyek produksi. Pengujian tersebut dilakukan pengguna setelah rules dan indeks terbit; tidak ada akun atau undangan kepada orang lain yang dibuat otomatis.

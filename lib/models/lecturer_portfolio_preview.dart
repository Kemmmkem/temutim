// Fictional portfolio content from Figma page23. No real files or URLs.
class LecturerPortfolioPreview {
  const LecturerPortfolioPreview(
    this.filename,
    this.title,
    this.summary,
    this.contributions,
  );
  final String filename, title, summary;
  final List<String> contributions;
}

const lecturerPortfolioExamples = <String, List<LecturerPortfolioPreview>>{
  "nadia": [
    LecturerPortfolioPreview(
      "Ringkasan_Literatur.pdf",
      "Kajian pembelajaran digital",
      "Menyusun ringkasan sumber dan tema utama untuk kajian pembelajaran digital.",
      [
        "Pemetaan sumber dan topik",
        "Ringkasan temuan penelitian",
        "Pengelolaan sitasi",
      ],
    ),
    LecturerPortfolioPreview(
      "Naskah_Kajian.pdf",
      "Naskah kajian literatur",
      "Menyiapkan struktur naskah dan referensi untuk menyampaikan hasil kajian.",
      ["Struktur pembahasan", "Penulisan akademik", "Daftar referensi"],
    ),
  ],
  "lina": [
    LecturerPortfolioPreview(
      "Naskah_Akademik.pdf",
      "Penyuntingan naskah",
      "Menyunting naskah agar gagasan tersusun dengan jelas dan bahasa konsisten.",
      ["Penyuntingan bahasa", "Struktur argumentasi", "Pemeriksaan sitasi"],
    ),
    LecturerPortfolioPreview(
      "Daftar_Referensi.pdf",
      "Pengelolaan referensi",
      "Menata sumber rujukan untuk mendukung penulisan sebuah karya ilmiah.",
      ["Klasifikasi sumber", "Format referensi", "Pemeriksaan rujukan"],
    ),
  ],
  "maya": [
    LecturerPortfolioPreview(
      "Laporan_Kegiatan.pdf",
      "Laporan kegiatan edukasi",
      "Merangkum pelaksanaan dan hasil kegiatan edukasi dalam laporan tertulis.",
      ["Penulisan laporan", "Ringkasan kegiatan", "Dokumentasi pembelajaran"],
    ),
    LecturerPortfolioPreview(
      "Materi_Edukasi.pdf",
      "Materi diskusi peserta",
      "Menyiapkan bahan diskusi agar peserta dapat mengikuti kegiatan dengan mudah.",
      ["Penyusunan materi", "Fasilitasi diskusi", "Komunikasi peserta"],
    ),
  ],
  "dimas": [
    LecturerPortfolioPreview(
      "Kajian_Teknologi.pdf",
      "Kajian teknologi belajar",
      "Merangkum sumber penelitian mengenai penggunaan teknologi pembelajaran.",
      ["Penelusuran sumber", "Telaah penelitian", "Pemetaan temuan"],
    ),
    LecturerPortfolioPreview(
      "Peta_Sumber.pdf",
      "Peta sumber penelitian",
      "Mengelompokkan artikel berdasarkan tema dan relevansinya untuk sebuah kajian.",
      ["Klasifikasi artikel", "Ringkasan sumber", "Pengelolaan referensi"],
    ),
  ],
  "bima": [
    LecturerPortfolioPreview(
      "Analisis_Survei.pdf",
      "Analisis data survei",
      "Mengolah data survei untuk menghasilkan ringkasan statistik yang mudah ditinjau.",
      ["Pembersihan data", "Statistik deskriptif", "Interpretasi hasil"],
    ),
    LecturerPortfolioPreview(
      "Visualisasi_Data.pdf",
      "Visualisasi hasil analisis",
      "Menyajikan temuan dalam grafik untuk membantu pembacaan hasil penelitian.",
      ["Pembuatan grafik", "Analisis dengan Python", "Penyusunan laporan"],
    ),
  ],
  "salsa": [
    LecturerPortfolioPreview(
      "Modul_Literasi.pdf",
      "Modul literasi digital",
      "Menyusun materi literasi digital yang mudah digunakan dalam kegiatan belajar.",
      ["Desain pembelajaran", "Materi edukasi", "Struktur modul"],
    ),
    LecturerPortfolioPreview(
      "Infografik_Edukasi.pdf",
      "Infografik edukasi",
      "Mengubah materi belajar menjadi visual yang ringkas untuk peserta kegiatan.",
      ["Desain konten", "Hierarki informasi", "Materi literasi"],
    ),
  ],
  "rizky": [
    LecturerPortfolioPreview(
      "Dokumentasi_Kegiatan.pdf",
      "Dokumentasi lapangan",
      "Merangkum aktivitas lapangan melalui dokumentasi foto dan catatan kegiatan.",
      ["Fotografi kegiatan", "Pemilihan foto", "Pengelolaan dokumentasi"],
    ),
    LecturerPortfolioPreview(
      "Laporan_Visual.pdf",
      "Laporan visual kegiatan",
      "Menyusun laporan visual agar rangkaian kegiatan dapat ditinjau kembali.",
      ["Pelaporan kegiatan", "Penyuntingan visual", "Ringkasan aktivitas"],
    ),
  ],
  "tara": [
    LecturerPortfolioPreview(
      "Video_Edukasi.pdf",
      "Produksi video edukasi",
      "Merancang alur video untuk menyampaikan materi edukasi secara terstruktur.",
      ["Alur video", "Penyuntingan", "Komunikasi visual"],
    ),
    LecturerPortfolioPreview(
      "Laporan_Dokumentasi.pdf",
      "Dokumentasi kegiatan daring",
      "Menyusun catatan dan aset dokumentasi untuk kegiatan yang berlangsung daring.",
      ["Dokumentasi daring", "Penyuntingan aset", "Pelaporan"],
    ),
  ],
  "gita": [
    LecturerPortfolioPreview(
      "Rencana_Pendampingan.pdf",
      "Pendampingan peserta",
      "Menyusun kegiatan pendampingan agar peserta dapat belajar secara bertahap.",
      ["Komunikasi peserta", "Fasilitasi kegiatan", "Pendampingan"],
    ),
    LecturerPortfolioPreview(
      "Rencana_Sesi.pdf",
      "Rencana sesi edukasi",
      "Menyiapkan alur sesi dan bahan diskusi untuk kegiatan bersama masyarakat.",
      ["Perencanaan sesi", "Fasilitasi diskusi", "Evaluasi kegiatan"],
    ),
  ],
  "wulan": [
    LecturerPortfolioPreview(
      "Materi_Literasi.pdf",
      "Materi literasi masyarakat",
      "Menyiapkan bahan ajar untuk membantu penyampaian materi literasi digital.",
      ["Materi edukasi", "Desain konten", "Bahan ajar"],
    ),
    LecturerPortfolioPreview(
      "Poster_Edukasi.pdf",
      "Poster edukasi digital",
      "Menyusun poster untuk menyampaikan pesan edukasi dengan visual yang jelas.",
      ["Desain poster", "Hierarki informasi", "Komunikasi visual"],
    ),
  ],
};
const lecturerCandidateAbout = <String, String>{
  "nadia": "Siap berkontribusi melalui riset literatur, penulisan.",
  "lina": "Siap berkontribusi melalui penulisan.",
  "maya": "Siap berkontribusi melalui penulisan, pendampingan.",
  "dimas": "Siap berkontribusi melalui riset literatur.",
  "bima": "Siap berkontribusi melalui analisis data.",
  "salsa": "Siap berkontribusi melalui media edukasi.",
  "rizky": "Siap berkontribusi melalui dokumentasi.",
  "tara": "Siap berkontribusi melalui dokumentasi.",
  "gita": "Siap berkontribusi melalui pendampingan.",
  "wulan": "Siap berkontribusi melalui media edukasi.",
};

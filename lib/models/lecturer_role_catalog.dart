const lecturerSkills = <String, String>{
  'pitching': 'Pitching',
  'analisis-bisnis': 'Analisis bisnis',
  'pemasaran': 'Pemasaran',
  'negosiasi': 'Negosiasi',
  'keuangan': 'Keuangan',
  'manajemen-proyek': 'Manajemen proyek',
  'desain': 'Desain umum',
  'branding': 'Branding',
  'basis-data': 'Basis data',
  'ai-ml': 'AI/ML',
  'riset': 'Riset',
  'kajian-literatur': 'Kajian literatur',
  'metodologi-penelitian': 'Metodologi penelitian',
  'pengumpulan-data': 'Pengumpulan data',
  'survei': 'Survei lapangan',
  'wawancara': 'Wawancara',
  'analisis-data': 'Analisis data',
  'statistika': 'Statistika',
  'visualisasi-data': 'Visualisasi data',
  'penulisan': 'Penulisan akademik',
  'sitasi': 'Sitasi dan referensi',
  'bahasa-inggris': 'Bahasa Inggris',
  'penulisan-laporan': 'Penulisan laporan',
  'editing': 'Penyuntingan',
  'komunikasi': 'Komunikasi',
  'public-speaking': 'Public speaking',
  'fasilitasi': 'Fasilitasi peserta',
  'pendampingan': 'Pendampingan',
  'penyusunan-materi': 'Penyusunan materi edukasi',
  'desain-grafis': 'Desain grafis',
  'desain-ui-ux': 'Desain UI/UX',
  'copywriting': 'Copywriting',
  'fotografi': 'Fotografi',
  'editing-video': 'Editing video',
  'dokumentasi': 'Dokumentasi',
  'koordinasi': 'Koordinasi kegiatan',
  'logistik': 'Logistik',
  'pemrograman': 'Pemrograman',
  'frontend': 'Frontend',
  'backend': 'Backend',
  'pengembangan-mobile': 'Pengembangan mobile',
  'prototyping': 'Prototyping',
};

class RoleSuggestion {
  const RoleSuggestion(this.name, this.skills);
  final String name;
  final List<String> skills;
}

const scientificRoleSuggestions = [
  RoleSuggestion('Riset literatur', [
    'kajian-literatur',
    'metodologi-penelitian',
  ]),
  RoleSuggestion('Analisis data', ['analisis-data', 'statistika']),
  RoleSuggestion('Penulisan akademik', ['penulisan', 'sitasi']),
  RoleSuggestion('Pengumpulan data', ['pengumpulan-data', 'wawancara']),
  RoleSuggestion('Survei lapangan', ['survei', 'komunikasi']),
  RoleSuggestion('Visualisasi hasil', ['visualisasi-data', 'desain-grafis']),
  RoleSuggestion('Pengembangan aplikasi', ['pemrograman', 'prototyping']),
  RoleSuggestion('Koordinasi penelitian', ['koordinasi', 'manajemen-proyek']),
];
const communityRoleSuggestions = [
  RoleSuggestion('Pendamping peserta', ['komunikasi', 'public-speaking']),
  RoleSuggestion('Pembuat materi edukasi', [
    'desain-grafis',
    'penyusunan-materi',
  ]),
  RoleSuggestion('Dokumentasi', ['fotografi', 'dokumentasi']),
  RoleSuggestion('Pelaporan kegiatan', [
    'penulisan-laporan',
    'pengumpulan-data',
  ]),
  RoleSuggestion('Survei lapangan', ['survei', 'wawancara']),
  RoleSuggestion('Koordinasi kegiatan', ['koordinasi', 'manajemen-proyek']),
  RoleSuggestion('Logistik', ['logistik', 'koordinasi']),
  RoleSuggestion('Pengembangan website', ['frontend', 'backend']),
];

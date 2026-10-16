import 'competition_preview.dart';

class CompetitionDetailCopy {
  const CompetitionDetailCopy({
    required this.title,
    required this.focus,
    required this.about,
    required this.skills,
    required this.widths,
    required this.roles,
  });
  final String title, focus, about;
  final List<String> skills, roles;
  final List<double> widths;
}

const _copies = <String, CompetitionDetailCopy>{
  'Business': CompetitionDetailCopy(
    title: 'Business Case\nChallenge',
    focus: 'Ubah analisis menjadi\nsolusi bisnis yang berdampak.',
    about: 'Kompetisi tingkat nasional untuk mengembangkan solusi atas studi kasus bisnis melalui riset, strategi, dan presentasi tim.',
    skills: ['Riset', 'Analisis bisnis', 'Pitching'],
    widths: [66, 122, 90],
    roles: [
      'Riset & analisis masalah',
      'Strategi & solusi bisnis',
      'Pitching & visual presentasi',
    ],
  ),
  'Tech': CompetitionDetailCopy(
    title: 'Innovation\nHackathon',
    focus: 'Bangun ide teknologi\nmenjadi prototype bersama.',
    about: 'Kompetisi tingkat nasional untuk merancang prototype solusi digital. Tim bekerja dari identifikasi masalah hingga demo produk.',
    skills: ['Pemrograman', 'Desain', 'Riset'],
    widths: [124, 78, 66],
    roles: [
      'Riset masalah & kebutuhan pengguna',
      'Desain antarmuka & pengalaman',
      'Pemrograman & demo produk',
    ],
  ),
  'Research': CompetitionDetailCopy(
    title: 'Lomba\nKarya Ilmiah',
    focus: 'Satukan gagasan dan riset\nke dalam karya ilmiah.',
    about: 'Kompetisi tingkat nasional untuk menyusun karya ilmiah berbasis kajian dan data. Gagasan dipresentasikan bersama tim.',
    skills: ['Riset', 'Penulisan', 'Presentasi'],
    widths: [66, 96, 102],
    roles: [
      'Kajian literatur & perumusan ide',
      'Pengolahan data & penulisan',
      'Visual materi & presentasi',
    ],
  ),
};

extension CompetitionDetailContent on CompetitionPreview {
  CompetitionDetailCopy get detailData =>
      _copies[id] ??
      CompetitionDetailCopy(
        title: name,
        focus: type,
        about: 'Informasi lengkap lomba belum tersedia.',
        skills: skills.split(' · '),
        widths: List.filled(skills.split(' · ').length, 66),
        roles: const [],
      );
  String get teamSize => members.split(' · ').first;
}

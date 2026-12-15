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

class CompetitionDescriptionSections {
  const CompetitionDescriptionSections({
    this.intro = '',
    this.theme = '',
    this.requirements = const [],
    this.subthemes = const [],
    this.fees = const [],
    this.payment = const [],
    this.links = const [],
    this.contacts = const [],
  });

  final String intro, theme;
  final List<String> requirements, subthemes, fees, payment, links, contacts;

  factory CompetitionDescriptionSections.parse(String value) {
    final buckets = <String, List<String>>{
      'intro': [], 'theme': [], 'requirements': [], 'subthemes': [],
      'fees': [], 'payment': [], 'links': [], 'contacts': [],
    };
    var section = 'intro';
    for (final raw in value.split(RegExp(r'\r?\n'))) {
      final line = raw
          .trim()
          .replaceAll(RegExp(r'^(?:[-•]\s*|\d+[.)]\s*)'), '')
          .replaceAll(RegExp(r'[*_`]+'), '')
          .trim();
      if (line.isEmpty) continue;
      final heading = line.replaceAll(RegExp(r'^[^A-Za-z0-9]+'), '').toLowerCase();
      if (RegExp(r'^tema(?:\s+lomba)?\s*:').hasMatch(heading)) { section = 'theme'; final colon = line.indexOf(':'); final rest = line.substring(colon + 1).trim(); if (rest.isNotEmpty) buckets[section]!.add(rest); continue; }
      if (heading.contains('syarat utama') || heading.contains('syarat & ketentuan')) { section = 'requirements'; continue; }
      if (heading.contains('subtema')) { section = 'subthemes'; continue; }
      if (heading.contains('biaya pendaftaran')) { section = 'fees'; continue; }
      if (heading.contains('pembayaran')) { section = 'payment'; continue; }
      if (heading.contains('pendaftaran & guidebook')) { section = 'links'; continue; }
      if (heading.contains('contact person')) { section = 'contacts'; continue; }
      buckets[section]!.add(line.replaceAll(RegExp(r'\*'), '').trim());
    }
    List<String> clean(String key) => buckets[key]!
        .map((line) => line.replaceAll(RegExp(r'^[🎯💳🏦🔗☎️📌🌟\s]+'), '').trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    return CompetitionDescriptionSections(
      intro: clean('intro').join(' '),
      theme: clean('theme').join(' '),
      requirements: clean('requirements'),
      subthemes: clean('subthemes'),
      fees: clean('fees'),
      payment: clean('payment'),
      links: clean('links'),
      contacts: clean('contacts'),
    );
  }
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
  CompetitionDetailCopy get detailData => description != null
      ? CompetitionDetailCopy(
          title: name,
          focus: type,
          about: description!,
          skills: const [],
          widths: const [],
          roles: const [],
        )
      : _copies[id] ??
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

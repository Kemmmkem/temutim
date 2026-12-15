import 'competition.dart';

class CompetitionPreview {
  const CompetitionPreview(
    this.id,
    this.category,
    this.type,
    this.name,
    this.deadline,
    this.members,
    this.skills, {
    this.description,
    this.officialUrl,
    this.posterUrl,
    this.managed = false,
  });
  final String id, category, type, name, deadline, members, skills;
  final String? description, officialUrl, posterUrl;
  final bool managed;

  factory CompetitionPreview.fromCompetition(Competition value) =>
      CompetitionPreview(
        value.id,
        value.category,
        value.category,
        value.title,
        _date(value.registrationDeadline),
        '${value.level} · Informasi resmi',
        value.organizer,
        description: value.description,
        officialUrl: value.registrationUrl,
        posterUrl: value.posterUrl,
        managed: true,
      );

  String get levelLabel {
    final parts = members.split(' · ');
    if (managed) return parts.first;
    return parts.length > 1 ? parts.last : 'Nasional';
  }
}

String _date(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

// Existing design prototype records, not published competition listings.
const competitionPreviews = [
  CompetitionPreview(
    'Business',
    'Bisnis',
    'Business case',
    'Business Case Challenge',
    '25 Nov 2026',
    '3–5 anggota · Nasional',
    'Riset · Pitching',
  ),
  CompetitionPreview(
    'Tech',
    'Teknologi',
    'Hackathon',
    'Innovation Hackathon',
    '30 Nov 2026',
    '3–4 anggota · Nasional',
    'Pemrograman · Desain',
  ),
  CompetitionPreview(
    'Research',
    'Karya ilmiah',
    'Karya ilmiah',
    'Lomba Karya Ilmiah',
    '5 Des 2026',
    '2–3 anggota · Nasional',
    'Riset · Penulisan',
  ),
];

class HomeTeam {
  const HomeTeam({
    required this.name,
    required this.memberCount,
    required this.status,
  });
  final String name, status;
  final int memberCount;
}

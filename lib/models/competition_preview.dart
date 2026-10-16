class CompetitionPreview {
  const CompetitionPreview(
    this.id,
    this.category,
    this.type,
    this.name,
    this.deadline,
    this.members,
    this.skills,
  );
  final String id, category, type, name, deadline, members, skills;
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

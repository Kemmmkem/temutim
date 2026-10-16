import 'competition_preview.dart';

const maxTeamSkills = 10;
const teamSkillCatalog = <String>[
  'Riset',
  'Analisis bisnis',
  'Pitching',
  'Desain',
  'Desain UI/UX',
  'Desain grafis',
  'Pemrograman',
  'Frontend',
  'Backend',
  'Pengembangan mobile',
  'Analisis data',
  'Visualisasi data',
  'Statistika',
  'Penulisan',
  'Kajian literatur',
  'Metodologi penelitian',
  'Presentasi',
  'Public speaking',
  'Prototyping',
  'Manajemen proyek',
  'Keuangan',
  'Pemasaran',
  'Copywriting',
  'Editing video',
  'Dokumentasi',
  'Bahasa Inggris',
];

class TeamOptions {
  const TeamOptions(this.min, this.max, this.roles, this.skills, this.widths);
  final int min, max;
  final List<String> roles, skills;
  final List<double> widths;
}

const teamOptions = <String, TeamOptions>{
  'Business': TeamOptions(
    3,
    5,
    ['Riset & analisis', 'Strategi bisnis', 'Pitching'],
    ['Riset', 'Analisis bisnis', 'Pitching'],
    [66, 122, 90],
  ),
  'Tech': TeamOptions(
    3,
    4,
    ['Riset pengguna', 'Desain UI/UX', 'Pemrograman'],
    ['Pemrograman', 'Desain', 'Riset'],
    [124, 78, 66],
  ),
  'Research': TeamOptions(
    2,
    3,
    ['Kajian literatur', 'Analisis & penulisan', 'Presentasi'],
    ['Riset', 'Penulisan', 'Presentasi'],
    [66, 96, 102],
  ),
};

class TeamProblem implements Exception {
  const TeamProblem(this.message);
  final String message;
}

class TeamNeed {
  TeamNeed({
    required this.competitionId,
    required this.name,
    required this.role,
    required this.additionalMembers,
    required List<String> skills,
    this.revision = 0,
  }) : skills = List.unmodifiable(skills);
  final String competitionId, name, role;
  final int additionalMembers, revision;
  final List<String> skills;
  CompetitionPreview get competition =>
      competitionPreviews.firstWhere((c) => c.id == competitionId);
  bool get isValid {
    final options = teamOptions[competitionId];
    return options != null &&
        name.trim().isNotEmpty &&
        name.trim().length <= 60 &&
        options.roles.contains(role) &&
        additionalMembers >= options.min - 1 &&
        additionalMembers <= options.max - 1 &&
        skills.isNotEmpty &&
        skills.length <= maxTeamSkills &&
        skills.toSet().length == skills.length &&
        skills.every(teamSkillCatalog.contains) &&
        revision >= 0;
  }

  TeamNeed withRevision(int value) => TeamNeed(
    competitionId: competitionId,
    name: name.trim(),
    role: role,
    additionalMembers: additionalMembers,
    skills: skills,
    revision: value,
  );
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'competitionId': competitionId,
    'name': name.trim(),
    'creatorRole': role,
    'additionalMembers': additionalMembers,
    'neededSkills': skills,
    'revision': revision,
  };
  factory TeamNeed.fromJson(Map<String, dynamic> data) => TeamNeed(
    competitionId: data['competitionId'] as String,
    name: data['name'] as String,
    role: data['creatorRole'] as String,
    additionalMembers: data['additionalMembers'] as int,
    skills: List<String>.from(data['neededSkills'] as List),
    revision: data['revision'] as int,
  );
}

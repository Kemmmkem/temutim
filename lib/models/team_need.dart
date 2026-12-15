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
  const TeamOptions(
    this.min,
    this.max,
    this.roles,
    this.skills,
    this.widths, {
    this.category = '',
  });
  final int min, max;
  final List<String> roles, skills;
  final List<double> widths;
  final String category;
}

const teamOptions = <String, TeamOptions>{
  'Business': TeamOptions(
    3,
    5,
    ['Riset & analisis', 'Strategi bisnis', 'Pitching'],
    ['Riset', 'Analisis bisnis', 'Pitching'],
    [66, 122, 90],
    category: 'Bisnis',
  ),
  'Tech': TeamOptions(
    3,
    4,
    ['Riset pengguna', 'Desain UI/UX', 'Pemrograman'],
    ['Pemrograman', 'Desain', 'Riset'],
    [124, 78, 66],
    category: 'Teknologi',
  ),
  'Research': TeamOptions(
    2,
    3,
    ['Kajian literatur', 'Analisis & penulisan', 'Presentasi'],
    ['Riset', 'Penulisan', 'Presentasi'],
    [66, 96, 102],
    category: 'Karya ilmiah',
  ),
};
TeamOptions teamOptionsFor({
  required String competitionId,
  required String category,
}) {
  final byId = teamOptions[competitionId];
  if (byId != null) return byId;

  final normalized = category.trim().toLowerCase();

  if (normalized.contains('bisnis') ||
      normalized.contains('business') ||
      normalized.contains('wirausaha')) {
    return TeamOptions(
      2,
      5,
      [
        'Riset & analisis',
        'Strategi',
        'Desain',
        'Teknis',
        'Keuangan',
        'Pemasaran',
        'Operasional',
        'Dokumentasi',
        'Presentasi',
      ],
      teamSkillCatalog.take(3).toList(),
      const [100, 72, 66],
    );
  }

  if (normalized.contains('teknologi') ||
      normalized.contains('technology') ||
      normalized.contains('hackathon') ||
      normalized.contains('tech')) {
    return teamOptions['Tech']!;
  }

  if (normalized.contains('karya ilmiah') ||
      normalized.contains('riset') ||
      normalized.contains('penelitian') ||
      normalized.contains('research')) {
    return teamOptions['Research']!;
  }

  // Kategori yang belum dikenal memakai konfigurasi Business
  // sebagai aturan umum, agar halaman tetap bisa digunakan.
  return teamOptions['Business']!;
}

class TeamProblem implements Exception {
  const TeamProblem(this.message);
  final String message;
}

class TeamNeed {
  TeamNeed({
    this.id = '',
    this.ownerUserId = '',
    required this.competitionId,
    this.competitionCategory = '',
    required this.name,
    required this.role,
    required this.additionalMembers,
    required List<String> skills,
    Map<String, List<String>> memberSkills = const {},
    this.revision = 0,
  }) : skills = List.unmodifiable(skills),
       memberSkills = Map.unmodifiable({
         for (final entry in memberSkills.entries)
           entry.key: List<String>.unmodifiable(entry.value),
       });
  final String id, ownerUserId, competitionId, name, role, competitionCategory;
  final int additionalMembers, revision;
  final List<String> skills;
  final Map<String, List<String>> memberSkills;
  int joinedMembersFromTotal(int totalIncludingOwner) =>
      (totalIncludingOwner - 1).clamp(0, additionalMembers).toInt();
  bool isFullAtTotalMembers(int totalIncludingOwner) =>
      joinedMembersFromTotal(totalIncludingOwner) >= additionalMembers;
  List<String> skillsForMember(int index) =>
      memberSkills['Anggota $index'] ?? skills;

  TeamNeed forMember(int index) {
    final label = 'Anggota $index';
    final focusedSkills = skillsForMember(index);
    return TeamNeed(
      id: id,
      ownerUserId: ownerUserId,
      competitionId: competitionId,
      competitionCategory: competitionCategory,
      name: name,
      role: role,
      additionalMembers: additionalMembers,
      skills: focusedSkills,
      memberSkills: {label: focusedSkills},
      revision: revision,
    );
  }

  CompetitionPreview get competition {
    for (final item in competitionPreviews) {
      if (item.id == competitionId) return item;
    }

    // Untuk lomba Supabase, ID lomba tidak ada di daftar contoh.
    return CompetitionPreview(
      competitionId,
      competitionCategory.isEmpty ? 'Lomba' : competitionCategory,
      competitionCategory.isEmpty ? 'Lomba' : competitionCategory,
      'Lomba kampus',
      '',
      'Informasi resmi',
      '',
    );
  }

  bool get isValid {
    final options = teamOptionsFor(
      competitionId: competitionId,
      category: competitionCategory.isEmpty
          ? competition.category
          : competitionCategory,
    );
    return name.trim().isNotEmpty &&
        name.trim().length <= 60 &&
        options.roles.contains(role) &&
        additionalMembers >= options.min - 1 &&
        additionalMembers <= options.max - 1 &&
        skills.isNotEmpty &&
        skills.length <= maxTeamSkills &&
        skills.toSet().length == skills.length &&
        skills.every(teamSkillCatalog.contains) &&
        memberSkills.values.every(
          (items) =>
              items.isNotEmpty &&
              items.length <= maxTeamSkills &&
              items.toSet().length == items.length &&
              items.every(teamSkillCatalog.contains),
        ) &&
        revision >= 0;
  }

  TeamNeed withRevision(int value) => TeamNeed(
    id: id,
    ownerUserId: ownerUserId,
    competitionId: competitionId,
    competitionCategory: competitionCategory,
    name: name.trim(),
    role: role,
    additionalMembers: additionalMembers,
    skills: skills,
    memberSkills: memberSkills,
    revision: value,
  );
  TeamNeed withIdentity({String? id, String? ownerUserId}) => TeamNeed(
    id: id ?? this.id,
    ownerUserId: ownerUserId ?? this.ownerUserId,
    competitionId: competitionId,
    competitionCategory: competitionCategory,
    name: name.trim(),
    role: role,
    additionalMembers: additionalMembers,
    skills: skills,
    memberSkills: memberSkills,
    revision: revision,
  );
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'id': id,
    'ownerUserId': ownerUserId,
    'competitionId': competitionId,
    'competitionCategory': competitionCategory,
    'name': name.trim(),
    'creatorRole': role,
    'additionalMembers': additionalMembers,
    'neededSkills': skills,
    'memberSkills': memberSkills,
    'revision': revision,
  };
  Map<String, dynamic> toDatabaseRow() => {
    'competition_id': competitionId,
    'competition_category': competitionCategory,
    'name': name.trim(),
    'creator_role': role,
    'additional_members': additionalMembers,
    'needed_skills': List<String>.of(skills),
    'member_skills': memberSkills.map(
      (key, value) => MapEntry(key, List<String>.of(value)),
    ),
    'revision': revision,
  };

  factory TeamNeed.fromDatabaseRow(Map<String, dynamic> row) => TeamNeed(
    id: row['id'] as String? ?? '',
    ownerUserId: row['user_id'] as String? ?? '',
    competitionId: row['competition_id'] as String,
    competitionCategory: row['competition_category'] as String? ?? '',
    name: row['name'] as String,
    role: row['creator_role'] as String,
    additionalMembers: (row['additional_members'] as num).toInt(),
    skills: List<String>.from(row['needed_skills'] as List),
    memberSkills: _memberSkills(row['member_skills']),
    revision: (row['revision'] as num).toInt(),
  );

  factory TeamNeed.fromJson(Map<String, dynamic> data) => TeamNeed(
    id: data['id'] as String? ?? '',
    ownerUserId: data['ownerUserId'] as String? ?? '',
    competitionId: data['competitionId'] as String,
    competitionCategory: data['competitionCategory'] as String? ?? '',
    name: data['name'] as String,
    role: data['creatorRole'] as String,
    additionalMembers: data['additionalMembers'] as int,
    skills: List<String>.from(data['neededSkills'] as List),
    memberSkills: _memberSkills(data['memberSkills']),
    revision: data['revision'] as int,
  );
}

Map<String, List<String>> _memberSkills(Object? value) {
  if (value is! Map) return const {};
  return value.map(
    (key, skills) =>
        MapEntry(key.toString(), List<String>.from(skills as List)),
  );
}

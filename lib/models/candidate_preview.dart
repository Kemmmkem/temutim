import 'team_need.dart';
import 'student_profile.dart';

const _skillChildren = <String, Set<String>>{
  'pemrograman': {
    'frontend',
    'backend',
    'pengembangan mobile',
    'basis data',
    'ai/ml',
  },
  'desain': {'desain ui/ux', 'desain grafis'},
  'riset': {'kajian literatur', 'metodologi penelitian', 'pengumpulan data'},
  'analisis data': {'statistika', 'visualisasi data'},
  'presentasi': {'pitching', 'public speaking'},
  'pemasaran': {'branding', 'copywriting'},
};

const _relatedSkillPairs = <String, Map<String, double>>{
  'analisis bisnis': {'keuangan': 0.50, 'pemasaran': 0.45},
  'pemasaran': {'negosiasi': 0.45},
  'penulisan': {
    'kajian literatur': 0.55,
    'copywriting': 0.45,
    'dokumentasi': 0.45,
  },
  'prototyping': {'desain ui/ux': 0.65, 'frontend': 0.40},
  'editing video': {'desain grafis': 0.55},
  'manajemen proyek': {'dokumentasi': 0.40},
  'metodologi penelitian': {'statistika': 0.45},
  'pengumpulan data': {'analisis data': 0.40},
  'ai/ml': {'analisis data': 0.45},
};

String _normalizeSkill(String skill) {
  final normalized = skill.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return normalized == 'penulisan ilmiah' ? 'penulisan' : normalized;
}

double _skillCompatibility(String requested, String candidate) {
  final need = _normalizeSkill(requested);
  final profile = _normalizeSkill(candidate);
  if (need == profile) return 1;

  // A general skill supports a related specialty, but cannot claim full
  // proficiency in that specialty. This keeps adjacent matches partial.
  if ((_skillChildren[need]?.contains(profile) ?? false) ||
      (_skillChildren[profile]?.contains(need) ?? false)) {
    return 0.65;
  }

  final direct = _relatedSkillPairs[need]?[profile];
  if (direct != null) return direct;
  final reverse = _relatedSkillPairs[profile]?[need];
  if (reverse != null) return reverse;

  // Different specialties in the same skill family get a smaller partial
  // match than a general skill paired with one of its specialties.
  for (final children in _skillChildren.values) {
    if (children.contains(need) && children.contains(profile)) return 0.35;
  }
  return 0;
}

class _SkillMatch {
  const _SkillMatch(this.required, this.profileSkill, this.weight);
  final String required, profileSkill;
  final double weight;
}

// Candidate previews support the local design fixtures and safe public profiles.
class CandidatePreview {
  const CandidatePreview({
    required this.id,
    required this.name,
    required this.initials,
    required this.programme,
    required this.score,
    required this.skills,
    required this.skillWidths,
    required this.reason,
    required this.experience,
    required this.portfolio,
    required this.hasCompetitionExperience,
    this.isRealProfile = false,
  });
  final String id, name, initials, programme, reason, experience, portfolio;
  final int score;
  final List<String> skills;
  final List<double> skillWidths;
  final bool hasCompetitionExperience;
  final bool isRealProfile;
  CandidatePreview withMatch(TeamNeed need) => CandidatePreview(
    id: id,
    name: name,
    initials: initials,
    programme: programme,
    score: matchScore(need),
    skills: skills,
    skillWidths: skillWidths,
    reason: matchReason(need),
    experience: experience,
    portfolio: portfolio,
    hasCompetitionExperience: hasCompetitionExperience,
    isRealProfile: isRealProfile,
  );
  int matchScore(TeamNeed need) {
    final matches = _skillMatches(need);
    if (matches.isEmpty) return 0;
    return (100 *
            matches.fold<double>(0, (sum, match) => sum + match.weight) /
            matches.length)
        .round();
  }

  bool isVisibleRecommendation(TeamNeed need) => matchScore(need) >= 1;

  factory CandidatePreview.fromStudentProfileRow(Map<String, dynamic> row) {
    final name = (row['full_name'] as String? ?? '').trim();
    final skillIds = List<String>.from(row['skill_ids'] as List? ?? const []);
    final skills = skillIds
        .map((id) => profileSkills[id])
        .whereType<String>()
        .toList(growable: false);
    final program = programStudies[row['program_study_id']] ?? 'Program studi';
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    final experience = (row['experience'] as String? ?? '').trim();
    return CandidatePreview(
      id: row['user_id'] as String,
      name: name,
      initials: initials.isEmpty ? '?' : initials,
      programme: '$program · UPI',
      score: 0,
      skills: skills,
      skillWidths: skills
          .map(
            (skill) => (skill.length * 7.0 + 26).clamp(66.0, 150.0).toDouble(),
          )
          .toList(growable: false),
      reason: '',
      experience: experience.isEmpty
          ? 'Belum ada pengalaman yang dicantumkan.'
          : experience,
      portfolio: '',
      hasCompetitionExperience: (row['experience'] as String? ?? '')
          .trim()
          .isNotEmpty,
      isRealProfile: true,
    );
  }

  List<String> missingSkills(TeamNeed need) {
    return [
      for (final match in _skillMatches(need))
        if (match.weight == 0) match.required,
    ];
  }

  List<String> matchedSkills(TeamNeed need) {
    return [
      for (final match in _skillMatches(need))
        if (match.weight > 0) match.required,
    ];
  }

  List<String> requiredSkills(TeamNeed need) {
    final perMember = need.memberSkills.values.expand((items) => items).toSet();
    return (perMember.isEmpty ? need.skills : perMember).toList();
  }

  List<_SkillMatch> _skillMatches(TeamNeed need) => [
    for (final required in requiredSkills(need)) _bestMatch(required),
  ];

  _SkillMatch _bestMatch(String required) {
    var best = _SkillMatch(required, '', 0);
    for (final profileSkill in skills) {
      final weight = _skillCompatibility(required, profileSkill);
      if (weight > best.weight)
        best = _SkillMatch(required, profileSkill, weight);
      if (weight == 1) break;
    }
    return best;
  }

  /// Explains exactly which requested skills on which member slots this
  /// profile supports. Skills are self-reported profile data, not verified.
  List<String> supportedMemberNeeds(TeamNeed need) {
    return [
      for (final entry in need.memberSkills.entries)
        if (entry.value.any((skill) => _bestMatch(skill).weight > 0))
          '${entry.key}: ${entry.value.map(_bestMatch).where((match) => match.weight > 0).map(_describeMatch).join(', ')}',
    ];
  }

  String _describeMatch(_SkillMatch match) => match.weight == 1
      ? match.required
      : '${match.required} ← ${match.profileSkill} '
            '(serumpun ${(match.weight * 100).round()}%)';

  String matchReason(TeamNeed need) {
    final target = requiredSkills(need);
    final matched = matchedSkills(need);
    if (target.isEmpty)
      return 'Belum ada skill kebutuhan yang dicatat untuk tim ini.';
    if (matched.isEmpty) {
      return '0 dari ${target.length} skill kebutuhan tim tercantum di profil ini. '
          'Belum ada kecocokan skill yang bisa ditunjukkan.';
    }
    final coverage = matchScore(need);
    final explanations = _skillMatches(need)
        .where((match) => match.weight > 0 && match.weight < 1)
        .map(_describeMatch)
        .toList();
    final relatedText = explanations.isEmpty
        ? ''
        : ' Kecocokan serumpun: ${explanations.join('; ')}.';
    return 'Profil kandidat mencantumkan ${matched.length} dari ${target.length} '
        'skill yang dibutuhkan tim ($coverage% berbobot). Skill cocok: '
        '${matched.join(', ')}.$relatedText';
  }

  bool relevantTo(Iterable<String> needed) {
    return needed.any(
      (required) =>
          skills.any((skill) => _skillCompatibility(required, skill) > 0),
    );
  }
}

const candidateExamples = <String, List<CandidatePreview>>{
  "Business": [
    CandidatePreview(
      id: "Business-Ardi",
      name: "Ardi Pratama",
      initials: "AP",
      programme: "Manajemen · UPI",
      score: 94,
      skills: ["Analisis bisnis", "Pitching"],
      skillWidths: [122, 90],
      reason: "Analisis kasus dan pitching melengkapi peran riset dalam contoh kebutuhan tim.",
      experience: "Finalis business case kampus.",
      portfolio: "Contoh pitch deck dan analisis pasar.",
      hasCompetitionExperience: true,
    ),
    CandidatePreview(
      id: "Business-Salsa",
      name: "Salsa Amalia",
      initials: "SA",
      programme: "Ilmu Komunikasi · UPI",
      score: 88,
      skills: ["Pitching", "Riset"],
      skillWidths: [90, 66],
      reason: "Pengalaman presentasi mendukung penyampaian solusi bisnis tim.",
      experience: "Presenter dalam proyek kelas.",
      portfolio: "Contoh materi presentasi strategi.",
      hasCompetitionExperience: false,
    ),
    CandidatePreview(
      id: "Business-Bima",
      name: "Bima Ramadhan",
      initials: "BR",
      programme: "Akuntansi · UPI",
      score: 81,
      skills: ["Riset", "Analisis data"],
      skillWidths: [66, 112],
      reason: "Analisis data dapat membantu pengujian gagasan, tetapi pitching perlu dilengkapi.",
      experience: "Proyek analisis data perkuliahan.",
      portfolio: "Contoh laporan analisis keuangan.",
      hasCompetitionExperience: false,
    ),
  ],
  "Tech": [
    CandidatePreview(
      id: "Tech-Raka",
      name: "Raka Pradana",
      initials: "RP",
      programme: "Ilmu Komputer · UPI",
      score: 94,
      skills: ["Pemrograman", "Desain"],
      skillWidths: [124, 78],
      reason: "Pemrograman dan desain mendukung pembuatan prototype dari hasil riset pengguna.",
      experience: "Finalis hackathon kampus.",
      portfolio: "Contoh prototype aplikasi edukasi.",
      hasCompetitionExperience: true,
    ),
    CandidatePreview(
      id: "Tech-Dina",
      name: "Dina Maharani",
      initials: "DM",
      programme: "Pend. Multimedia · UPI",
      score: 88,
      skills: ["Desain", "Riset"],
      skillWidths: [78, 66],
      reason: "Desain antarmuka dan riset membantu menerjemahkan masalah menjadi alur produk.",
      experience: "Desainer dalam proyek kelas.",
      portfolio: "Contoh studi kasus desain UI/UX.",
      hasCompetitionExperience: false,
    ),
    CandidatePreview(
      id: "Tech-Fajar",
      name: "Fajar Ramadhan",
      initials: "FR",
      programme: "Pend. Ilmu Komputer · UPI",
      score: 81,
      skills: ["Riset", "Analisis data"],
      skillWidths: [66, 112],
      reason: "Analisis data mendukung validasi masalah; tim masih membutuhkan pembuat prototype.",
      experience: "Proyek olah data perkuliahan.",
      portfolio: "Contoh notebook analisis data.",
      hasCompetitionExperience: false,
    ),
  ],
  "Research": [
    CandidatePreview(
      id: "Research-Nisa",
      name: "Nisa Aulia",
      initials: "NA",
      programme: "Pend. Biologi · UPI",
      score: 94,
      skills: ["Penulisan", "Presentasi"],
      skillWidths: [96, 102],
      reason: "Penulisan dan presentasi melengkapi kajian literatur dalam contoh kebutuhan tim.",
      experience: "Finalis karya ilmiah kampus.",
      portfolio: "Contoh naskah karya ilmiah.",
      hasCompetitionExperience: true,
    ),
    CandidatePreview(
      id: "Research-Iqbal",
      name: "Iqbal Maulana",
      initials: "IM",
      programme: "Pend. Bahasa · UPI",
      score: 88,
      skills: ["Penulisan", "Riset"],
      skillWidths: [96, 66],
      reason: "Penulisan terstruktur membantu mengembangkan gagasan menjadi naskah ilmiah.",
      experience: "Penulis laporan proyek kelas.",
      portfolio: "Contoh artikel kajian literatur.",
      hasCompetitionExperience: false,
    ),
    CandidatePreview(
      id: "Research-Putri",
      name: "Putri Anindya",
      initials: "PA",
      programme: "Statistika · UPI",
      score: 81,
      skills: ["Riset", "Analisis data"],
      skillWidths: [66, 112],
      reason: "Pengolahan data memperkuat temuan; tim masih perlu melengkapi penulisan dan presentasi.",
      experience: "Proyek statistik perkuliahan.",
      portfolio: "Contoh laporan olah data penelitian.",
      hasCompetitionExperience: false,
    ),
  ],
};

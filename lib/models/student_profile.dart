import 'dart:typed_data';

const programStudies = <String, String>{
  'bisnis-digital': 'Bisnis Digital',
  'kewirausahaan': 'Kewirausahaan',
  'desain-produk-industri': 'Desain Produk Industri',
  'pgsd': 'PGSD',
  'pgpaud': 'PGPAUD',
};
const profileSkills = <String, String>{
  'pitching': 'Pitching',
  'analisis-bisnis': 'Analisis bisnis',
  'pemasaran': 'Pemasaran',
  'negosiasi': 'Negosiasi',
  'keuangan': 'Keuangan',
  'manajemen-proyek': 'Manajemen proyek',
  'desain': 'Desain',
  'desain-ui-ux': 'Desain UI/UX',
  'desain-grafis': 'Desain grafis',
  'branding': 'Branding',
  'copywriting': 'Copywriting',
  'prototyping': 'Prototyping',
  'editing-video': 'Editing video',
  'pemrograman': 'Pemrograman',
  'frontend': 'Frontend',
  'backend': 'Backend',
  'pengembangan-mobile': 'Pengembangan mobile',
  'basis-data': 'Basis data',
  'ai-ml': 'AI/ML',
  'riset': 'Riset',
  'kajian-literatur': 'Kajian literatur',
  'pengumpulan-data': 'Pengumpulan data',
  'analisis-data': 'Analisis data',
  'statistika': 'Statistika',
  'penulisan': 'Penulisan ilmiah',
};
const competitionInterests = <String, String>{
  'business-case': 'Business case',
  'karya-ilmiah': 'Karya ilmiah',
  'hackathon': 'Hackathon',
  'desain-ui-ux': 'Desain UI/UX',
  'pkm': 'PKM',
  'data-science': 'Data science',
  'business-plan': 'Business plan / Startup',
  'esai': 'Esai',
  'debat': 'Debat',
  'inovasi-teknologi': 'Inovasi teknologi',
};

class ProfileProblem implements Exception {
  const ProfileProblem(this.message);
  final String message;
}

class StudentProfile {
  const StudentProfile({
    required this.fullName,
    required this.nim,
    this.programStudyId = '',
    this.skillIds = const [],
    this.interestIds = const [],
    this.experience = '',
    this.certificate,
    this.portfolio,
    this.draftFields,
  });
  final String fullName, nim, programStudyId, experience;
  final List<String> skillIds, interestIds;
  final Map<String, dynamic>? certificate, portfolio;
  // Local draft metadata. Never included in the Firestore payload.
  final List<String>? draftFields;
  Set<String> get effectiveDraftFields =>
      draftFields?.toSet() ??
      {
        if (fullName.isNotEmpty) 'fullName',
        if (nim.isNotEmpty) 'nim',
        if (programStudyId.isNotEmpty) 'programStudyId',
        if (skillIds.isNotEmpty) 'skillIds',
        if (interestIds.isNotEmpty) 'interestIds',
        if (experience.isNotEmpty) 'experience',
        if (certificate != null) 'certificate',
        if (portfolio != null) 'portfolio',
      };
  Map<String, dynamic> toDraftJson() => {
    ...toJson(),
    'draftFields': effectiveDraftFields.toList(),
  };
  StudentProfile mergeDraftOver(StudentProfile base) {
    final result = base.toJson(), changes = toJson();
    for (final field in effectiveDraftFields) {
      if (changes.containsKey(field) && field != 'schemaVersion') {
        result[field] = changes[field];
      }
    }
    result['draftFields'] = effectiveDraftFields.toList();
    return StudentProfile.fromJson(result);
  }

  bool get isComplete =>
      fullName.trim().isNotEmpty &&
      fullName.trim().length <= 100 &&
      RegExp(r'^\d{5,20}$').hasMatch(nim) &&
      programStudies.containsKey(programStudyId) &&
      skillIds.isNotEmpty &&
      skillIds.length <= 6 &&
      skillIds.toSet().length == skillIds.length &&
      skillIds.every(profileSkills.containsKey) &&
      interestIds.isNotEmpty &&
      interestIds.length <= 4 &&
      interestIds.toSet().length == interestIds.length &&
      interestIds.every(competitionInterests.containsKey) &&
      experience.length <= 2000 &&
      (certificate == null || experience.trim().isNotEmpty);
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'fullName': fullName.trim(),
    'nim': nim,
    'programStudyId': programStudyId,
    'skillIds': skillIds,
    'interestIds': interestIds,
    'experience': experience.trim(),
    'certificate': certificate,
    'portfolio': portfolio,
  };
  Map<String, dynamic> toDatabaseRow() => {
    'schema_version': 1,
    'full_name': fullName.trim(),
    'nim': nim.trim(),
    'program_study_id': programStudyId,
    'skill_ids': List<String>.of(skillIds),
    'interest_ids': List<String>.of(interestIds),
    'experience': experience.trim(),
    'certificate': certificate,
    'portfolio': portfolio,
  };

  factory StudentProfile.fromDatabaseRow(Map<String, dynamic> row) {
    final version = row['schema_version'];
    if (version != 1) {
      throw const ProfileProblem('Versi profil ini belum dapat dibuka.');
    }
    return StudentProfile.fromJson({
      'schemaVersion': version,
      'fullName': row['full_name'],
      'nim': row['nim'],
      'programStudyId': row['program_study_id'],
      'skillIds': row['skill_ids'],
      'interestIds': row['interest_ids'],
      'experience': row['experience'],
      'certificate': row['certificate'],
      'portfolio': row['portfolio'],
    });
  }

  factory StudentProfile.fromJson(Map<String, dynamic> data) {
    if (data['schemaVersion'] != 1) {
      throw const ProfileProblem('Versi profil ini belum dapat dibuka.');
    }
    return StudentProfile(
      fullName: data['fullName'] as String? ?? '',
      nim: data['nim'] as String? ?? '',
      programStudyId: data['programStudyId'] as String? ?? '',
      skillIds: List<String>.from(data['skillIds'] as List? ?? []),
      interestIds: List<String>.from(data['interestIds'] as List? ?? []),
      experience: data['experience'] as String? ?? '',
      certificate: data['certificate'] == null
          ? null
          : Map<String, dynamic>.from(data['certificate'] as Map),
      draftFields: data['draftFields'] == null
          ? null
          : List<String>.from(data['draftFields'] as List),
      portfolio: data['portfolio'] == null
          ? null
          : Map<String, dynamic>.from(data['portfolio'] as Map),
    );
  }
}

class PortfolioSelection {
  PortfolioSelection._(this.name, this.bytes, this.contentType);
  final String name, contentType;
  final Uint8List bytes;
  static const maxBytes = 10 * 1024 * 1024;
  factory PortfolioSelection.checked(String name, Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const ProfileProblem('Pilih file berukuran maksimal 10 MB.');
    }
    bool starts(List<int> signature) =>
        bytes.length >= signature.length &&
        List.generate(
          signature.length,
          (i) => bytes[i] == signature[i],
        ).every((v) => v);
    final ext = name.split('.').last.toLowerCase();
    final type = switch (ext) {
      'pdf' when starts([37, 80, 68, 70, 45]) => 'application/pdf',
      'png' when starts([137, 80, 78, 71, 13, 10, 26, 10]) => 'image/png',
      'jpg' || 'jpeg' when starts([255, 216, 255]) => 'image/jpeg',
      _ => throw const ProfileProblem(
        'Gunakan file PDF, JPG, atau PNG yang valid.',
      ),
    };
    final safeName = name.replaceAll(RegExp(r'[\x00-\x1f/\\]'), '_');
    if (safeName.length > 160) {
      throw const ProfileProblem(
        'Nama file terlalu panjang. Pendekkan lalu pilih kembali.',
      );
    }
    return PortfolioSelection._(safeName, bytes, type);
  }
}

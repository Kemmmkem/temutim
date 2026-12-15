import 'lecturer_role_catalog.dart';

enum ActivityKind {
  scientific(
    'scientific',
    'Karya ilmiah',
    'bookopen',
    6,
    [4, 6],
    [
      ActivityRole(
        'literature',
        'Riset literatur',
        'Pencarian sumber dan telaah pustaka',
      ),
      ActivityRole('writing', 'Penulisan', 'Penulisan akademik dan sitasi'),
      ActivityRole(
        'data-analysis',
        'Analisis data',
        'Pengolahan dan interpretasi data',
      ),
    ],
  ),
  community(
    'community',
    'Pengabdian',
    'handheart',
    4,
    [3, 5],
    [
      ActivityRole(
        'education-media',
        'Media edukasi',
        'Desain konten dan materi edukasi',
      ),
      ActivityRole(
        'documentation',
        'Dokumentasi',
        'Fotografi, video, dan pelaporan',
      ),
      ActivityRole(
        'mentoring',
        'Pendampingan',
        'Komunikasi dan fasilitasi peserta',
      ),
    ],
  );

  const ActivityKind(
    this.id,
    this.label,
    this.icon,
    this.weeks,
    this.hours,
    this.roles,
  );
  final String id, label, icon;
  final int weeks;
  final List<int> hours;
  final List<ActivityRole> roles;
  static ActivityKind parse(String id) => values.firstWhere((v) => v.id == id);
}

class ActivityRole {
  const ActivityRole(this.id, this.title, this._legacySkill)
    : quantity = 1,
      skillIds = const [];
  const ActivityRole.custom({
    required this.id,
    required this.title,
    required this.quantity,
    required this.skillIds,
  }) : _legacySkill = '';
  final String id, title, _legacySkill;
  final int quantity;
  final List<String> skillIds;
  String get skill => skillIds.isEmpty
      ? _legacySkill
      : skillIds.map((id) => lecturerSkills[id] ?? id).join(' · ');
  bool get isValid =>
      title.trim().isNotEmpty &&
      title.length <= 80 &&
      quantity >= 1 &&
      quantity <= 100 &&
      skillIds.isNotEmpty &&
      skillIds.length <= 6 &&
      skillIds.toSet().length == skillIds.length &&
      skillIds.every(lecturerSkills.containsKey);
  Map<String, dynamic> get content => {
    'title': title.trim(),
    'quantity': quantity,
    'skillIds': List<String>.of(skillIds),
  };
  factory ActivityRole.fromMap(Map<String, dynamic> d, int index) =>
      ActivityRole.custom(
        id: 'role-$index',
        title: d['title'],
        quantity: d['quantity'],
        skillIds: List<String>.from(d['skillIds']),
      );
}

DateTime activityDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);
List<DateTime> activityDatePresets(DateTime now) {
  final date = activityDay(now).add(const Duration(days: 14));
  final first = date.add(
    Duration(days: (DateTime.monday - date.weekday + 7) % 7),
  );
  return [first, first.add(const Duration(days: 7))];
}

String activityDate(DateTime d, {bool year = true}) =>
    '${d.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][d.month - 1]}${year ? ' ${d.year}' : ''}';

class LecturerActivity {
  const LecturerActivity({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.studentCount,
    required this.startDate,
    required this.hoursPerWeek,
    required this.workMode,
    this.revision = 0,
    this.createdAt,
    this.updatedAt,
    this.roleGroups,
    DateTime? endDate,
  }) : _scheduledEnd = endDate;
  final String id, title, description, workMode;
  final ActivityKind kind;
  final int studentCount, hoursPerWeek, revision;
  final DateTime startDate;
  final DateTime? createdAt, updatedAt;
  final List<ActivityRole>? roleGroups;
  final DateTime? _scheduledEnd;
  bool get hasCustomSchedule => _scheduledEnd != null;
  DateTime get endDate => _scheduledEnd == null
      ? activityDay(startDate).add(Duration(days: kind.weeks * 7))
      : activityDay(_scheduledEnd);
  List<ActivityRole> get roles =>
      roleGroups ?? kind.roles.take(studentCount).toList();
  String get roleSummary => roles
      .map((r) => roleGroups == null ? r.title : '${r.title} (${r.quantity})')
      .join(' · ');
  bool get allocationValid => roleGroups == null
      ? [2, 3].contains(studentCount)
      : roleGroups!.isNotEmpty &&
            roleGroups!.length <= 5 &&
            roleGroups!.every((r) => r.isValid) &&
            roleGroups!.fold<int>(0, (n, r) => n + r.quantity) == studentCount;
  String get period =>
      '${activityDate(startDate, year: startDate.year != endDate.year)} – ${activityDate(endDate)}';
  bool get isValid =>
      RegExp(r'^[A-Za-z0-9_-]{1,100}$').hasMatch(id) &&
      title.trim().isNotEmpty &&
      title.length <= 120 &&
      description.trim().isNotEmpty &&
      description.length <= 2000 &&
      studentCount >= 1 &&
      studentCount <= 100 &&
      allocationValid &&
      (hasCustomSchedule
          ? roleGroups != null &&
                hoursPerWeek >= 1 &&
                hoursPerWeek <= 168 &&
                !endDate.isBefore(activityDay(startDate)) &&
                endDate.year <= 2100
          : kind.hours.contains(hoursPerWeek)) &&
      ['Daring', 'Luring', 'Hybrid'].contains(workMode) &&
      startDate.year >= 2020 &&
      startDate.year <= 2100;
  Map<String, dynamic> get content => {
    'schemaVersion': hasCustomSchedule
        ? 3
        : roleGroups == null
        ? 1
        : 2,
    'type': kind.id,
    'title': title.trim(),
    'description': description.trim(),
    'studentCount': studentCount,
    if (roleGroups == null)
      'roleIds': roles.map((r) => r.id).toList()
    else
      'roles': roleGroups!.map((r) => r.content).toList(),
    'startDate': activityDay(startDate),
    'endDate': endDate,
    'hoursPerWeek': hoursPerWeek,
    'workMode': workMode,
  };
}

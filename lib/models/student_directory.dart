import 'lecturer_activity.dart';
import 'lecturer_candidate_preview.dart' show roleSkills;
import 'lecturer_role_catalog.dart';
import 'student_profile.dart' show programStudies;

class StudentDirectoryEntry {
  const StudentDirectoryEntry({
    required this.uid,
    required this.fullName,
    required this.programStudyId,
    required this.skillIds,
    required this.experience,
    required this.active,
    required this.activityTypes,
    required this.startDate,
    required this.endDate,
    required this.hoursPerWeek,
    required this.workModes,
  });
  final String uid, fullName, programStudyId, experience;
  final bool active;
  final List<String> skillIds, activityTypes, workModes;
  final DateTime startDate, endDate;
  final int hoursPerWeek;
  static const fields = {
    'schemaVersion',
    'fullName',
    'programStudyId',
    'skillIds',
    'experience',
    'active',
    'activityTypes',
    'startDate',
    'endDate',
    'hoursPerWeek',
    'workModes',
  };
  bool get isValid =>
      uid.isNotEmpty &&
      !uid.contains('/') &&
      fullName.trim().isNotEmpty &&
      fullName.length <= 100 &&
      programStudies.containsKey(programStudyId) &&
      experience.length <= 2000 &&
      skillIds.isNotEmpty &&
      skillIds.length <= 6 &&
      skillIds.toSet().length == skillIds.length &&
      skillIds.every(lecturerSkills.containsKey) &&
      activityTypes.isNotEmpty &&
      activityTypes.toSet().length == activityTypes.length &&
      activityTypes.every((v) => ['scientific', 'community'].contains(v)) &&
      hoursPerWeek >= 1 &&
      hoursPerWeek <= 168 &&
      startDate == activityDay(startDate) &&
      endDate == activityDay(endDate) &&
      startDate.year >= 2020 &&
      endDate.year <= 2100 &&
      !endDate.isBefore(startDate) &&
      workModes.isNotEmpty &&
      workModes.toSet().length == workModes.length &&
      workModes.every((v) => ['Daring', 'Luring', 'Hybrid'].contains(v));
  List<int> matchingRoleIndices(LecturerActivity activity) {
    if (!isValid ||
        !active ||
        !activity.isValid ||
        !activityTypes.contains(activity.kind.id) ||
        hoursPerWeek < activity.hoursPerWeek ||
        !workModes.contains(activity.workMode) ||
        startDate.isAfter(activityDay(activity.startDate)) ||
        endDate.isBefore(activity.endDate)) {
      return [];
    }
    return [
      for (var i = 0; i < activity.roles.length; i++)
        if (roleSkills(activity.roles[i]).any(skillIds.contains)) i,
    ];
  }

  Map<String, dynamic> toJson() {
    if (!isValid) throw const FormatException('Lengkapi kesiapan kegiatanmu.');
    return {
      'schemaVersion': 1,
      'fullName': fullName.trim(),
      'programStudyId': programStudyId,
      'skillIds': List<String>.of(skillIds),
      'experience': experience.trim(),
      'active': active,
      'activityTypes': List<String>.of(activityTypes),
      'startDate': startDate,
      'endDate': endDate,
      'hoursPerWeek': hoursPerWeek,
      'workModes': List<String>.of(workModes),
    };
  }

  Map<String, dynamic> toDatabaseRow() => {
    'full_name': fullName.trim(),
    'program_study_id': programStudyId,
    'skill_ids': List<String>.of(skillIds),
    'experience': experience.trim(),
    'active': active,
    'activity_types': List<String>.of(activityTypes),
    'start_date': _dateOnly(startDate),
    'end_date': _dateOnly(endDate),
    'hours_per_week': hoursPerWeek,
    'work_modes': List<String>.of(workModes),
  };

  static StudentDirectoryEntry fromReadinessRow(Map<String, dynamic> row) =>
      _fromDatabaseRow(row, experience: row['experience'] as String? ?? '');

  static StudentDirectoryEntry fromDirectoryRow(Map<String, dynamic> row) =>
      _fromDatabaseRow(row, experience: '');

  static StudentDirectoryEntry _fromDatabaseRow(
    Map<String, dynamic> row, {
    required String experience,
  }) => StudentDirectoryEntry(
    uid: row['user_id'] as String,
    fullName: row['full_name'] as String,
    programStudyId: row['program_study_id'] as String,
    skillIds: List<String>.from(row['skill_ids'] as List),
    experience: experience,
    active: row['active'] as bool,
    activityTypes: List<String>.from(row['activity_types'] as List),
    startDate: activityDay(DateTime.parse(row['start_date'] as String)),
    endDate: activityDay(DateTime.parse(row['end_date'] as String)),
    hoursPerWeek: (row['hours_per_week'] as num).toInt(),
    workModes: List<String>.from(row['work_modes'] as List),
  );

  static String _dateOnly(DateTime value) =>
      activityDay(value).toIso8601String().split('T').first;

  factory StudentDirectoryEntry.fromJson(
    String uid,
    Map<String, dynamic> data,
  ) {
    try {
      if (data['schemaVersion'] != 1 ||
          data.length != fields.length ||
          !fields.containsAll(data.keys)) {
        throw const FormatException('Data kesiapan tidak valid.');
      }
      final value = StudentDirectoryEntry(
        uid: uid,
        fullName: data['fullName'] as String,
        programStudyId: data['programStudyId'] as String,
        skillIds: List<String>.from(data['skillIds'] as List),
        experience: data['experience'] as String,
        active: data['active'] as bool,
        activityTypes: List<String>.from(data['activityTypes'] as List),
        startDate: data['startDate'] as DateTime,
        endDate: data['endDate'] as DateTime,
        hoursPerWeek: data['hoursPerWeek'] as int,
        workModes: List<String>.from(data['workModes'] as List),
      );
      if (!value.isValid) {
        throw const FormatException('Data kesiapan tidak valid.');
      }
      return value;
    } on TypeError {
      throw const FormatException('Data kesiapan tidak valid.');
    }
  }
  StudentDirectoryEntry withActive(bool value) => StudentDirectoryEntry(
    uid: uid,
    fullName: fullName,
    programStudyId: programStudyId,
    skillIds: skillIds,
    experience: experience,
    active: value,
    activityTypes: activityTypes,
    startDate: startDate,
    endDate: endDate,
    hoursPerWeek: hoursPerWeek,
    workModes: workModes,
  );
}

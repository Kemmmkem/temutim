import 'lecturer_activity.dart';

enum FacultyDecision {
  pending,
  accepted,
  rejected;

  static FacultyDecision parse(String value) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    throw const FormatException('Status undangan tidak valid.');
  }
}

String facultyInvitationId(
  String lecturerUid,
  String activityId,
  String studentUid,
) {
  final parts = [lecturerUid, activityId, studentUid];
  if (parts.any((v) => v.isEmpty || v.contains('/') || v.length > 128)) {
    throw ArgumentError('Identitas undangan tidak valid.');
  }
  return parts.map((v) => '${v.length}:$v').join();
}

class FacultyInvitation {
  const FacultyInvitation({
    required this.id,
    required this.lecturerUid,
    required this.studentUid,
    required this.lecturerName,
    required this.studentName,
    required this.activity,
    required this.roleIndex,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });
  final String id, lecturerUid, studentUid, lecturerName, studentName, message;
  final LecturerActivity activity;
  final int roleIndex;
  final FacultyDecision status;
  final DateTime createdAt, updatedAt;
  ActivityRole get role => activity.roles[roleIndex];
  bool get isValid =>
      id == facultyInvitationId(lecturerUid, activity.id, studentUid) &&
      lecturerUid != studentUid &&
      activity.isValid &&
      activity.revision >= 1 &&
      roleIndex >= 0 &&
      roleIndex < activity.roles.length &&
      message.trim().isNotEmpty &&
      message.runes.length <= 1000 &&
      lecturerName.trim().isNotEmpty &&
      lecturerName.length <= 100 &&
      studentName.trim().isNotEmpty &&
      studentName.length <= 100 &&
      !updatedAt.isBefore(createdAt);
  Map<String, dynamic> toJson() {
    if (!isValid) throw const FormatException('Data undangan tidak valid.');
    return {
      'schemaVersion': 1,
      'lecturerUid': lecturerUid,
      'studentUid': studentUid,
      'lecturerName': lecturerName,
      'studentName': studentName,
      'activityId': activity.id,
      'activityRevision': activity.revision,
      'roleIndex': roleIndex,
      'message': message,
      'activitySnapshot': {
        ...activity.content,
        'revision': activity.revision,
        'createdAt': activity.createdAt,
        'updatedAt': activity.updatedAt,
      },
      'status': status.name,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  factory FacultyInvitation.fromJson(String id, Map<String, dynamic> d) {
    try {
      if (d['schemaVersion'] != 1) {
        throw const FormatException('Versi undangan tidak valid.');
      }
      final a = Map<String, dynamic>.from(d['activitySnapshot'] as Map);
      final activity = LecturerActivity(
        id: d['activityId'] as String,
        kind: ActivityKind.parse(a['type'] as String),
        title: a['title'] as String,
        description: a['description'] as String,
        studentCount: a['studentCount'] as int,
        startDate: a['startDate'] as DateTime,
        endDate: a['schemaVersion'] == 3 ? a['endDate'] as DateTime : null,
        hoursPerWeek: a['hoursPerWeek'] as int,
        workMode: a['workMode'] as String,
        revision: a['revision'] as int,
        createdAt: a['createdAt'] as DateTime?,
        updatedAt: a['updatedAt'] as DateTime?,
        roleGroups: a['roles'] == null
            ? null
            : (a['roles'] as List)
                  .asMap()
                  .entries
                  .map(
                    (e) => ActivityRole.fromMap(
                      Map<String, dynamic>.from(e.value as Map),
                      e.key,
                    ),
                  )
                  .toList(),
      );
      if (activity.revision != d['activityRevision'] ||
          a['endDate'] != activity.endDate) {
        throw const FormatException('Snapshot undangan tidak sesuai.');
      }
      final value = FacultyInvitation(
        id: id,
        lecturerUid: d['lecturerUid'] as String,
        studentUid: d['studentUid'] as String,
        lecturerName: d['lecturerName'] as String,
        studentName: d['studentName'] as String,
        activity: activity,
        roleIndex: d['roleIndex'] as int,
        message: d['message'] as String,
        status: FacultyDecision.parse(d['status'] as String),
        createdAt: d['createdAt'] as DateTime,
        updatedAt: d['updatedAt'] as DateTime,
      );
      if (!value.isValid) {
        throw const FormatException('Data undangan tidak valid.');
      }
      return value;
    } on TypeError {
      throw const FormatException('Data undangan tidak valid.');
    } on StateError {
      throw const FormatException('Data undangan tidak valid.');
    } on ArgumentError {
      throw const FormatException('Data undangan tidak valid.');
    }
  }
}

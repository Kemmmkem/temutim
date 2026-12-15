import 'package:flutter/foundation.dart';

import '../models/lecturer_activity.dart';

class ActivityProblem implements Exception {
  const ActivityProblem(this.message);
  final String message;
}

abstract class LecturerActivityRepository {
  String newId();
  Future<List<LecturerActivity>> load(String uid);
  Future<LecturerActivity> save(String uid, LecturerActivity value);
}

abstract interface class RealtimeLecturerActivityRepository
    implements LecturerActivityRepository {
  Stream<List<LecturerActivity>> watch(String uid);
}

class PreviewLecturerActivityRepository implements LecturerActivityRepository {
  final List<LecturerActivity> _rows = [];
  @override
  String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  @override
  Future<List<LecturerActivity>> load(String uid) async =>
      List.unmodifiable(_rows);
  @override
  Future<LecturerActivity> save(String uid, LecturerActivity value) async {
    if (!value.isValid)
      throw const ActivityProblem('Lengkapi detail kegiatan.');
    final index = _rows.indexWhere((row) => row.id == value.id);
    if (index < 0) {
      _rows.add(value);
    } else {
      _rows[index] = value;
    }
    return value;
  }
}

LecturerActivity decodeLecturerActivity(String id, Map<String, dynamic> d) {
  DateTime date(Object? value) {
    if (value is DateTime) return value.toUtc();
    if (value is String) {
      try {
        return DateTime.parse(value).toUtc();
      } on FormatException {
        // Fall through to the common invalid-data error.
      }
    }
    throw const ActivityProblem(
      'Data kegiatan belum dapat dibuka. Hubungi pengelola.',
    );
  }

  final a = LecturerActivity(
    id: id,
    kind: ActivityKind.parse(d['type']),
    title: d['title'],
    description: d['description'],
    studentCount: d['studentCount'],
    startDate: date(d['startDate']),
    endDate: d['schemaVersion'] == 3 ? date(d['endDate']) : null,
    hoursPerWeek: d['hoursPerWeek'],
    workMode: d['workMode'],
    revision: d['revision'],
    createdAt: d['createdAt'] == null ? null : date(d['createdAt']),
    updatedAt: d['updatedAt'] == null ? null : date(d['updatedAt']),
    roleGroups: [2, 3].contains(d['schemaVersion'])
        ? (d['roles'] as List)
              .asMap()
              .entries
              .map(
                (e) => ActivityRole.fromMap(
                  Map<String, dynamic>.from(e.value),
                  e.key,
                ),
              )
              .toList()
        : null,
  );
  if (!a.isValid ||
      ![1, 2, 3].contains(d['schemaVersion']) ||
      a.revision < 1 ||
      (d['schemaVersion'] == 1 &&
          !listEquals(
            d['roleIds'] as List,
            a.roles.map((r) => r.id).toList(),
          )) ||
      date(d['endDate']) != a.endDate) {
    throw const ActivityProblem(
      'Data kegiatan belum dapat dibuka. Hubungi pengelola.',
    );
  }
  return a;
}

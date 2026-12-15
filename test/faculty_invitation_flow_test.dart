import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/faculty_invitation.dart';
import 'package:temutim/models/activity_membership.dart';
import 'package:temutim/services/faculty_invitation_store.dart';
import 'package:temutim/widgets/faculty_invitation_list.dart';

import 'student_directory_test.dart' show need;

class MemoryFacultyStore implements FacultyInvitationStore {
  FacultyInvitation row = FacultyInvitation(
    id: facultyInvitationId('lecturer', 'activity', 'student'),
    lecturerUid: 'lecturer',
    studentUid: 'student',
    lecturerName: 'Dosen Nyata',
    studentName: 'Nadia',
    activity: need(),
    roleIndex: 0,
    message: 'Ayo bergabung',
    status: FacultyDecision.pending,
    createdAt: DateTime.utc(2026, 10, 1),
    updatedAt: DateTime.utc(2026, 10, 1),
  );
  final changes = StreamController<List<FacultyInvitation>>.broadcast();
  Completer<void>? decisionWait;
  bool fail = false;
  int decisions = 0;
  Stream<List<FacultyInvitation>> watch() async* {
    yield [row];
    yield* changes.stream;
  }

  @override
  Stream<List<FacultyInvitation>> watchIncoming(
    String uid, {
    int limit = 100,
  }) => watch();
  @override
  Stream<List<FacultyInvitation>> watchSent(String uid, {int limit = 100}) =>
      watch();
  @override
  Stream<List<ActivityMembership>> watchMemberships(
    String lecturerUid,
    String activityId,
  ) => Stream.value([]);
  @override
  Future<FacultyInvitation> send({
    required String lecturerUid,
    required String studentUid,
    required String activityId,
    required int expectedRevision,
    required int roleIndex,
    required String message,
  }) async => row;
  @override
  Future<FacultyInvitation> decide({
    required String invitationId,
    required String studentUid,
    required FacultyDecision decision,
  }) async {
    decisions++;
    if (decisionWait != null) await decisionWait!.future;
    if (fail) {
      throw const FacultyInvitationProblem(
        'Posisi untuk peran ini sudah penuh.',
      );
    }
    row = FacultyInvitation(
      id: row.id,
      lecturerUid: row.lecturerUid,
      studentUid: row.studentUid,
      lecturerName: row.lecturerName,
      studentName: row.studentName,
      activity: row.activity,
      roleIndex: row.roleIndex,
      message: row.message,
      status: decision,
      createdAt: row.createdAt,
      updatedAt: DateTime.utc(2026, 10, 2),
    );
    changes.add([row]);
    return row;
  }
}

void main() {
  testWidgets(
    'Real incoming decision waits for server acknowledgement and shows full position failure',
    (t) async {
      final store = MemoryFacultyStore()..decisionWait = Completer<void>();
      addTearDown(store.changes.close);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: FacultyInvitationList(
                uid: 'student',
                lecturer: false,
                store: store,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Dosen Nyata'), findsOneWidget);
      expect(find.text('Kajian'), findsOneWidget);
      expect(find.text('Penelitian'), findsOneWidget);
      expect(find.text(store.row.activity.period), findsOneWidget);
      expect(find.text('6 jam/minggu · Daring'), findsOneWidget);
      expect(store.decisions, 0);
      await t.ensureVisible(find.text('Terima'));
      await t.tap(find.text('Terima'));
      await t.pump();
      expect(find.text('Lihat kegiatan'), findsNothing);
      expect(store.decisions, 1);
      store.fail = true;
      store.decisionWait!.complete();
      await t.pumpAndSettle();
      expect(find.text('Posisi untuk peran ini sudah penuh.'), findsOneWidget);
      expect(find.text('Lihat kegiatan'), findsNothing);
      store.fail = false;
      store.decisionWait = null;
      await t.tap(find.text('Terima'));
      await t.pumpAndSettle();
      expect(find.text('Lihat kegiatan'), findsOneWidget);
    },
  );
}

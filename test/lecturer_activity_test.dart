import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';
import 'package:temutim/services/lecturer_activity_repository.dart';
import 'package:temutim/services/lecturer_activities.dart';

LecturerActivity sampleActivity({
  String id = 'activity-one',
  ActivityKind kind = ActivityKind.scientific,
}) => LecturerActivity(
  id: id,
  kind: kind,
  title: 'Kajian pembelajaran digital',
  description: 'Menyiapkan kajian literatur bersama mahasiswa.',
  studentCount: 2,
  startDate: DateTime.utc(2026, 11, 2),
  hoursPerWeek: kind.hours.first,
  workMode: 'Daring',
);

class MemoryActivities implements LecturerActivityRepository {
  final items = <String, List<LecturerActivity>>{};
  int writes = 0, ids = 0;
  bool fail = false, failLoad = false;
  Completer<LecturerActivity>? pending;
  Completer<List<LecturerActivity>>? pendingLoad;
  @override
  String newId() => 'activity-${++ids}';
  @override
  Future<List<LecturerActivity>> load(String uid) async {
    if (failLoad) {
      throw const ActivityProblem('Daftar belum dimuat. Coba lagi.');
    }
    return pendingLoad?.future ?? items[uid] ?? [];
  }

  @override
  Future<LecturerActivity> save(String uid, LecturerActivity value) async {
    writes++;
    if (fail) throw const ActivityProblem('Belum tersimpan. Coba lagi.');
    final saved = pending == null ? value : await pending!.future;
    items[uid] = [...?(items[uid]?.where((a) => a.id != saved.id)), saved];
    return saved;
  }
}

void main() {
  test(
    'Save after failed load preserves incomplete totals and retry affordance',
    () async {
      final repo = MemoryActivities()..failLoad = true;
      final c = LecturerActivities(uid: 'owner', repository: repo);
      await c.load();
      expect(c.loaded, false);
      await c.save(sampleActivity());
      expect(c.items.length, 1);
      expect(c.loaded, false);
      expect(c.error, isNotNull);
      repo.failLoad = false;
      await c.load(refresh: true);
      expect(c.loaded, true);
      expect(c.error, isNull);
      c.dispose();
    },
  );
  test('Activity contract derives exact roles, durations and date presets', () {
    final a = sampleActivity();
    expect(a.isValid, true);
    expect(a.endDate, DateTime.utc(2026, 12, 14));
    expect(a.roles.map((r) => r.title), ['Riset literatur', 'Penulisan']);
    expect(
      sampleActivity(kind: ActivityKind.community).endDate,
      DateTime.utc(2026, 11, 30),
    );
    expect(
      activityDatePresets(DateTime(2026, 10, 16)).first,
      DateTime.utc(2026, 11, 2),
    );
    expect(
      LecturerActivity(
        id: 'x',
        kind: a.kind,
        title: ' ',
        description: 'D',
        studentCount: 1,
        startDate: a.startDate,
        hoursPerWeek: 99,
        workMode: 'Other',
      ).isValid,
      false,
    );
  });
  test('Home changes only after ACK; retries retain one activity id', () async {
    final repo = MemoryActivities(),
        c = LecturerActivities(uid: 'owner', repository: MemoryActivities());
    c.dispose();
    final controller = LecturerActivities(uid: 'owner', repository: repo);
    await controller.load();
    final a = sampleActivity(id: controller.newId());
    repo.pending = Completer<LecturerActivity>();
    final save = controller.save(a);
    await Future<void>.delayed(Duration.zero);
    expect(controller.saving, true);
    expect(controller.items, isEmpty);
    repo.pending!.complete(a);
    await save;
    expect(controller.items.single.id, a.id);
    repo.pending = null;
    await controller.save(a);
    expect(controller.items.length, 1);
    expect(repo.items['owner']!.length, 1);
    controller.dispose();
  });
  test(
    'Save failure preserves previous state and another UID stays empty',
    () async {
      final repo = MemoryActivities()..fail = true;
      final c = LecturerActivities(uid: 'alice', repository: repo);
      await expectLater(
        c.save(sampleActivity()),
        throwsA(isA<ActivityProblem>()),
      );
      expect(c.items, isEmpty);
      repo.fail = false;
      await c.save(sampleActivity());
      final other = LecturerActivities(uid: 'bob', repository: repo);
      await other.load();
      expect(other.items, isEmpty);
      c.dispose();
      other.dispose();
    },
  );
  test('Disposed controller ignores late load result', () async {
    final repo = MemoryActivities()
      ..pendingLoad = Completer<List<LecturerActivity>>();
    final c = LecturerActivities(uid: 'alice', repository: repo);
    final load = c.load();
    c.dispose();
    repo.pendingLoad!.complete([sampleActivity()]);
    await load;
    expect(c.items, isEmpty);
  });
}

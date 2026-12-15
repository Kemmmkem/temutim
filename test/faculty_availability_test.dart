import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_directory.dart';
import 'package:temutim/services/student_directory_repository.dart';
import 'package:temutim/screens/faculty_availability_page.dart';

import 'profile_test.dart' show profileUser;
import 'student_home_test.dart' show completeProfile;
import 'student_directory_test.dart' show ready;

class MemoryDirectory implements StudentDirectoryRepository {
  StudentDirectoryEntry? value;
  int writes = 0;
  bool fail = false;
  @override
  Future<StudentDirectoryEntry?> loadOwn(String uid) async => value;
  @override
  Future<void> publish(StudentDirectoryEntry entry) async {
    if (fail) throw const DirectoryProblem('Belum tersimpan.');
    value = entry;
    writes++;
  }

  @override
  Future<void> setActive(String uid, bool active) async {
    if (fail) throw const DirectoryProblem('Belum tersimpan.');
    value = value?.withActive(active);
    writes++;
  }

  @override
  Stream<DirectoryPage> watchEligible({int limit = 20}) async* {
    yield await findEligible();
  }

  @override
  Future<DirectoryPage> findEligible({String? cursor}) async => DirectoryPage(
    entries: value == null ? [] : [value!],
    nextCursor: null,
    hasMore: false,
  );
}

void main() {
  testWidgets(
    'Existing local availability never publishes a directory profile automatically',
    (t) async {
      final repository = MemoryDirectory();
      await t.pumpWidget(
        MaterialApp(
          home: FacultyAvailabilityPage(
            user: profileUser,
            profile: completeProfile,
            repository: repository,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(repository.writes, 0);
      expect(t.widget<Switch>(find.byType(Switch)).value, false);
      expect(
        find.text('NIM, email, dan file portofolio tidak dibagikan.'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'Opt-out waits for persistence and failed save retains the form',
    (t) async {
      final repository = MemoryDirectory()
        ..value = ready()
        ..fail = true;
      await t.pumpWidget(
        MaterialApp(
          home: FacultyAvailabilityPage(
            user: profileUser,
            profile: completeProfile,
            repository: repository,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      await t.tap(find.text('Simpan kesiapan'));
      await t.pumpAndSettle();
      expect(find.text('Belum tersimpan.'), findsOneWidget);
      expect(repository.value!.active, true);
      expect(t.widget<Switch>(find.byType(Switch)).value, false);
      expect(repository.writes, 0);
    },
  );
}

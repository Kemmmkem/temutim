import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/lecturer_recommendations_page.dart';

import 'faculty_availability_test.dart' show MemoryDirectory;
import 'student_directory_test.dart' show ready, need;

import 'package:temutim/services/student_directory_repository.dart';

class LiveDirectory extends MemoryDirectory {
  final changes = StreamController<DirectoryPage>.broadcast();
  @override
  Stream<DirectoryPage> watchEligible({int limit = 20}) async* {
    yield await findEligible();
    yield* changes.stream;
  }
}

void main() {
  testWidgets(
    'Opt-out removes an already loaded candidate and hides open detail',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final directory = LiveDirectory()..value = ready();
      addTearDown(directory.changes.close);
      await t.pumpWidget(
        MaterialApp(
          home: LecturerRecommendationsPage(
            activity: need(),
            lecturerUid: 'lecturer',
            directory: directory,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Nadia'), findsOneWidget);
      await t.ensureVisible(find.text('Tinjau kandidat'));
      await t.tap(find.text('Tinjau kandidat'));
      await t.pumpAndSettle();
      expect(find.text('Nadia'), findsOneWidget);
      directory.changes.add(
        const DirectoryPage(entries: [], nextCursor: null, hasMore: false),
      );
      await t.pumpAndSettle();
      expect(find.text('Nadia'), findsNothing);
      expect(find.text('Tinjau kandidat'), findsNothing);
    },
  );
  testWidgets(
    'Authenticated lecturer recommendations use only shared real readiness',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          home: LecturerRecommendationsPage(
            activity: need(),
            lecturerUid: 'lecturer',
            directory: MemoryDirectory()..value = ready(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.text('Data mahasiswa contoh · bukan pengguna asli.'),
        findsNothing,
      );
      expect(find.text('Nadia'), findsOneWidget);
      expect(
        find.text('Mahasiswa yang mengizinkan profil tampil.'),
        findsOneWidget,
      );
    },
  );
}

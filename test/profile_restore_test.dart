import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/screens/my_profile_page.dart';
import 'package:temutim/screens/student_area.dart';

import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, profileUser;
import 'student_home_test.dart' show completeProfile;

class RecoveringProfiles extends MemoryProfiles {
  int loads = 0;
  @override
  Future<StudentProfile?> load(String uid) async {
    if (++loads == 1) throw StateError('Initial read temporarily unavailable');
    return value;
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
  });
  for (final hasDraft in [false, true]) {
    testWidgets(
      'A recovered saved profile opens ${hasDraft ? 'the retained draft' : 'Home'} without another write',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = RecoveringProfiles()..value = completeProfile;
        final drafts = MemoryDrafts()
          ..value = hasDraft
              ? const StudentProfile(
                  fullName: '',
                  nim: '',
                  experience: 'Local draft',
                  draftFields: ['experience'],
                )
              : null;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'Manrope'),
            home: StudentAreaPage(
              preview: true,
              user: profileUser,
              repository: repo,
              drafts: drafts,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.loads, 2);
        expect(repo.saves, 0);
        if (hasDraft) {
          expect(find.text('Edit profil'), findsOneWidget);
          await tester.tap(find.byTooltip('Kembali ke profil'));
          await tester.pumpAndSettle();
        } else {
          expect(find.text('Mulai dari lombanya.'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('nav-Profil')));
          await tester.pumpAndSettle();
        }
        expect(find.byType(MyProfilePage), findsOneWidget);
        expect(find.text('Local draft'), findsNothing);
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/screens/student_home.dart';
import 'package:temutim/services/team_repository.dart';

import 'candidate_detail_test.dart' show detailNeed;
import 'student_home_test.dart' show completeProfile;
import 'team_need_test.dart' show MemoryTeams;

void main() {
  testWidgets(
    'Candidate invitation route retains signed-in workspace when opening competition preparation',
    (tester) async {
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: StudentHomePage(
            profile: completeProfile,
            onProfile: () {},
            teams: teams,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav-Tim')));
      await tester.pumpAndSettle();
      expect(find.byType(MyTeamsPage), findsOneWidget);
      await tester.ensureVisible(find.text('Cari anggota'));
      await tester.tap(find.text('Cari anggota'));
      await tester.pumpAndSettle();
      final candidate = find.byKey(
        const ValueKey('candidate-profile-Business-Ardi'),
      );
      await tester.ensureVisible(candidate);
      await tester.tap(candidate);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('candidate-invite-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kembali ke profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat undangan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('invitation-tab-Masuk')));
      await tester.pumpAndSettle();
      final competition = find.text('Lihat detail lomba');
      await tester.ensureVisible(competition);
      await tester.tap(competition);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cari tim'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('team-name')),
        'Tim Lintas Halaman',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('team-save')));
      await tester.pumpAndSettle();
      expect(
        find.text('Masuk terlebih dahulu untuk menyimpan kebutuhan tim.'),
        findsNothing,
      );
      expect(repository.saves, 1);
      expect(find.text('Lihat rekomendasi'), findsOneWidget);
    },
  );
}

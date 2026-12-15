import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/preview_invitations.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/screens/invitations_page.dart';

void main() {
  testWidgets('Invitation inbox, sent and faculty visual previews', (
    tester,
  ) async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final session = InvitationPreviewSession();
    addTearDown(session.dispose);
    session.send(
      candidateExamples['Business']!.first,
      TeamNeed(
        competitionId: 'Business',
        name: 'Tim Nusantara',
        role: 'Riset & analisis',
        additionalMembers: 2,
        skills: ['Analisis bisnis', 'Pitching'],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: RepaintBoundary(
          key: const ValueKey('invitations-preview'),
          child: InvitationsPage(session: session),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final asset in [
        'detail-back',
        'detail-close',
        'invitation-info',
        'invitation-clock',
        'profile-house',
        'profile-trophy',
        'profile-users',
        'profile-userround',
      ]) {
        await precacheImage(
          AssetImage('assets/temutim/$asset.png'),
          tester.element(find.byKey(const ValueKey('invitations-preview'))),
        );
      }
    });
    await tester.pumpAndSettle();
    for (final tab in ['Masuk', 'Terkirim', 'Dosen']) {
      await tester.tap(find.byKey(ValueKey('invitation-tab-$tab')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(const ValueKey('invitations-preview')),
        matchesGoldenFile('previews/invitations-${tab.toLowerCase()}.png'),
      );
    }
  });
}

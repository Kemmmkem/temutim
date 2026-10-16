import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';

import 'profile_test.dart' show MemoryProfiles, MemoryDrafts, openProfile;

class DelayedProfiles extends MemoryProfiles {
  final response = Completer<StudentProfile?>();
  @override
  Future<StudentProfile?> load(String uid) => response.future;
}

Future<void> chooseProgramme(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('profile-program')));
  await tester.pumpAndSettle();
  expect(find.text('PGPAUD'), findsOneWidget);
  await tester.tap(find.text('PGPAUD'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
  });
  testWidgets(
    'A failed load still allows programme, skill, interest and experience editing',
    (tester) async {
      final repo = MemoryProfiles()..loadFailure = true;
      final drafts = MemoryDrafts();
      await openProfile(tester, repo, drafts: drafts);
      await chooseProgramme(tester);
      await tester.tap(find.text('Desain'));
      await tester.pump();
      await tester.drag(
        find.byKey(const ValueKey('profile-scroll')),
        const Offset(0, -320),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hackathon'));
      await tester.pump();
      final experience = find.byKey(const ValueKey('profile-experience'));
      await tester.ensureVisible(experience);
      expect(tester.widget<TextField>(experience).enabled, isTrue);
      await tester.enterText(experience, 'Kontribusi desain');
      await tester.pump(const Duration(milliseconds: 400));
      expect(drafts.value!.programStudyId, 'pgpaud');
      expect(drafts.value!.skillIds, ['desain']);
      expect(drafts.value!.interestIds, ['hackathon']);
      expect(drafts.value!.experience, 'Kontribusi desain');
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
            .onPressed,
        isNotNull,
      );
    },
  );
  testWidgets(
    'Retry keeps offline choices and retains untouched server experience and portfolio',
    (tester) async {
      final repo = MemoryProfiles()..loadFailure = true;
      await openProfile(tester, repo);
      await chooseProgramme(tester);
      await tester.tap(find.text('Pitching'));
      await tester.pump();
      await tester.drag(
        find.byKey(const ValueKey('profile-scroll')),
        const Offset(0, -230),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hackathon'));
      await tester.pump();
      repo
        ..loadFailure = false
        ..value = const StudentProfile(
          fullName: 'Nadia Putri',
          nim: '2301847',
          programStudyId: 'pgsd',
          skillIds: ['riset'],
          interestIds: ['karya-ilmiah'],
          experience: 'Pengalaman tersimpan',
          portfolio: {
            'name': 'lama.pdf',
            'path': 'portfolios/profile-test/abc',
            'size': 100,
            'contentType': 'application/pdf',
          },
        );
      await tester.tap(find.text('Muat ulang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(repo.submitted!.programStudyId, 'pgpaud');
      expect(repo.submitted!.skillIds, ['pitching']);
      expect(repo.submitted!.interestIds, ['hackathon']);
      expect(repo.submitted!.experience, 'Pengalaman tersimpan');
      expect(repo.submitted!.portfolio?['name'], 'lama.pdf');
    },
  );
  testWidgets(
    'Late initial loading cannot replace a choice made while waiting',
    (tester) async {
      final repo = DelayedProfiles();
      await openProfile(tester, repo);
      await chooseProgramme(tester);
      repo.response.complete(
        const StudentProfile(
          fullName: 'Nadia Putri',
          nim: '2301847',
          programStudyId: 'pgsd',
          skillIds: ['riset'],
          interestIds: ['karya-ilmiah'],
          experience: 'Dari server',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PGPAUD'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(repo.submitted!.experience, 'Dari server');
      expect(repo.submitted!.skillIds, ['riset']);
    },
  );
}

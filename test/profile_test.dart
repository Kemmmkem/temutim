import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/profile_page.dart';
import 'package:temutim/services/profile_repository.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/services/account_service.dart';

const profileUser = AccountUser(
  uid: 'profile-test',
  email: 'nadia@upi.edu',
  name: 'Nadia Putri',
  emailVerified: true,
  isLecturer: false,
);

class MemoryProfiles implements ProfileRepository {
  StudentProfile? value;
  StudentProfile? submitted;
  Completer<void>? pending;
  bool fail = false;
  bool loadFailure = false;
  int saves = 0;
  @override
  Future<StudentProfile?> load(String uid) async {
    if (loadFailure) throw const ProfileProblem('Offline');
    return value;
  }

  @override
  Future<StudentProfile> save(
    AccountUser user,
    StudentProfile data,
    PortfolioSelection? file,
    PortfolioSelection? certificateFile,
  ) async {
    saves++;
    submitted = data;
    if (pending != null) await pending!.future;
    if (fail) throw const ProfileProblem('Simpan belum berhasil. Coba lagi.');
    value = data;
    return data;
  }
}

class MemoryDrafts implements ProfileDraftStore {
  StudentProfile? value;
  Completer<void>? pendingClear;
  @override
  Future<StudentProfile?> load(String uid) async => value;
  @override
  Future<void> save(String uid, StudentProfile data) async {
    value = data;
  }

  @override
  Future<void> clear(String uid) async {
    if (pendingClear != null) await pendingClear!.future;
    value = null;
  }
}

Future<void> openProfile(
  WidgetTester tester,
  MemoryProfiles repo, {
  MemoryDrafts? drafts,
  String initialNim = '2301847',
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Manrope'),
      home: ProfilePage(
        user: profileUser,
        repository: repo,
        drafts: drafts ?? MemoryDrafts(),
        initialNim: initialNim,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/temutim/manrope.ttf'));
    await font.load();
  });
  testWidgets('Save remains busy until the older draft has been cleared', (
    tester,
  ) async {
    final drafts = MemoryDrafts()
      ..pendingClear = Completer<void>()
      ..value = const StudentProfile(
        fullName: 'Nadia Putri',
        nim: '2301847',
        programStudyId: 'pgsd',
        skillIds: ['riset'],
        interestIds: ['hackathon'],
      );
    await openProfile(tester, MemoryProfiles(), drafts: drafts);
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
          .onPressed,
      isNull,
    );
    drafts.pendingClear!.complete();
    await tester.pumpAndSettle();
    expect(drafts.value, isNull);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('Large text and an open keyboard keep the form and save usable', (
    tester,
  ) async {
    await openProfile(tester, MemoryProfiles());
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Manrope'),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 700),
            textScaler: TextScaler.linear(1.6),
            viewInsets: EdgeInsets.only(bottom: 260),
          ),
          child: ProfilePage(
            user: profileUser,
            initialNim: '2301847',
            repository: MemoryProfiles(),
            drafts: MemoryDrafts(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('profile-scroll')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('profile-save')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-navigation')), findsNothing);
  });
  testWidgets('A retained draft is not replaced by the older server profile', (
    tester,
  ) async {
    final drafts = MemoryDrafts()
      ..value = const StudentProfile(
        fullName: 'Nadia Putri',
        nim: '2301847',
        programStudyId: 'pgpaud',
        skillIds: ['desain'],
        interestIds: ['hackathon'],
        experience: 'Draf terbaru',
      );
    final repo = MemoryProfiles()
      ..value = const StudentProfile(
        fullName: 'Nadia Putri',
        nim: '2301847',
        programStudyId: 'pgsd',
        skillIds: ['riset'],
        interestIds: ['karya-ilmiah'],
      );
    await openProfile(tester, repo, drafts: drafts);
    expect(find.text('PGPAUD'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-save')));
    await tester.pumpAndSettle();
    expect(repo.submitted!.experience, 'Draf terbaru');
    expect(drafts.value, isNull);
  });
  testWidgets(
    'A failed initial load allows a complete draft to attempt saving, with real acknowledgement',
    (tester) async {
      final drafts = MemoryDrafts()
        ..value = const StudentProfile(
          fullName: 'Nadia Putri',
          nim: '2301847',
          programStudyId: 'pgsd',
          skillIds: ['riset'],
          interestIds: ['hackathon'],
        );
      final repo = MemoryProfiles()
        ..loadFailure = true
        ..fail = true;
      await openProfile(tester, repo, drafts: drafts);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
            .onPressed,
        isNotNull,
      );
      expect(find.text('Muat ulang'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(repo.saves, 1);
      expect(find.text('Profil berhasil disimpan.'), findsNothing);
      expect(drafts.value, isNotNull);
      repo.fail = false;
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(find.text('Profil berhasil disimpan.'), findsOneWidget);
      expect(find.text('Muat ulang'), findsNothing);
      expect(drafts.value, isNull);
    },
  );
  testWidgets(
    'Missing NIM explains the disabled save and identity editing enables it',
    (tester) async {
      final drafts = MemoryDrafts()
        ..value = const StudentProfile(
          fullName: 'Nadia Putri',
          nim: '',
          programStudyId: 'pgsd',
          skillIds: ['riset'],
          interestIds: ['hackathon'],
        );
      final repo = MemoryProfiles();
      await openProfile(tester, repo, drafts: drafts, initialNim: '');
      final save = find.byKey(const ValueKey('profile-save'));
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(
        find.text('Lengkapi NIM: ketuk kartu namamu di atas.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ketuk untuk melengkapi NIM'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'NIM'),
        '2301847',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repo.submitted!.nim, '2301847');
    },
  );
  test('Required fields and unknown choices cannot be saved', () {
    expect(
      const StudentProfile(fullName: 'Nadia', nim: '2301847').isComplete,
      isFalse,
    );
    expect(
      const StudentProfile(
        fullName: 'Nadia',
        nim: '2301847',
        programStudyId: 'bisnis-digital',
        skillIds: ['riset'],
        interestIds: ['business-case'],
      ).isComplete,
      isTrue,
    );
    expect(
      const StudentProfile(
        fullName: 'Nadia',
        nim: '2301847',
        programStudyId: 'unknown',
        skillIds: ['riset'],
        interestIds: ['business-case'],
      ).isComplete,
      isFalse,
    );
  });
  test(
    'File validator rejects disguised formats and files larger than 10 MB',
    () {
      expect(
        () => PortfolioSelection.checked(
          'test.pdf',
          Uint8List.fromList([1, 2, 3]),
        ),
        throwsA(isA<ProfileProblem>()),
      );
      expect(
        () => PortfolioSelection.checked('large.png', Uint8List(10485761)),
        throwsA(isA<ProfileProblem>()),
      );
      final pdf = PortfolioSelection.checked(
        'hasil.pdf',
        Uint8List.fromList([37, 80, 68, 70, 45, 49]),
      );
      expect(pdf.contentType, 'application/pdf');
    },
  );
  testWidgets('Profile scroll leaves save and navigation accessible', (
    tester,
  ) async {
    await openProfile(tester, MemoryProfiles());
    final save = find.byKey(const ValueKey('profile-save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('profile-panel'))).dy,
      118,
    );
    final before = tester.getTopLeft(save);
    await tester.drag(
      find.byKey(const ValueKey('profile-scroll')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unggah file'), findsOneWidget);
    expect(tester.getTopLeft(save), before);
    expect(find.text('Profil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Independent choices enable save and failures preserve the form for retry',
    (tester) async {
      final repo = MemoryProfiles()..fail = true;
      await openProfile(tester, repo);
      await tester.tap(find.byKey(const ValueKey('profile-program')));
      await tester.pumpAndSettle();
      for (final prodi in [
        'Bisnis Digital',
        'Kewirausahaan',
        'Desain Produk Industri',
        'PGSD',
        'PGPAUD',
      ]) {
        expect(find.text(prodi), findsOneWidget);
      }
      await tester.tap(find.text('PGPAUD'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pitching'));
      await tester.tap(find.text('Pitching'));
      await tester.ensureVisible(find.text('Riset'));
      await tester.tap(find.text('Riset'));
      await tester.tap(find.text('Riset'));
      await tester.ensureVisible(find.text('Hackathon'));
      await tester.tap(find.text('Hackathon'));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
            .onPressed,
        isNotNull,
      );
      repo.pending = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
            .onPressed,
        isNull,
      );
      repo.pending!.complete();
      await tester.pumpAndSettle();
      expect(repo.saves, 1);
      expect(repo.submitted!.programStudyId, 'pgpaud');
      expect(repo.submitted!.skillIds, ['pitching']);
      expect(repo.submitted!.interestIds, ['hackathon']);
      expect(find.text('Simpan belum berhasil. Coba lagi.'), findsOneWidget);
      expect(find.text('Profil berhasil disimpan.'), findsNothing);
      repo.fail = false;
      repo.pending = null;
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pumpAndSettle();
      expect(find.text('Profil berhasil disimpan.'), findsOneWidget);
    },
  );
  testWidgets('A local draft restores the real identity and choices', (
    tester,
  ) async {
    final drafts = MemoryDrafts()
      ..value = const StudentProfile(
        fullName: 'Nadia Putri',
        nim: '2301847',
        programStudyId: 'pgsd',
        skillIds: ['desain'],
        interestIds: ['karya-ilmiah'],
        experience: 'Penelitian kelas',
      );
    await openProfile(tester, MemoryProfiles(), drafts: drafts);
    expect(find.text('NIM 2301847'), findsOneWidget);
    expect(find.text('PGSD'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('profile-save')))
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('Expanded skills stay flat and stop at six selections', (
    tester,
  ) async {
    const initialSkills = [
      'pitching',
      'analisis-bisnis',
      'desain-ui-ux',
      'pemrograman',
      'riset',
      'analisis-data',
    ];
    final drafts = MemoryDrafts()
      ..value = const StudentProfile(
        fullName: 'Nadia Putri',
        nim: '2301847',
        programStudyId: 'pgsd',
        skillIds: initialSkills,
        interestIds: ['business-case'],
      );
    await openProfile(tester, MemoryProfiles(), drafts: drafts);

    for (final role in ['Hustler', 'Hipster', 'Hacker', 'Hound']) {
      expect(find.text(role), findsNothing);
    }
    expect(find.text('Pilih maksimal 6 · Terpilih 6/6'), findsOneWidget);
    expect(find.text('Pilih maksimal 4 · Terpilih 1/4'), findsOneWidget);
    expect(find.text('AI/ML'), findsOneWidget);
    expect(find.text('PKM'), findsOneWidget);

    await tester.ensureVisible(find.text('AI/ML'));
    await tester.tap(find.text('AI/ML'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(drafts.value!.skillIds, initialSkills);
  });

  testWidgets('Certificate upload appears only after experience is entered', (
    tester,
  ) async {
    await openProfile(tester, MemoryProfiles());

    expect(find.text('Bukti pengalaman · opsional'), findsNothing);
    final experience = find.byKey(const ValueKey('profile-experience'));
    await tester.ensureVisible(experience);
    await tester.enterText(experience, 'Finalis lomba tingkat kampus');
    await tester.pump();

    expect(find.text('Bukti pengalaman · opsional'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-certificate-upload')),
      findsOneWidget,
    );
    expect(
      find.text('Sertifikat harus sesuai dengan pengalaman yang ditulis.'),
      findsOneWidget,
    );
  });

  test('A certificate requires matching experience text', () {
    const base = StudentProfile(
      fullName: 'Nadia Putri',
      nim: '2301847',
      programStudyId: 'pgsd',
      skillIds: ['riset'],
      interestIds: ['karya-ilmiah'],
      certificate: {'name': 'sertifikat.pdf'},
    );
    expect(base.isComplete, isFalse);
    expect(
      const StudentProfile(
        fullName: 'Nadia Putri',
        nim: '2301847',
        programStudyId: 'pgsd',
        skillIds: ['riset'],
        interestIds: ['karya-ilmiah'],
        experience: 'Finalis lomba tingkat kampus',
        certificate: {'name': 'sertifikat.pdf'},
      ).isComplete,
      isTrue,
    );
  });
}

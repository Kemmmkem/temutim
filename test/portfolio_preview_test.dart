import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/portfolio_reader.dart';
import 'package:temutim/widgets/portfolio_preview.dart';

import 'profile_test.dart' show profileUser;

class MemoryPortfolio implements PortfolioReader {
  final pending = Completer<Uint8List>();
  int calls = 0;
  @override
  Future<Uint8List> read(AccountUser user, Map<String, dynamic> metadata) {
    calls++;
    return pending.future;
  }
}

final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a2ioAAAAASUVORK5CYII=',
);
Map<String, dynamic> attachment() => {
  'path': 'portfolios/profile-test/${'a' * 32}',
  'name': 'Riset.png',
  'size': png.length,
  'contentType': 'image/png',
};
void main() {
  test('Private attachment path and content validation rejects mismatches', () {
    final valid = PortfolioAttachment.parse(profileUser.uid, attachment());
    valid.checkBytes(png);
    final certificate = PortfolioAttachment.parse(profileUser.uid, {
      ...attachment(),
      'path': 'certificates/profile-test/${'b' * 32}',
      'name': 'Sertifikat.png',
    });
    certificate.checkBytes(png);
    final supabasePortfolio = PortfolioAttachment.parse(profileUser.uid, {
      ...attachment(),
      'bucket': 'portfolios',
      'path': 'profile-test/${'c' * 32}.png',
    });
    expect(supabasePortfolio.bucket, 'portfolios');
    final supabaseCertificate = PortfolioAttachment.parse(profileUser.uid, {
      ...attachment(),
      'bucket': 'certificates',
      'path': 'profile-test/${'d' * 32}.png',
      'name': 'Sertifikat.png',
    });
    expect(supabaseCertificate.bucket, 'certificates');
    for (final change in [
      {'bucket': 'portfolios', 'path': 'another-user/${'e' * 32}.png'},
      {'bucket': 'portfolios', 'path': 'profile-test/../other.png'},
      {'bucket': 'public', 'path': 'profile-test/${'f' * 32}.png'},
    ]) {
      expect(
        () => PortfolioAttachment.parse(profileUser.uid, {
          ...attachment(),
          'bucket': 'portfolios',
          'path': 'profile-test/${'a' * 32}.png',
          ...change,
        }),
        throwsA(isA<ProfileProblem>()),
      );
    }
    for (final change in [
      {'path': 'portfolios/another-user/${'a' * 32}'},
      {'path': 'portfolios/profile-test/../../other'},
      {'size': 10485761},
      {'size': 0},
      {'contentType': 'text/html'},
      {'name': null},
    ]) {
      expect(
        () => PortfolioAttachment.parse(profileUser.uid, {
          ...attachment(),
          ...change,
        }),
        throwsA(isA<ProfileProblem>()),
      );
    }
    expect(
      () => valid.checkBytes(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<ProfileProblem>()),
    );
    expect(
      () => PortfolioAttachment.parse(profileUser.uid, {
        ...attachment(),
        'size': png.length + 1,
      }).checkBytes(png),
      throwsA(isA<ProfileProblem>()),
    );
  });
  testWidgets('Actual image bytes render; closing a pending read is safe', (
    tester,
  ) async {
    final reader = MemoryPortfolio();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PortfolioPreview(
            user: profileUser,
            metadata: attachment(),
            reader: reader,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(reader.calls, 1);
    reader.pending.complete(png);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Riset.png'), findsOneWidget);
    final late = MemoryPortfolio();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PortfolioPreview(
            key: const ValueKey('late'),
            user: profileUser,
            metadata: attachment(),
            reader: late,
          ),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    late.pending.complete(png);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Read failures show retry without inventing document contents', (
    tester,
  ) async {
    final reader = MemoryPortfolio();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PortfolioPreview(
            user: profileUser,
            metadata: attachment(),
            reader: reader,
          ),
        ),
      ),
    );
    reader.pending.completeError(
      const ProfileProblem('Akses file belum tersedia.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Akses file belum tersedia.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}

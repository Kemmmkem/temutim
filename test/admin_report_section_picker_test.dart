import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/admin/admin_report_page.dart';
import 'package:temutim/models/competition.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/competition_repository.dart';
import 'package:temutim/widgets/temutim_design_system.dart';

void main() {
  testWidgets('report picker only offers student and lecturer reports', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminReportPage(
            repository: _EmptyCompetitionRepository(),
            user: const AccountUser(
              uid: 'admin',
              email: 'admin@upi.edu',
              name: 'Admin',
              emailVerified: true,
              isLecturer: false,
              isAdmin: true,
            ),
            metricsSnapshot: null,
            metricsLoading: false,
            metricsError: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pickerFinder = find.byKey(
      const ValueKey('admin-report-section-picker'),
    );
    expect(pickerFinder, findsOneWidget);
    expect(tester.widget(pickerFinder), isA<PopupMenuButton>());
    final dynamic picker = tester.widget(pickerFinder);
    expect(picker.color, Colors.white);
    expect(picker.shadowColor, temutimCardShadowColor);
    expect(picker.surfaceTintColor, Colors.transparent);
    expect(picker.shape, isA<RoundedRectangleBorder>());

    await tester.tap(pickerFinder);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('admin-report-option-mahasiswa')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-report-option-dosen')),
      findsOneWidget,
    );
    expect(find.text('Kolaborasi'), findsNothing);
    expect(find.text('Lomba'), findsNothing);
  });
}

class _EmptyCompetitionRepository implements CompetitionRepository {
  @override
  Stream<List<Competition>> watchForAdmin() => Stream.value(const []);

  @override
  Stream<List<Competition>> watchPublished({DateTime? now}) =>
      Stream.value(const []);

  @override
  String newId() => 'new';

  @override
  Future<Competition> save(
    Competition value, {
    required int expectedRevision,
  }) async => value;

  @override
  Future<String> uploadPoster({
    required String competitionId,
    required String fileName,
    required Uint8List bytes,
  }) async => 'poster';

  @override
  Future<void> deletePoster(String path) async {}
}

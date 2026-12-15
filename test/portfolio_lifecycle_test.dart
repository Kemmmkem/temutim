import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfx/pdfx.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/portfolio_reader.dart';
import 'package:temutim/widgets/portfolio_preview.dart';

import 'profile_test.dart' show profileUser;
import 'portfolio_preview_test.dart' show MemoryPortfolio, attachment, png;

class RetryReader implements PortfolioReader {
  int calls = 0;
  final pending = Completer<Uint8List>();
  @override
  Future<Uint8List> read(AccountUser user, Map<String, dynamic> metadata) {
    calls++;
    return calls == 1 ? Future.error(StateError('offline')) : pending.future;
  }
}

class PdfFixtureReader implements PortfolioReader {
  @override
  Future<Uint8List> read(
    AccountUser user,
    Map<String, dynamic> metadata,
  ) async => Uint8List.fromList('%PDF-1.4'.codeUnits);
}

class TrackedDocument extends PdfDocument {
  TrackedDocument()
    : super(sourceName: 'unit-fixture', id: 'unit-fixture', pagesCount: 1);
  int closes = 0;
  @override
  Future<void> close() async {
    closes++;
    isClosed = true;
  }

  @override
  Future<PdfPage> getPage(
    int pageNumber, {
    bool autoCloseAndroid = false,
  }) async => throw UnimplementedError();
  @override
  bool operator ==(Object other) => identical(this, other);
  @override
  int get hashCode => identityHashCode(this);
}

void main() {
  testWidgets('Rapid retries start only one attachment read', (tester) async {
    final reader = RetryReader();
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
    await tester.pumpAndSettle();
    final retry = tester
        .widget<TextButton>(find.widgetWithText(TextButton, 'Coba lagi'))
        .onPressed!;
    retry();
    retry();
    expect(reader.calls, 2);
    reader.pending.complete(png);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
  testWidgets(
    'A PDF opened after unmount is closed once without attaching a viewer',
    (tester) async {
      final pending = Completer<PdfDocument>();
      final doc = TrackedDocument();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PortfolioPreview(
              user: profileUser,
              metadata: {
                ...attachment(),
                'name': 'Riset.pdf',
                'size': 8,
                'contentType': 'application/pdf',
              },
              reader: PdfFixtureReader(),
              openPdf: (_) => pending.future,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      pending.complete(doc);
      await tester.pumpAndSettle();
      expect(doc.closes, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Two close activations cannot pop the profile route below the sheet',
    (tester) async {
      final reader = MemoryPortfolio();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: Builder(
                        builder: (context) => TextButton(
                          child: const Text('Open portfolio'),
                          onPressed: () => showPortfolioPreview(
                            context,
                            user: profileUser,
                            metadata: attachment(),
                            reader: reader,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open profile'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open portfolio'));
      await tester.pump(const Duration(milliseconds: 400));
      final close = tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close))
          .onPressed!;
      close();
      close();
      await tester.pumpAndSettle();
      expect(find.text('Open portfolio'), findsOneWidget);
      expect(find.text('Open profile'), findsNothing);
    },
  );
}

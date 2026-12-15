import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/widgets/authenticated_brand_header.dart';
import 'package:temutim/widgets/student_navigation.dart';

void main() {
  for (final role in AuthenticatedHeaderRole.values) {
    testWidgets('renders the shared ${role.label} identity header', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.8)),
            child: child!,
          ),
          home: Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AuthenticatedBrandHeader(role: role),
              ),
            ),
          ),
        ),
      );

      final header = find.byKey(ValueKey('authenticated-header-${role.name}'));
      expect(header, findsOneWidget);
      expect(find.text('TemuTim'), findsOneWidget);
      expect(find.text(role.label), findsOneWidget);

      final logo = tester.widget<Image>(find.byType(Image));
      expect(
        (logo.image as AssetImage).assetName,
        'assets/temutim/brand-mark.png',
      );
      expect(logo.width, 24);
      expect(logo.height, 24);
      expect(logo.color, homeRed);

      final brand = tester.widget<Text>(find.text('TemuTim'));
      expect(brand.style?.fontSize, 18);
      expect(brand.style?.color, Colors.black);
      expect(brand.style?.fontVariations, const [FontVariation('wght', 750)]);
      expect(tester.takeException(), isNull);
    });
  }

  test('main destination spacing matches the dashboard baseline', () {
    expect(authenticatedPageInsets, const EdgeInsets.fromLTRB(20, 32, 20, 24));
    expect(authenticatedHeaderContentGap, 22);
  });
}

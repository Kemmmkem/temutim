import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/main.dart';
import 'package:temutim/widgets/temutim_design_system.dart';

void main() {
  test('standard white card decoration follows the shared visual system', () {
    final decoration = temutimCardDecoration();

    expect(decoration.color, Colors.white);
    expect(decoration.borderRadius, BorderRadius.circular(18));
    expect(decoration.border, Border.all(color: temutimCardBorderColor));
    expect(decoration.boxShadow, temutimCardShadows);
  });

  test('compact white card uses lighter compact geometry', () {
    final decoration = temutimCardDecoration(compact: true);

    expect(decoration.borderRadius, BorderRadius.circular(14));
    expect(decoration.boxShadow, temutimCompactCardShadows);
  });

  test('semantic border can override only the shared outline color', () {
    const semantic = Color(0xFFD41739);
    final decoration = temutimCardDecoration(borderColor: semantic);

    expect(decoration.border, Border.all(color: semantic));
    expect(decoration.color, Colors.white);
    expect(decoration.boxShadow, temutimCardShadows);
  });

  testWidgets('application Card widgets inherit the shared white card style', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(initialPage: Scaffold(body: Card())));

    final theme = Theme.of(tester.element(find.byType(Card)));
    final shape = theme.cardTheme.shape as RoundedRectangleBorder;

    expect(theme.cardTheme.color, Colors.white);
    expect(theme.cardTheme.elevation, 1);
    expect(theme.cardTheme.shadowColor, temutimCardShadowColor);
    expect(shape.borderRadius, BorderRadius.circular(18));
    expect(shape.side.color, temutimCardBorderColor);
  });
}

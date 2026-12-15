import 'package:flutter/material.dart';

/// Shared palette for TemuTim's warm red gradient surfaces.
const temutimBurgundy = Color(0xFF71001D);
const temutimGradientRed = Color(0xFFA30A2B);
const temutimGradientCrimson = Color(0xFFD41739);
const temutimGradientCoral = Color(0xFFF05263);
const temutimWarmAmber = Color(0xFFFFD58A);

/// Shared treatment for white content cards throughout TemuTim.
const temutimCardBorderColor = Color(0xFFF1D9DF);
const temutimCardShadowColor = Color(0x1A6E1830);
const temutimCompactCardShadowColor = Color(0x146E1830);
const temutimCardShadows = <BoxShadow>[
  BoxShadow(
    color: temutimCardShadowColor,
    blurRadius: 18,
    offset: Offset(0, 6),
  ),
];
const temutimCompactCardShadows = <BoxShadow>[
  BoxShadow(
    color: temutimCompactCardShadowColor,
    blurRadius: 12,
    offset: Offset(0, 4),
  ),
];

BoxDecoration temutimCardDecoration({
  bool compact = false,
  bool large = false,
  Color borderColor = temutimCardBorderColor,
  Color color = Colors.white,
  List<BoxShadow>? boxShadow,
}) => BoxDecoration(
  color: color,
  border: Border.all(color: borderColor),
  borderRadius: BorderRadius.circular(large ? 22 : (compact ? 14 : 18)),
  boxShadow:
      boxShadow ?? (compact ? temutimCompactCardShadows : temutimCardShadows),
);

RoundedRectangleBorder temutimCardShape({
  bool compact = false,
  bool large = false,
  Color borderColor = temutimCardBorderColor,
}) => RoundedRectangleBorder(
  side: BorderSide(color: borderColor),
  borderRadius: BorderRadius.circular(large ? 22 : (compact ? 14 : 18)),
);

const temutimWarmRedGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    temutimBurgundy,
    temutimGradientRed,
    temutimGradientCrimson,
    temutimGradientCoral,
  ],
  stops: [0, .38, .72, 1],
);

class TemuTimWarmGradientArtwork extends CustomPainter {
  const TemuTimWarmGradientArtwork();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final warmGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.72, 0.56),
        radius: 0.58,
        colors: [
          temutimWarmAmber.withValues(alpha: .47),
          const Color(0x44FFB36B),
          const Color(0x00FF8A58),
        ],
        stops: const [0, .42, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, warmGlow);

    final coralGlow = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.82, 0.88),
        radius: 0.76,
        colors: [Color(0x44FF8A98), Color(0x00FF8A98)],
      ).createShader(bounds);
    canvas.drawRect(bounds, coralGlow);

    final upperSweep = Path()
      ..moveTo(size.width * .68, -size.height * .08)
      ..cubicTo(
        size.width * .76,
        size.height * .12,
        size.width * .88,
        size.height * .22,
        size.width * 1.08,
        size.height * .28,
      )
      ..lineTo(size.width * 1.08, size.height * .42)
      ..cubicTo(
        size.width * .84,
        size.height * .38,
        size.width * .72,
        size.height * .20,
        size.width * .68,
        -size.height * .08,
      )
      ..close();
    canvas.drawPath(upperSweep, Paint()..color = const Color(0x18FFFFFF));

    final lowerSweep = Path()
      ..moveTo(size.width * .25, size.height * 1.08)
      ..cubicTo(
        size.width * .43,
        size.height * .78,
        size.width * .69,
        size.height * .54,
        size.width * 1.08,
        size.height * .34,
      )
      ..lineTo(size.width * 1.08, size.height * .60)
      ..cubicTo(
        size.width * .79,
        size.height * .75,
        size.width * .56,
        size.height * .98,
        size.width * .42,
        size.height * 1.08,
      )
      ..close();
    canvas.drawPath(lowerSweep, Paint()..color = const Color(0x16FFFFFF));

    final bottomBand = Path()
      ..moveTo(size.width * .53, size.height * 1.08)
      ..cubicTo(
        size.width * .64,
        size.height * .88,
        size.width * .83,
        size.height * .78,
        size.width * 1.08,
        size.height * .73,
      )
      ..lineTo(size.width * 1.08, size.height * 1.08)
      ..close();
    canvas.drawPath(bottomBand, Paint()..color = const Color(0x12FFFFFF));
  }

  @override
  bool shouldRepaint(covariant TemuTimWarmGradientArtwork oldDelegate) => false;
}

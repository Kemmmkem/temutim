import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const brandRed = Color(0xFFCE263F);
const ink = Color(0xFF132238);
const secondary = Color(0xFF65738A);
const soft = Color(0xFFFCF4F6);
const border = Color(0xFFE7E8ED);
const entryGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF781D32), brandRed, Color(0xFFF3A4B2)],
  stops: [0, 0.62, 1],
);
const entryOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

class Brand extends StatelessWidget {
  const Brand({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/temutim/brand-mark.png',
          width: size * 1.19,
          height: size * 1.19,
          excludeFromSemantics: true,
        ),
        SizedBox(width: size * 0.375),
        Text(
          'TemuTim',
          style: TextStyle(
            color: Colors.white,
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: -size * 0.034,
          ),
        ),
      ],
    ),
  );
}

class EntryPanel extends StatelessWidget {
  const EntryPanel({super.key, required this.child, this.minHeight = 0});
  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: BoxConstraints(minHeight: minHeight),
    padding: EdgeInsets.fromLTRB(
      24,
      28,
      24,
      32 + MediaQuery.viewPaddingOf(context).bottom,
    ),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    child: child,
  );
}

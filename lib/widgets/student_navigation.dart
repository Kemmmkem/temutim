import 'package:flutter/material.dart';

const homeRed = Color(0xFFCE263F),
    homeInk = Color(0xFF132238),
    homeMuted = Color(0xFF657080),
    homeSurface = Color(0xFFF7F7F8),
    homeBorder = Color(0xFFEEEDEF),
    homePink = Color(0xFFFFF4F6);

Widget studentIcon(String name, double size, {Color color = homeInk}) =>
    Image.asset(
      'assets/temutim/profile-$name.png',
      width: size,
      height: size,
      color: color,
      excludeFromSemantics: true,
    );

class StudentNavigation extends StatelessWidget {
  const StudentNavigation({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.scale,
    this.enabledTabs = const {'Beranda', 'Lomba', 'Tim', 'Profil'},
  });
  final String selected;
  final ValueChanged<String> onSelected;
  final double scale;
  final Set<String> enabledTabs;
  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('student-navigation'),
    constraints: BoxConstraints(minHeight: 76 * scale),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: homeBorder)),
    ),
    padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 6 * scale),
    child: Row(
      children: [
        for (final tab in [
          ('Beranda', 'house'),
          ('Lomba', 'trophy'),
          ('Tim', 'users'),
          ('Profil', 'userround'),
        ])
          Expanded(
            child: Semantics(
              selected: selected == tab.$1,
              button: true,
              enabled: enabledTabs.contains(tab.$1),
              child: InkWell(
                key: ValueKey('nav-${tab.$1}'),
                onTap: enabledTabs.contains(tab.$1)
                    ? () => onSelected(tab.$1)
                    : null,
                borderRadius: BorderRadius.circular(12 * scale),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 5 * scale),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 32 * scale,
                        height: 30 * scale,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected == tab.$1 ? homePink : null,
                          borderRadius: BorderRadius.circular(12 * scale),
                        ),
                        child: studentIcon(
                          tab.$2,
                          22 * scale,
                          color: selected == tab.$1 ? homeRed : homeMuted,
                        ),
                      ),
                      SizedBox(height: 6 * scale),
                      Text(
                        tab.$1,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 11 * scale,
                          height: 16 / 11,
                          fontWeight: FontWeight.w500,
                          color: selected == tab.$1 ? homeRed : homeMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

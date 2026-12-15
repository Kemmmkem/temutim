import 'package:flutter/material.dart';

import 'student_navigation.dart';
import 'temutim_design_system.dart';

const lecturerCardShadowColor = temutimCardShadowColor;

BoxDecoration lecturerCardDecoration({
  bool compact = false,
  bool large = false,
  Color? borderColor,
}) => homeCardDecoration(
  compact: compact,
  large: large,
  borderColor: borderColor ?? temutimCardBorderColor,
);

RoundedRectangleBorder lecturerCardShape({
  bool compact = false,
  bool large = false,
  Color? borderColor,
}) => homeCardShape(
  compact: compact,
  large: large,
  borderColor: borderColor ?? temutimCardBorderColor,
);

TextStyle lecturerText(
  double size,
  double line, {
  Color color = homeInk,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  height: line / size,
  color: color,
  fontWeight: weight,
);
Widget lecturerIcon(
  String name,
  double size, {
  Color color = homeInk,
}) => Image.asset(
  'assets/temutim/${['arrowleft', 'calendardays'].contains(name) ? 'needs' : 'lecturer'}-$name.png',
  width: size,
  height: size,
  color: color,
  excludeFromSemantics: true,
);
Widget lecturerButton(
  String label,
  VoidCallback? onPressed,
  double s, {
  bool inverse = false,
  Key? key,
}) => FilledButton(
  key: key,
  onPressed: onPressed,
  style: FilledButton.styleFrom(
    backgroundColor: inverse ? Colors.white : homeRed,
    foregroundColor: inverse ? homeRed : Colors.white,
    elevation: 0,
    minimumSize: Size(0, 50 * s),
    padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 12 * s),
    shape: const StadiumBorder(),
    textStyle: lecturerText(14 * s, 22 * s, weight: FontWeight.w600),
  ),
  child: Text(label, textAlign: TextAlign.center),
);

class LecturerNavigation extends StatelessWidget {
  const LecturerNavigation({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.scale,
    this.enabled = true,
  });
  final String selected;
  final ValueChanged<String> onSelected;
  final double scale;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final s = scale;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: homeBorder)),
      ),
      constraints: BoxConstraints(minHeight: 76 * s),
      padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 6 * s),
      child: Row(
        children: [
          for (final tab in [
            ('Beranda', 'house'),
            ('Undangan', 'mail'),
            ('Profil', 'userround'),
          ])
            Expanded(
              child: Semantics(
                selected: selected == tab.$1,
                button: true,
                enabled: enabled,
                child: InkWell(
                  key: ValueKey('lecturer-nav-${tab.$1}'),
                  onTap: enabled ? () => onSelected(tab.$1) : null,
                  borderRadius: BorderRadius.circular(12 * s),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 5 * s),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32 * s,
                          height: 30 * s,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected == tab.$1 ? homePink : null,
                            borderRadius: BorderRadius.circular(12 * s),
                          ),
                          child: lecturerIcon(
                            tab.$2,
                            22 * s,
                            color: selected == tab.$1 ? homeRed : homeMuted,
                          ),
                        ),
                        SizedBox(height: 6 * s),
                        Text(
                          tab.$1,
                          style: lecturerText(
                            11 * s,
                            16 * s,
                            weight: FontWeight.w500,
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
}

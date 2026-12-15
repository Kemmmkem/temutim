import 'package:flutter/material.dart';

import 'admin_ui.dart';

class AdminNavigation extends StatelessWidget {
  const AdminNavigation({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('admin-navigation'),
    constraints: const BoxConstraints(minHeight: 76),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: adminBorder)),
    ),
    padding: const EdgeInsets.fromLTRB(24, 6, 24, 6),
    child: Row(
      children: [
        _item(0, 'Dashboard', Icons.home_outlined, Icons.home_rounded),
        _item(
          1,
          'Laporan',
          Icons.assessment_outlined,
          Icons.assessment_rounded,
        ),
        _item(2, 'Profil', Icons.person_outline_rounded, Icons.person_rounded),
      ],
    ),
  );

  Widget _item(int index, String label, IconData icon, IconData selectedIcon) =>
      Expanded(
        child: Semantics(
          selected: index == selectedIndex,
          button: true,
          label: label,
          child: InkWell(
            key: ValueKey('admin-nav-$label'),
            onTap: () => onSelected(index),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: index == selectedIndex ? adminPink : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      index == selectedIndex ? selectedIcon : icon,
                      size: 22,
                      color: index == selectedIndex ? adminRed : adminMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: adminText(
                      11,
                      16,
                      color: index == selectedIndex ? adminRed : adminMuted,
                      weight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

import 'package:flutter/material.dart';

import 'student_navigation.dart';

enum AuthenticatedHeaderRole {
  student('Mahasiswa'),
  lecturer('Dosen'),
  admin('Admin');

  const AuthenticatedHeaderRole(this.label);

  final String label;
}

const authenticatedPageInsets = EdgeInsets.fromLTRB(20, 32, 20, 24);
const authenticatedHeaderContentGap = 22.0;

class AuthenticatedBrandHeader extends StatelessWidget {
  const AuthenticatedBrandHeader({
    super.key,
    required this.role,
    this.trailing,
  });

  final AuthenticatedHeaderRole role;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: Row(
      key: ValueKey('authenticated-header-${role.name}'),
      children: [
        Image.asset(
          'assets/temutim/brand-mark.png',
          width: 24,
          height: 24,
          color: homeRed,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 8),
        const Text(
          'TemuTim',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 18,
            height: 24 / 18,
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontVariations: [FontVariation('wght', 750)],
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: homePink,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            role.label,
            maxLines: 1,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              height: 16 / 11,
              color: homeRed,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    ),
  );
}

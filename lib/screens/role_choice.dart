import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/entry_style.dart';
import '../widgets/temutim_design_system.dart';
import 'account_entry.dart';

class RoleChoicePage extends StatefulWidget {
  const RoleChoicePage({super.key, this.loginMode = false});
  final bool loginMode;
  @override
  State<RoleChoicePage> createState() => _RoleChoicePageState();
}

class _RoleChoicePageState extends State<RoleChoicePage> {
  bool _opening = false;

  Future<void> _open(String role) async {
    if (_opening) return;
    _opening = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              AccountEntryPage(role: role, register: !widget.loginMode),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _openAdminLogin() async {
    if (_opening) return;
    _opening = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              const AccountEntryPage(role: 'Admin', register: false),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: entryOverlay,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.maxWidth / 390;
          final headline = TextPainter(
            text: TextSpan(
              text: 'Kolaborasi untuk\nsetiap peran.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 28 * scale,
                fontWeight: FontWeight.w700,
                height: 36 / 28,
                letterSpacing: -0.8 * scale,
              ),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: 236 * scale);
          final headerHeight = math.max(
            300 * scale,
            144 * scale + headline.height + 24 * scale,
          );
          headline.dispose();
          return Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: headerHeight + 32 * scale,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: temutimWarmRedGradient,
                  ),
                  child: const CustomPaint(
                    painter: TemuTimWarmGradientArtwork(),
                  ),
                ),
              ),
              SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          key: const ValueKey('role-header'),
                          height: headerHeight,
                          child: Stack(
                            children: [
                              Positioned(
                                top: 70 * scale,
                                left: 68 * scale,
                                right: 68 * scale,
                                height: 38 * scale,
                                child: Center(
                                  child: MediaQuery.withNoTextScaling(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Image.asset(
                                          'assets/temutim/brand-mark.png',
                                          width: 26 * scale,
                                          height: 26 * scale,
                                          excludeFromSemantics: true,
                                        ),
                                        SizedBox(width: 8 * scale),
                                        Text(
                                          'TemuTim',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 22 * scale,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: -0.6 * scale,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 62 * scale,
                                left: 16 * scale,
                                child: IconButton(
                                  tooltip: 'Kembali',
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: Icon(
                                    Icons.arrow_back_rounded,
                                    color: Colors.white,
                                    size: 20 * scale,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 144 * scale,
                                left: 24 * scale,
                                width: 236 * scale,
                                child: Text(
                                  'Kolaborasi untuk\nsetiap peran.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 28 * scale,
                                    height: 36 / 28,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8 * scale,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: headerHeight - 138 * scale,
                                right: 14 * scale,
                                width: 126 * scale,
                                height: 126 * scale,
                                child: Image.asset(
                                  'assets/temutim/robot-celebration.png',
                                  fit: BoxFit.contain,
                                  semanticLabel:
                                      'Maskot TemuTim menyambut pilihan peran',
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Container(
                            key: const ValueKey('role-content'),
                            padding: EdgeInsets.fromLTRB(
                              24 * scale,
                              24 * scale,
                              24 * scale,
                              math.max(
                                34 * scale,
                                MediaQuery.viewPaddingOf(context).bottom +
                                    8 * scale,
                              ),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(32 * scale),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  widget.loginMode
                                      ? 'Masuk sebagai'
                                      : 'Pilih peranmu',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 24 * scale,
                                    height: 30 / 24,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.6 * scale,
                                  ),
                                ),
                                SizedBox(height: 8 * scale),
                                Text(
                                  widget.loginMode
                                      ? 'Pilih peran yang sesuai dengan akunmu.'
                                      : 'Bergabung untuk mulai berkolaborasi.',
                                  style: TextStyle(
                                    color: secondary,
                                    fontSize: 14 * scale,
                                    height: 22 / 14,
                                  ),
                                ),
                                SizedBox(height: 20 * scale),
                                _RoleCard(
                                  role: 'Mahasiswa',
                                  description: 'Cari tim lomba dan tampilkan skill serta portofoliomu.',
                                  asset: 'student',
                                  scale: scale,
                                  onTap: () => _open('Mahasiswa'),
                                ),
                                SizedBox(height: 16 * scale),
                                _RoleCard(
                                  role: 'Dosen',
                                  description: 'Cari mahasiswa untuk riset dan pengabdian masyarakat.',
                                  asset: 'lecturer',
                                  scale: scale,
                                  onTap: () => _open('Dosen'),
                                ),
                                if (widget.loginMode) ...[
                                  SizedBox(height: 16 * scale),
                                  _RoleCard(
                                    role: 'Admin',
                                    description: 'Kelola informasi lomba dan laporan kampus.',
                                    asset: 'lecturer',
                                    icon: Icons.person_rounded,
                                    scale: scale,
                                    onTap: () => _open('Admin'),
                                  ),
                                ] else ...[
                                  SizedBox(height: 18 * scale),
                                  Center(
                                    child: TextButton.icon(
                                      key: const ValueKey('admin-login-entry'),
                                      onPressed: _openAdminLogin,
                                      icon: const Icon(
                                        Icons.admin_panel_settings_outlined,
                                      ),
                                      label: const Text('Masuk sebagai Admin'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.description,
    required this.asset,
    this.icon,
    required this.scale,
    required this.onTap,
  });
  final String role, description, asset;
  final IconData? icon;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    key: ValueKey('role-$role'),
    button: true,
    child: Container(
      decoration: temutimCardDecoration(large: true),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22 * scale),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: 140 * scale),
            padding: EdgeInsets.symmetric(
              horizontal: 16 * scale,
              vertical: 16 * scale,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 48 * scale,
                  height: 48 * scale,
                  child: Center(
                    child: icon == null
                        ? Image.asset(
                            'assets/temutim/role-$asset.png',
                            width: 24 * scale,
                            height: 24 * scale,
                            excludeFromSemantics: true,
                          )
                        : Icon(icon, color: brandRed, size: 24 * scale),
                  ),
                ),
                SizedBox(width: 12 * scale),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role,
                        style: TextStyle(
                          color: ink,
                          fontSize: 18 * scale,
                          height: 26 / 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      Text(
                        description,
                        style: TextStyle(
                          color: secondary,
                          fontSize: 14 * scale,
                          height: 22 / 14,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12 * scale),
                Image.asset(
                  'assets/temutim/role-arrow.png',
                  key: ValueKey('role-arrow-$role'),
                  width: 20 * scale,
                  height: 20 * scale,
                  excludeFromSemantics: true,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

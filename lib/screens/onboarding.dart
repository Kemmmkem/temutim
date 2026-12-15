import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/entry_style.dart';
import '../widgets/temutim_design_system.dart';
import 'role_choice.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _page = 0;
  final _scroll = ScrollController();
  static const _headlines = [
    'Temukan anggota\nyang tepat.',
    'Temukan anggota\nyang melengkapi tim.',
    'Undang kandidat.\nBangun tim bersama.',
  ];
  static const _bodies = [
    'Tentukan kebutuhan tim, lalu temukan mahasiswa dengan skill yang sesuai.',
    'AI mencocokkan kebutuhan tim dengan skill kandidat. Cek alasan rekomendasinya sebelum memilih.',
    'Kamu memilih siapa yang diundang. Calon anggota bebas menerima atau menolak undangan tim.',
  ];
  static const _support = [
    'Kebutuhan tim → kandidat yang relevan.',
    'Kebutuhan tim → skill kandidat → rekomendasi.',
    'AI membantu rekomendasi. Keputusan tetap di tanganmu.',
  ];

  void _show(int page) {
    if (page < 0 || page > 2 || page == _page) return;
    setState(() => _page = page);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _roles({bool login = false}) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => RoleChoicePage(loginMode: login)),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _page == 0,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && _page > 0) _show(_page - 1);
    },
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: entryOverlay,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final scale = constraints.maxWidth / 390;
            final statusHeight = math.max(
              44 * scale,
              MediaQuery.paddingOf(context).top,
            );
            return GestureDetector(
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -100) _show(_page + 1);
                if (velocity > 100) _show(_page - 1);
              },
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 844 * scale,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF71001D),
                            Color(0xFFA30A2B),
                            Color(0xFFD41739),
                            Color(0xFFF05263),
                          ],
                          stops: [0, 0.36, 0.72, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: statusHeight + 392 * scale,
                    child: IgnorePointer(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: _page == 0
                                    ? const Alignment(0, 0.28)
                                    : const Alignment(0, 0.26),
                                radius: 0.68,
                                colors: const [
                                  Color(0xE6FFD58A),
                                  Color(0xB3FFAA63),
                                  Color(0x66FF765F),
                                  Color(0x00FF765F),
                                ],
                                stops: [0, 0.28, 0.52, 0.78],
                              ),
                            ),
                          ),
                          const CustomPaint(
                            painter: TemuTimWarmGradientArtwork(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    controller: _scroll,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              key: const ValueKey('onboarding-hero'),
                              height: statusHeight + 392 * scale,
                              child: Column(
                                children: [
                                  SizedBox(height: statusHeight),
                                  SizedBox(
                                    height: 56 * scale,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Center(
                                          child: MediaQuery.withNoTextScaling(
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Image.asset(
                                                  'assets/temutim/brand-mark.png',
                                                  width: 24 * scale,
                                                  height: 24 * scale,
                                                  excludeFromSemantics: true,
                                                ),
                                                SizedBox(width: 7.5 * scale),
                                                Text(
                                                  'TemuTim',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 20 * scale,
                                                    fontWeight: FontWeight.w600,
                                                    letterSpacing: -0.6 * scale,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (_page > 0)
                                          Positioned(
                                            left: 12 * scale,
                                            child: IconButton(
                                              tooltip: 'Perkenalan sebelumnya',
                                              onPressed: () => _show(_page - 1),
                                              icon: const Icon(
                                                Icons.arrow_back_rounded,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: constraints.maxWidth,
                                    height: 336 * scale,
                                    child: _page == 0
                                        ? const _FeatureIllustration()
                                        : _page == 1
                                        ? const _MatchingIllustration()
                                        : const _InvitationIllustration(),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(32 * scale),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: 212 * scale,
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          24 * scale,
                                          28 * scale,
                                          24 * scale,
                                          12 * scale,
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              _headlines[_page],
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: ink,
                                                fontSize: 28 * scale,
                                                height: 36 / 28,
                                                fontFamily: 'Inter',
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: -0.8 * scale,
                                              ),
                                            ),
                                            SizedBox(height: 12 * scale),
                                            Text(
                                              _bodies[_page],
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: secondary,
                                                fontSize: 14 * scale,
                                                height: 22 / 14,
                                              ),
                                            ),
                                            SizedBox(height: 12 * scale),
                                            Text(
                                              _support[_page],
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: secondary,
                                                fontSize: 11 * scale,
                                                height: 16 / 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: 50 * scale,
                                        ),
                                        child: Semantics(
                                          label:
                                              'Perkenalan ${_page + 1} dari 3',
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              for (var i = 0; i < 3; i++)
                                                Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 2.5 * scale,
                                                  ),
                                                  child: Container(
                                                    key: ValueKey(
                                                      'page-dot-$i',
                                                    ),
                                                    width:
                                                        (i == _page ? 20 : 5) *
                                                        scale,
                                                    height: 5 * scale,
                                                    decoration: BoxDecoration(
                                                      color: i == _page
                                                          ? brandRed
                                                          : const Color(
                                                              0xFFE1E3E8,
                                                            ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            3 * scale,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 24 * scale,
                                      ),
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: 112 * scale,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: brandRed,
                                                foregroundColor: Colors.white,
                                                minimumSize: Size(
                                                  0,
                                                  56 * scale,
                                                ),
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 24 * scale,
                                                  vertical: 16 * scale,
                                                ),
                                                textStyle: TextStyle(
                                                  fontFamily: 'Manrope',
                                                  fontSize: 16 * scale,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        28 * scale,
                                                      ),
                                                ),
                                              ),
                                              onPressed: () => _page < 2
                                                  ? _show(_page + 1)
                                                  : _roles(),
                                              child: Text(
                                                _page < 2 ? 'Lanjut' : 'Mulai',
                                              ),
                                            ),
                                            SizedBox(height: 8 * scale),
                                            TextButton(
                                              style: TextButton.styleFrom(
                                                minimumSize: Size(
                                                  0,
                                                  44 * scale,
                                                ),
                                                padding: EdgeInsets.symmetric(
                                                  vertical: 8 * scale,
                                                ),
                                                textStyle: TextStyle(
                                                  fontFamily: 'Manrope',
                                                  fontSize: 13 * scale,
                                                  height: 20 / 13,
                                                ),
                                              ),
                                              onPressed: () =>
                                                  _roles(login: true),
                                              child: const Text.rich(
                                                TextSpan(
                                                  style: TextStyle(
                                                    color: secondary,
                                                  ),
                                                  children: [
                                                    TextSpan(
                                                      text:
                                                          'Sudah punya akun? ',
                                                    ),
                                                    TextSpan(
                                                      text: 'Masuk',
                                                      style: TextStyle(
                                                        color: brandRed,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      height: math.max(
                                        34 * scale,
                                        MediaQuery.viewPaddingOf(context)
                                                .bottom +
                                            8 * scale,
                                      ),
                                    ),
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
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _FeatureIllustration extends StatelessWidget {
  const _FeatureIllustration();
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        'Maskot TemuTim menggunakan kaca pembesar untuk mencari anggota tim.',
    child: ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 390,
            height: 336,
            child: Stack(
              children: [
                Positioned(
                  left: 65,
                  top: 42,
                  width: 260,
                  height: 286,
                  child: Image.asset(
                    'assets/temutim/robot-search-team.png',
                    key: const ValueKey('onboarding-search-mascot'),
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MatchingIllustration extends StatelessWidget {
  const _MatchingIllustration();

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Maskot TemuTim membantu mencocokkan kebutuhan tim dengan skill kandidat.',
    child: ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 390,
            height: 336,
            child: Stack(
              children: [
                Positioned(
                  left: 65,
                  top: 42,
                  width: 260,
                  height: 286,
                  child: Image.asset(
                    'assets/temutim/robot-match-team.png',
                    key: const ValueKey('onboarding-match-mascot'),
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _InvitationIllustration extends StatelessWidget {
  const _InvitationIllustration();

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Maskot TemuTim mengirim undangan kandidat dan mengajak membangun tim bersama.',
    child: ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 390,
            height: 336,
            child: Stack(
              children: [
                Positioned(
                  left: 65,
                  top: 42,
                  width: 260,
                  height: 286,
                  child: Image.asset(
                    'assets/temutim/robot-invite-team.png',
                    key: const ValueKey('onboarding-invite-mascot'),
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

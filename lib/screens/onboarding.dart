import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/entry_style.dart';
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
    'Cari anggota untuk\ntim lombamu.',
    'Temukan anggota\nyang melengkapi tim.',
    'Undang kandidat.\nBangun tim bersama.',
  ];
  static const _bodies = [
    'Temukan mahasiswa dengan skill yang\nmelengkapi kebutuhan tim lombamu.',
    'AI mencocokkan kebutuhan tim dengan skill kandidat. Cek alasan rekomendasinya sebelum memilih.',
    'Kamu memilih siapa yang diundang. Calon anggota bebas menerima atau menolak undangan tim.',
  ];
  static const _support = [
    'AI merekomendasikan. Kamu yang memilih.',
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
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFF781D32),
                            Color(0xFFB8203B),
                            brandRed,
                            Color(0xFFED8294),
                            Color(0xFFF8C7D0),
                            Color(0xFFFFF4F6),
                          ],
                          stops: [0, 0.1248, 0.2912, 0.3952, 0.468, 0.52],
                        ),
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
                                        : Image.asset(
                                            'assets/temutim/onboarding-art-${_page + 1}.png',
                                            fit: BoxFit.contain,
                                            semanticLabel: _page == 1
                                                ? 'Ilustrasi rekomendasi Nadia, Dimas, dan Alya berdasarkan kebutuhan skill tim.'
                                                : 'Ilustrasi tim dengan peran riset, desain, dan pitching. Bergabung setelah undangan diterima.',
                                          ),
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
                                                fontWeight: FontWeight.w600,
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
    label: 'Ilustrasi fitur dengan data contoh: tim Business Case membutuhkan dua anggota. Nadia direkomendasikan untuk riset.',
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
                  left: 48,
                  top: 20,
                  width: 258,
                  height: 156,
                  child: _IllustrationCard(
                    key: const ValueKey('onboarding-need-card'),
                    padding: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'KEBUTUHAN TIM LOMBA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: brandRed,
                            fontSize: 10,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Business Case',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ink,
                            fontSize: 18,
                            height: 24 / 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '2 anggota dibutuhkan',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: secondary,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            for (final skill in ['Riset', 'Pitching'])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Container(
                                  width: skill == 'Riset' ? 65 : 83,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: soft,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Text(
                                    skill,
                                    style: const TextStyle(
                                      color: brandRed,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Positioned(
                  left: 244,
                  top: 178,
                  child: Icon(
                    Icons.arrow_downward_rounded,
                    color: brandRed,
                    size: 26,
                  ),
                ),
                Positioned(
                  left: 134,
                  top: 210,
                  width: 232,
                  height: 92,
                  child: _IllustrationCard(
                    padding: 12,
                    radius: 16,
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: soft,
                          child: Text(
                            'N',
                            style: TextStyle(color: brandRed, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'REKOMENDASI',
                                style: TextStyle(
                                  color: brandRed,
                                  fontSize: 10,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Nadia · Riset',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 14,
                                  height: 20 / 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Skill sesuai kebutuhan',
                                style: TextStyle(
                                  color: secondary,
                                  fontSize: 11,
                                  height: 16 / 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 174,
                  width: 142,
                  height: 142,
                  child: Image.asset(
                    'assets/temutim/robot.png',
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

class _IllustrationCard extends StatelessWidget {
  const _IllustrationCard({
    super.key,
    required this.child,
    required this.padding,
    this.radius = 24,
  });
  final Widget child;
  final double padding;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14132238),
          offset: Offset(0, 8),
          blurRadius: 20,
        ),
      ],
    ),
    child: child,
  );
}

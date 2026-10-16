import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/candidate_preview.dart';
import '../models/team_need.dart';
import '../widgets/student_navigation.dart';

class CandidateDetailPage extends StatefulWidget {
  const CandidateDetailPage({
    super.key,
    required this.candidate,
    required this.need,
    this.previewPending = false,
    this.onPreviewSent,
  });
  final CandidatePreview candidate;
  final TeamNeed need;
  final bool previewPending;
  final VoidCallback? onPreviewSent;
  @override
  State<CandidateDetailPage> createState() => _CandidateDetailPageState();
}

class _CandidateDetailPageState extends State<CandidateDetailPage> {
  late bool _pending = widget.previewPending;
  bool _modalOpen = false;
  final _scroll = ScrollController();
  CandidatePreview get candidate => widget.candidate;
  String get _fileName => 'Portofolio-${candidate.id.split('-').last}.pdf';
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  TextStyle _text(
    double size,
    double line,
    double s, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size * s,
    height: line / size,
    color: color,
    fontWeight: weight,
  );
  Widget _icon(String name, double size, {Color color = homeInk}) =>
      Image.asset(
        'assets/temutim/$name.png',
        width: size,
        height: size,
        color: color,
        excludeFromSemantics: true,
      );
  Widget _heading(String text, double s) =>
      Text(text, style: _text(18, 24, s, weight: FontWeight.w600));
  Widget _action(String text, double s, VoidCallback? action, {Key? key}) =>
      FilledButton(
        key: key,
        onPressed: action,
        style: FilledButton.styleFrom(
          backgroundColor: homeRed,
          foregroundColor: Colors.white,
          disabledBackgroundColor: homeSurface,
          disabledForegroundColor: homeMuted,
          minimumSize: Size.fromHeight(50 * s),
          padding: EdgeInsets.symmetric(vertical: 13 * s),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25 * s),
          ),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: _text(
            16,
            24,
            s,
            color: action == null ? homeMuted : Colors.white,
            weight: FontWeight.w600,
          ),
        ),
      );
  void _closeSheet<T>(BuildContext ctx, [T? value]) {
    if (ctx.mounted && ModalRoute.of(ctx)?.isCurrent == true) {
      Navigator.of(ctx).pop<T>(value);
    }
  }

  Future<T?> _sheet<T>(double s, Widget Function(BuildContext) content) =>
      showModalBottomSheet<T>(
        context: context,
        backgroundColor: Colors.white,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .94,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28 * s)),
        ),
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24 * s),
            child: content(ctx),
          ),
        ),
      );
  Widget _sheetHeader(
    String text,
    String tooltip,
    double s,
    VoidCallback close,
  ) => Row(
    children: [
      Expanded(child: _heading(text, s)),
      IconButton(
        tooltip: tooltip,
        onPressed: close,
        icon: _icon('detail-close', 20 * s),
      ),
    ],
  );
  Future<void> _portfolio(double s) async {
    if (_modalOpen) return;
    _modalOpen = true;
    try {
      await _sheet<void>(
        s,
        (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHeader(
              'Portofolio contoh',
              'Tutup portofolio',
              s,
              () => _closeSheet(ctx),
            ),
            SizedBox(height: 12 * s),
            Container(
              padding: EdgeInsets.all(20 * s),
              decoration: BoxDecoration(
                color: homeSurface,
                borderRadius: BorderRadius.circular(12 * s),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'DOKUMEN CONTOH',
                    style: _text(12, 18, s, color: homeRed),
                  ),
                  SizedBox(height: 12 * s),
                  _heading(candidate.name, s),
                  SizedBox(height: 8 * s),
                  Text(candidate.portfolio, style: _text(14, 22, s)),
                  SizedBox(height: 24 * s),
                  Text(
                    'Kontribusi',
                    style: _text(13, 20, s, weight: FontWeight.w600),
                  ),
                  SizedBox(height: 6 * s),
                  Text(
                    'Fokus skill: ${candidate.skills.join(' & ')}.',
                    style: _text(14, 22, s),
                  ),
                  SizedBox(height: 20 * s),
                  Text(
                    'Pengalaman pendukung',
                    style: _text(13, 20, s, weight: FontWeight.w600),
                  ),
                  SizedBox(height: 6 * s),
                  Text(candidate.experience, style: _text(14, 22, s)),
                  SizedBox(height: 20 * s),
                  Text(
                    'Materi fiktif untuk simulasi preview.\nTidak memuat file mahasiswa asli.',
                    style: _text(12, 18, s, color: homeMuted),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16 * s),
            Text(
              '$_fileName · contoh',
              style: _text(12, 18, s, color: homeMuted),
            ),
            SizedBox(height: 16 * s),
            _action('Tutup preview', s, () => _closeSheet(ctx)),
          ],
        ),
      );
    } finally {
      _modalOpen = false;
    }
  }

  Future<void> _invite(double s) async {
    if (_pending || _modalOpen) return;
    _modalOpen = true;
    try {
      final confirm = await _sheet<bool>(
        s,
        (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHeader(
              'Undang ke tim?',
              'Tutup konfirmasi undangan',
              s,
              () => _closeSheet(ctx),
            ),
            SizedBox(height: 12 * s),
            Text(
              candidate.name,
              style: _text(16, 24, s, weight: FontWeight.w600),
            ),
            SizedBox(height: 8 * s),
            Text(
              widget.need.competition.name,
              style: _text(14, 22, s, color: homeMuted),
            ),
            SizedBox(height: 16 * s),
            Text(
              'Dalam alur sebenarnya, keanggotaan baru berlaku setelah kandidat menerima undangan.',
              style: _text(14, 22, s),
            ),
            SizedBox(height: 12 * s),
            Text(
              'Simulasi prototype · tidak mengirim pesan nyata.',
              style: _text(12, 18, s, color: homeMuted),
            ),
            SizedBox(height: 20 * s),
            _action(
              'Kirim undangan contoh',
              s,
              () => _closeSheet(ctx, true),
              key: const ValueKey('candidate-invite-confirm'),
            ),
            SizedBox(height: 8 * s),
            TextButton(
              onPressed: () => _closeSheet(ctx, false),
              child: Text('Batal', style: _text(13, 20, s, color: homeRed)),
            ),
          ],
        ),
      );
      if (!mounted || confirm != true) return;
      setState(() => _pending = true);
      widget.onPreviewSent?.call();
      await _sheet<void>(
        s,
        (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHeader(
              'Simulasi undangan terkirim',
              'Tutup hasil simulasi',
              s,
              () => _closeSheet(ctx),
            ),
            SizedBox(height: 12 * s),
            Text(
              candidate.name,
              style: _text(16, 24, s, weight: FontWeight.w600),
            ),
            SizedBox(height: 16 * s),
            Text(
              'Menunggu jawaban mahasiswa. Kandidat belum menjadi anggota tim.',
              style: _text(14, 22, s),
            ),
            SizedBox(height: 16 * s),
            Text(
              'Status contoh untuk pratinjau ini.\nTidak ada undangan nyata yang dikirim.',
              style: _text(12, 18, s, color: homeMuted),
            ),
            SizedBox(height: 24 * s),
            _action('Kembali ke profil', s, () => _closeSheet(ctx)),
          ],
        ),
      );
    } finally {
      _modalOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth / 390;
          return Column(
            children: [
              SizedBox(
                height: math.max(44 * s, MediaQuery.viewPaddingOf(context).top),
              ),
              Container(
                constraints: BoxConstraints(minHeight: 64 * s),
                padding: EdgeInsets.symmetric(horizontal: 16 * s),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali ke rekomendasi',
                      constraints: BoxConstraints.tightFor(
                        width: 44 * s,
                        height: 44 * s,
                      ),
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => Navigator.maybePop(context),
                      icon: _icon('detail-back', 20 * s),
                    ),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: Text(
                        'Detail kandidat',
                        style: _text(16, 24, s, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('candidate-detail-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        key: const ValueKey('candidate-detail-hero'),
                        padding: EdgeInsets.all(20 * s),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24 * s),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF781D32),
                              homeRed,
                              Color(0xFFED8294),
                            ],
                            stops: [0, .65, 1],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(minHeight: 64 * s),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56 * s,
                                    constraints: BoxConstraints(
                                      minHeight: 56 * s,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: homePink,
                                      borderRadius: BorderRadius.circular(
                                        18 * s,
                                      ),
                                    ),
                                    child: Text(
                                      candidate.initials,
                                      style: _text(
                                        18,
                                        24,
                                        s,
                                        color: homeRed,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 14 * s),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          candidate.name,
                                          style: _text(
                                            18,
                                            24,
                                            s,
                                            color: Colors.white,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                        SizedBox(height: 4 * s),
                                        Text(
                                          candidate.programme,
                                          style: _text(
                                            12,
                                            18,
                                            s,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 16 * s),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Kesesuaian skill · contoh',
                                    style: _text(
                                      12,
                                      18,
                                      s,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8 * s),
                                Text(
                                  '${candidate.score}/100',
                                  style: _text(
                                    18,
                                    24,
                                    s,
                                    color: Colors.white,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16 * s),
                      Text(
                        'Profil & skor contoh · bukan hasil AI.',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                      SizedBox(height: 24 * s),
                      Text(
                        'Untuk tim lomba',
                        style: _text(13, 20, s, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 6 * s),
                      Text(
                        widget.need.competition.name,
                        style: _text(16, 24, s, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 6 * s),
                      Text(
                        'Kebutuhan: ${widget.need.skills.join(' & ')}',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                      SizedBox(height: 24 * s),
                      _heading('Tentang kandidat', s),
                      SizedBox(height: 8 * s),
                      Text(
                        'Berkontribusi melalui ${candidate.skills.map((skill) => skill.toLowerCase()).join(' dan ')}. Tertarik berkolaborasi lintas program studi dalam tim lomba.',
                        style: _text(14, 22, s),
                      ),
                      SizedBox(height: 24 * s),
                      _heading('Skill utama', s),
                      SizedBox(height: 12 * s),
                      Wrap(
                        spacing: 8 * s,
                        runSpacing: 8 * s,
                        children: [
                          for (var i = 0; i < candidate.skills.length; i++)
                            Container(
                              constraints: BoxConstraints(
                                minWidth: candidate.skillWidths[i] * s,
                                minHeight: 30 * s,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 12 * s,
                                vertical: 6 * s,
                              ),
                              decoration: BoxDecoration(
                                color: homePink,
                                borderRadius: BorderRadius.circular(15 * s),
                              ),
                              child: Text(
                                candidate.skills[i],
                                textAlign: TextAlign.center,
                                style: _text(
                                  12,
                                  18,
                                  s,
                                  color: homeRed,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 24 * s),
                      Container(
                        padding: EdgeInsets.all(16 * s),
                        decoration: BoxDecoration(
                          color: homePink,
                          borderRadius: BorderRadius.circular(20 * s),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Kenapa cocok untuk tim?',
                              style: _text(13, 20, s, weight: FontWeight.w600),
                            ),
                            SizedBox(height: 8 * s),
                            Text(candidate.reason, style: _text(14, 22, s)),
                          ],
                        ),
                      ),
                      SizedBox(height: 24 * s),
                      _heading('Pengalaman', s),
                      SizedBox(height: 8 * s),
                      Text(candidate.experience, style: _text(14, 22, s)),
                      SizedBox(height: 8 * s),
                      Text(
                        'Kegiatan contoh · 2026',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                      SizedBox(height: 24 * s),
                      _heading('Portofolio', s),
                      SizedBox(height: 12 * s),
                      Material(
                        color: homeSurface,
                        borderRadius: BorderRadius.circular(20 * s),
                        child: InkWell(
                          key: const ValueKey('candidate-portfolio'),
                          onTap: () => _portfolio(s),
                          borderRadius: BorderRadius.circular(20 * s),
                          child: Container(
                            constraints: BoxConstraints(minHeight: 82 * s),
                            padding: EdgeInsets.symmetric(
                              horizontal: 16 * s,
                              vertical: 12 * s,
                            ),
                            child: Row(
                              children: [
                                _icon('candidate-file', 24 * s, color: homeRed),
                                SizedBox(width: 12 * s),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _fileName,
                                        style: _text(
                                          13,
                                          20,
                                          s,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                      SizedBox(height: 4 * s),
                                      Text(
                                        'Buka preview · dokumen contoh',
                                        style: _text(
                                          12,
                                          18,
                                          s,
                                          color: homeMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 12 * s),
                                _icon(
                                  'candidate-open',
                                  16 * s,
                                  color: homeMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 20 * s),
                      Text(
                        _pending
                            ? 'Status simulasi: menunggu jawaban.\nKandidat belum menjadi anggota tim.'
                            : 'Undangan belum dikirim.\nMahasiswa memutuskan menerima atau menolak.',
                        style: _text(12, 18, s, color: homeMuted),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: homeBorder)),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: 24 * s,
                  vertical: 13 * s,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: _action(
                    _pending ? 'Menunggu jawaban · simulasi' : 'Undang ke Tim',
                    s,
                    _pending ? null : () => _invite(s),
                    key: const ValueKey('candidate-invite'),
                  ),
                ),
              ),
              StudentNavigation(
                selected: 'Lomba',
                onSelected: (tab) => Navigator.pop(context, tab),
                scale: s,
              ),
              SizedBox(
                height: math.max(
                  34 * s,
                  MediaQuery.viewPaddingOf(context).bottom,
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

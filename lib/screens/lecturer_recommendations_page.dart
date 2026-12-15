import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/lecturer_activity.dart';
import '../models/lecturer_candidate_preview.dart';
import '../models/lecturer_invitation_preview.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/authenticated_brand_header.dart';
import 'lecturer_candidate_detail_page.dart';
import '../widgets/student_navigation.dart';
import '../services/student_directory_repository.dart';
import '../services/faculty_invitation_store.dart';

enum LecturerRecommendationDestination {
  edit,
  home,
  activities,
  invitations,
  profile,
}

class LecturerRecommendationsPage extends StatefulWidget {
  const LecturerRecommendationsPage({
    super.key,
    required this.activity,
    this.invitationSession,
    this.lecturerUid,
    this.directory,
    this.invitationStore,
  });
  final LecturerActivity activity;
  final LecturerInvitationPreviewSession? invitationSession;
  final String? lecturerUid;
  final StudentDirectoryRepository? directory;
  final FacultyInvitationStore? invitationStore;
  @override
  State<LecturerRecommendationsPage> createState() =>
      _LecturerRecommendationsPageState();
}

class _LecturerRecommendationsPageState
    extends State<LecturerRecommendationsPage> {
  final _scroll = ScrollController();
  late final _invitations =
      widget.invitationSession ?? LecturerInvitationPreviewSession();
  String? _role;
  bool _previewOpen = false, _closing = false;
  final _realCandidates = <LecturerCandidatePreview>[];
  bool _loadingCandidates = false, _hasMore = false;
  String? _candidateError, _openedCandidate;
  StreamSubscription<DirectoryPage>? _directorySubscription;
  int _directoryLimit = 20, _generation = 0;
  @override
  void initState() {
    super.initState();
    if (widget.lecturerUid != null) _loadCandidates();
  }

  @override
  void didUpdateWidget(covariant LecturerRecommendationsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lecturerUid != widget.lecturerUid ||
        oldWidget.directory != widget.directory ||
        oldWidget.activity != widget.activity) {
      _generation++;
      _directorySubscription?.cancel();
      _hideRevokedDetail();
      _realCandidates.clear();
      _directoryLimit = 20;
      _loadingCandidates = false;
      if (widget.lecturerUid != null) _loadCandidates(reset: true);
    }
  }

  void _hideRevokedDetail() {
    if (!_previewOpen) return;
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).popUntil((r) => r == route);
    _openedCandidate = null;
  }

  Future<void> _loadCandidates({bool reset = false}) async {
    if (_loadingCandidates) return;
    if (reset) {
      _directoryLimit = 20;
    } else if (_realCandidates.isNotEmpty || _hasMore) {
      _directoryLimit += 20;
    }
    final generation = ++_generation;
    await _directorySubscription?.cancel();
    if (!mounted || generation != _generation) return;
    setState(() {
      _loadingCandidates = true;
      _candidateError = null;
      _realCandidates.clear();
    });
    _directorySubscription =
        (widget.directory ??
                SupabaseStudentDirectoryRepository(
                  client: Supabase.instance.client,
                ))
            .watchEligible(limit: _directoryLimit)
            .listen(
              (page) {
                if (!mounted || generation != _generation) return;
                setState(() {
                  _realCandidates
                    ..clear()
                    ..addAll(
                      page.entries
                          .where(
                            (e) =>
                                e.active &&
                                e
                                    .matchingRoleIndices(widget.activity)
                                    .isNotEmpty,
                          )
                          .map(LecturerCandidatePreview.fromDirectory),
                    );
                  _hasMore = page.hasMore;
                  _loadingCandidates = false;
                  _candidateError = null;
                });
                if (_openedCandidate != null &&
                    !_realCandidates.any((p) => p.id == _openedCandidate)) {
                  _hideRevokedDetail();
                }
              },
              onError: (Object e) {
                if (!mounted || generation != _generation) return;
                setState(() {
                  _realCandidates.clear();
                  _loadingCandidates = false;
                  _candidateError = e is DirectoryProblem
                      ? e.message
                      : 'Rekomendasi belum dapat dimuat. Coba lagi.';
                });
                _hideRevokedDetail();
              },
            );
  }

  @override
  void dispose() {
    if (widget.invitationSession == null) _invitations.dispose();
    _generation++;
    _directorySubscription?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _finish(LecturerRecommendationDestination destination) {
    if (_closing ||
        _previewOpen ||
        !ModalRoute.of(context)!.isCurrent ||
        !Navigator.of(context).canPop()) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop(destination);
  }

  Widget _avatar(LecturerCandidatePreview p, double size, double s) =>
      Container(
        width: size * s,
        height: size * s,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: homePink,
          shape: BoxShape.circle,
        ),
        child: Text(
          p.initials,
          style: lecturerText(
            14 * s,
            22 * s,
            color: homeRed,
            weight: FontWeight.w600,
          ),
        ),
      );
  Future<void> _preview(LecturerCandidatePreview p) async {
    if (_previewOpen || _closing) return;
    _previewOpen = true;
    _openedCandidate = p.id;
    String? destination;
    try {
      destination = await Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (_) => LecturerCandidateDetailPage(
            candidate: p,
            activity: widget.activity,
            invitationSession: _invitations,
            lecturerUid: widget.lecturerUid,
            invitationStore: widget.invitationStore,
          ),
        ),
      );
    } finally {
      _previewOpen = false;
      _openedCandidate = null;
    }
    if (!mounted || destination == null) return;
    _finish(switch (destination) {
      'Beranda' => LecturerRecommendationDestination.home,
      'Kegiatan' => LecturerRecommendationDestination.activities,
      'Undangan' => LecturerRecommendationDestination.invitations,
      _ => LecturerRecommendationDestination.profile,
    });
  }

  Widget _filter(String label, String? id, double s) => Semantics(
    key: ValueKey('lecturer-filter-${id ?? 'all'}'),
    selected: _role == id,
    button: true,
    child: Padding(
      padding: EdgeInsets.only(right: 8 * s),
      child: Material(
        color: _role == id ? homeRed : homeSurface,
        shape: StadiumBorder(
          side: BorderSide(color: _role == id ? homeRed : homeBorder),
        ),
        child: InkWell(
          onTap: () => setState(() => _role = id),
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 12 * s),
            child: Text(
              label,
              style: lecturerText(
                12 * s,
                18 * s,
                color: _role == id ? Colors.white : homeMuted,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _card(LecturerCandidatePreview p, double s) {
    final matches = p.matchingRoles(widget.activity);
    final roles = matches.where((r) => _role == null || r.id == _role).toList();
    return Container(
      margin: EdgeInsets.only(bottom: 16 * s),
      padding: EdgeInsets.all(16 * s),
      decoration: lecturerCardDecoration(large: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _avatar(p, 44, s),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: lecturerText(
                        16 * s,
                        24 * s,
                        weight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      p.program,
                      style: lecturerText(12 * s, 18 * s, color: homeMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12 * s),
          Text(
            roles.map((r) => r.title).join(' · '),
            style: lecturerText(
              13 * s,
              20 * s,
              color: homeRed,
              weight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(p.skillLabels.join(' · '), style: lecturerText(12 * s, 18 * s)),
          SizedBox(height: 8 * s),
          Text(
            'Skill ${p.skillLabels.take(2).join(' dan ').toLowerCase()} relevan untuk kebutuhan ${roles.first.title.toLowerCase()}.',
            style: lecturerText(14 * s, 22 * s, color: homeMuted),
          ),
          SizedBox(height: 12 * s),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 6 * s),
            decoration: BoxDecoration(
              color: const Color(0xffecf7f1),
              borderRadius: BorderRadius.circular(14 * s),
            ),
            child: Row(
              children: [
                lecturerIcon('check', 14 * s, color: const Color(0xff267b5e)),
                SizedBox(width: 6 * s),
                Expanded(
                  child: Text(
                    'Bersedia untuk ${widget.activity.kind.label.toLowerCase()}',
                    style: lecturerText(
                      12 * s,
                      18 * s,
                      color: const Color(0xff267b5e),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8 * s),
          Row(
            children: [
              lecturerIcon('clock', 16 * s, color: homeMuted),
              SizedBox(width: 8 * s),
              Expanded(
                child: Text(
                  '${p.hoursFor(widget.activity.kind)} jam tersedia per minggu',
                  style: lecturerText(12 * s, 18 * s, color: homeMuted),
                ),
              ),
            ],
          ),
          SizedBox(height: 12 * s),
          lecturerButton(
            'Tinjau kandidat',
            () => _preview(p),
            s,
            inverse: true,
            key: ValueKey('lecturer-candidate-${p.id}'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity,
        s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        padding = MediaQuery.paddingOf(context);
    final shown =
        (widget.lecturerUid == null
                ? lecturerCandidatesFor(a)
                : _realCandidates)
            .where(
              (p) =>
                  _role == null || p.matchingRoles(a).any((r) => r.id == _role),
            )
            .toList();
    Widget gap(double h) => SizedBox(height: h * s);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                20 * s,
                padding.top + 20 * s,
                20 * s,
                8 * s,
              ),
              child: Column(
                children: [
                  const AuthenticatedBrandHeader(
                    role: AuthenticatedHeaderRole.lecturer,
                  ),
                  SizedBox(height: authenticatedHeaderContentGap * s),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke kebutuhan',
                        onPressed: () =>
                            _finish(LecturerRecommendationDestination.edit),
                        style: IconButton.styleFrom(
                          backgroundColor: homeSurface,
                          minimumSize: Size(44 * s, 44 * s),
                        ),
                        icon: lecturerIcon('arrowleft', 20 * s, color: homeInk),
                      ),
                      SizedBox(width: 12 * s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rekomendasi',
                              style: lecturerText(
                                20 * s,
                                27 * s,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                key: const ValueKey('lecturer-recommendations-scroll'),
                padding: EdgeInsets.fromLTRB(24 * s, 16 * s, 24 * s, 24 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Mahasiswa yang sesuai',
                            style: lecturerText(
                              18 * s,
                              24 * s,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: 8 * s),
                        Text(
                          '${shown.length} kandidat',
                          style: lecturerText(12 * s, 18 * s, color: homeMuted),
                        ),
                      ],
                    ),
                    gap(12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filter('Semua', null, s),
                          for (final r in a.roles) _filter(r.title, r.id, s),
                        ],
                      ),
                    ),
                    gap(16),
                    if (_loadingCandidates)
                      const Center(child: CircularProgressIndicator()),
                    if (_candidateError != null) ...[
                      Text(
                        _candidateError!,
                        style: const TextStyle(color: homeRed),
                      ),
                      TextButton(
                        onPressed: () => _loadCandidates(reset: true),
                        child: const Text('Muat ulang rekomendasi'),
                      ),
                    ],
                    if (shown.isEmpty &&
                        !_loadingCandidates &&
                        _candidateError == null) ...[
                      Text(
                        widget.lecturerUid == null
                            ? 'Belum ada mahasiswa contoh yang sesuai'
                            : 'Belum ada mahasiswa yang sesuai',
                        style: lecturerText(
                          18 * s,
                          24 * s,
                          weight: FontWeight.w600,
                        ),
                      ),
                      gap(8),
                      Text(
                        widget.lecturerUid == null
                            ? 'Tinjau kembali skill, periode, jam per minggu, dan metode pada brief. Data contoh memiliki ketersediaan terbatas.'
                            : 'Mahasiswa perlu mengaktifkan izin tampil dan mengisi kesiapan yang sesuai dengan kegiatanmu.',
                        style: lecturerText(14 * s, 22 * s, color: homeMuted),
                      ),
                    ] else
                      for (final p in shown) _card(p, s),
                    if (_hasMore && !_loadingCandidates)
                      TextButton(
                        onPressed: _loadCandidates,
                        child: const Text('Muat lebih banyak'),
                      ),
                  ],
                ),
              ),
            ),
            LecturerNavigation(
              selected: 'Beranda',
              scale: s,
              onSelected: (tab) => _finish(switch (tab) {
                'Beranda' => LecturerRecommendationDestination.home,
                'Kegiatan' => LecturerRecommendationDestination.activities,
                'Undangan' => LecturerRecommendationDestination.invitations,
                _ => LecturerRecommendationDestination.profile,
              }),
            ),
            SizedBox(height: math.max(34 * s, padding.bottom)),
          ],
        ),
      ),
    );
  }
}

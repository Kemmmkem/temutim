import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/lecturer_activity.dart';
import '../widgets/student_navigation.dart';
import '../widgets/authenticated_brand_header.dart';
import '../widgets/lecturer_ui.dart';
import 'lecturer_recommendations_page.dart';

import 'dart:async';

import '../models/activity_membership.dart';
import '../services/faculty_invitation_store.dart';
import '../services/supabase_faculty_invitation_store.dart';

const _activityGreen = Color(0xFF16865A);

class LecturerActivityDetailPage extends StatefulWidget {
  const LecturerActivityDetailPage({
    super.key,
    required this.activity,
    this.onFindStudents,
    this.lecturerUid,
    this.invitationStore,
  });
  final LecturerActivity activity;
  final VoidCallback? onFindStudents;
  final String? lecturerUid;
  final FacultyInvitationStore? invitationStore;
  @override
  State<LecturerActivityDetailPage> createState() =>
      _LecturerActivityDetailPageState();
}

class _LecturerActivityDetailPageState
    extends State<LecturerActivityDetailPage> {
  String _tab = 'Ringkasan';
  List<ActivityMembership> _members = [];
  StreamSubscription<List<ActivityMembership>>? _subscription;
  bool _membersLoading = false;
  String? _membersError;
  @override
  void initState() {
    super.initState();
    _bindMembers();
  }

  void _bindMembers() {
    if (widget.lecturerUid == null) return;
    _membersLoading = true;
    _membersError = null;
    _subscription?.cancel();
    _subscription =
        (widget.invitationStore ??
                SupabaseFacultyInvitationStore(
                  client: Supabase.instance.client,
                ))
            .watchMemberships(widget.lecturerUid!, widget.activity.id)
            .listen(
              (rows) {
                if (mounted) {
                  setState(() {
                    _members = rows;
                    _membersLoading = false;
                    _membersError = null;
                  });
                }
              },
              onError: (Object e) {
                if (mounted) {
                  setState(() {
                    _membersLoading = false;
                    _membersError = e is FacultyInvitationProblem
                        ? e.message
                        : 'Anggota belum dapat dimuat.';
                  });
                }
              },
            );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  double get _s => math.min(MediaQuery.sizeOf(context).width / 390, 1.2);
  TextStyle _style(
    double size,
    double line, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size * _s,
    height: line / size,
    color: color,
    fontWeight: weight,
  );
  Widget _text(
    String value,
    double size,
    double line, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => Text(
    value,
    style: _style(size, line, color: color, weight: weight),
  );
  Widget _icon(String name, double size, {Color color = homeInk}) {
    final asset = switch (name) {
      'arrowleft' => 'needs-arrowleft.png',
      'home' => 'lecturer-house.png',
      'user' => 'lecturer-userround.png',
      _ => 'lecturer-$name.png',
    };
    return Image.asset(
      'assets/temutim/$asset',
      width: size * _s,
      height: size * _s,
      color: color,
      excludeFromSemantics: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activity;
    final roles = a.roles;
    final joined = _members.length;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(a),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24 * _s,
                  16 * _s,
                  24 * _s,
                  24 * _s,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _tabs(joined),
                    SizedBox(height: 18 * _s),
                    if (_tab == 'Ringkasan') ...[
                      _text(a.kind.label, 12, 18, color: homeRed),
                      SizedBox(height: 10 * _s),
                      _text(a.title, 20, 27, weight: FontWeight.w600),
                      SizedBox(height: 10 * _s),
                      _text(a.description, 13, 19, color: homeMuted),
                      SizedBox(height: 18 * _s),
                      _schedule(a),
                      SizedBox(height: 16 * _s),
                      if (!_membersLoading && _membersError == null)
                        _needs(a, roles, joined),
                    ] else ...[
                      _text(
                        'Mahasiswa yang bergabung',
                        18,
                        24,
                        weight: FontWeight.w600,
                      ),
                      SizedBox(height: 12 * _s),
                      if (joined > 0) ...[
                        _text(
                          '$joined mahasiswa sudah bergabung.',
                          14,
                          21,
                          color: homeMuted,
                        ),
                        SizedBox(height: 16 * _s),
                      ],
                      if (joined == 0 &&
                          !_membersLoading &&
                          _membersError == null)
                        _emptyMembers(),
                      for (final member in _members)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            tileColor: homeSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            leading: const Icon(
                              Icons.person_outline_rounded,
                              color: homeRed,
                            ),
                            title: Text(member.studentName),
                            subtitle: Text(
                              member.roleIndex < roles.length
                                  ? roles[member.roleIndex].title
                                  : 'Peran kegiatan',
                            ),
                          ),
                        ),
                    ],
                    if (_membersLoading)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (_membersError != null) ...[
                      Text(
                        _membersError!,
                        style: const TextStyle(color: homeRed),
                      ),
                      TextButton(
                        onPressed: () => setState(_bindMembers),
                        child: const Text('Muat ulang anggota'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            _footer(a),
            _bottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _header(LecturerActivity a) => Padding(
    padding: EdgeInsets.fromLTRB(20 * _s, 20 * _s, 20 * _s, 8 * _s),
    child: Column(
      children: [
        const AuthenticatedBrandHeader(role: AuthenticatedHeaderRole.lecturer),
        SizedBox(height: authenticatedHeaderContentGap * _s),
        Row(
          children: [
            IconButton(
              key: const ValueKey('lecturer-activity-detail-back'),
              tooltip: 'Kembali',
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: homeSurface,
                minimumSize: Size(44 * _s, 44 * _s),
              ),
              icon: lecturerIcon('arrowleft', 20 * _s, color: homeInk),
            ),
            SizedBox(width: 12 * _s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _text('Detail kegiatan', 20, 27, weight: FontWeight.w700),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _tabs(int joined) => Row(
    children: [
      for (final label in ['Ringkasan', 'Anggota ($joined)'])
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: label == 'Ringkasan' ? 8 * _s : 0),
            child: OutlinedButton(
              key: ValueKey('lecturer-detail-tab-$label'),
              onPressed: () => setState(
                () => _tab = label.startsWith('Anggota')
                    ? 'Anggota'
                    : 'Ringkasan',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: homeInk,
                side: const BorderSide(color: homeBorder),
                minimumSize: Size(0, 44 * _s),
                shape: const StadiumBorder(),
                padding: EdgeInsets.zero,
              ),
              child: _text(label, 12, 18, color: homeInk),
            ),
          ),
        ),
    ],
  );

  Widget _schedule(LecturerActivity a) => Container(
    padding: EdgeInsets.all(16 * _s),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(22 * _s),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _text(a.period, 13, 19, weight: FontWeight.w600),
        SizedBox(height: 8 * _s),
        _text('${a.hoursPerWeek} jam / minggu', 12, 18, color: homeMuted),
        SizedBox(height: 4 * _s),
        _text(a.workMode, 12, 18, color: homeMuted),
      ],
    ),
  );

  Widget _needs(
    LecturerActivity a,
    List<ActivityRole> roles,
    int joined,
  ) => Container(
    padding: EdgeInsets.all(16 * _s),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(22 * _s),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _text('Kebutuhan mahasiswa', 14, 20, weight: FontWeight.w600),
        SizedBox(height: 8 * _s),
        _text(
          '$joined / ${a.studentCount} anggota',
          14,
          20,
          weight: FontWeight.w600,
        ),
        SizedBox(height: 10 * _s),
        ClipRRect(
          borderRadius: BorderRadius.circular(8 * _s),
          child: LinearProgressIndicator(
            value: joined / a.studentCount,
            minHeight: 6 * _s,
            backgroundColor: const Color(0xFFE9E9EC),
            valueColor: const AlwaysStoppedAnimation(_activityGreen),
          ),
        ),
        SizedBox(height: 10 * _s),
        for (final (index, role) in roles.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: 6 * _s),
            child: _text(
              widget.lecturerUid == null
                  ? role.title
                  : '${role.title} · ${_members.where((m) => m.roleIndex == index).length} / ${role.quantity}',
              12,
              18,
              color: homeMuted,
            ),
          ),
        _text(
          'Masih membutuhkan ${a.studentCount - joined} mahasiswa.',
          12,
          18,
          color: homeMuted,
        ),
      ],
    ),
  );

  Widget _emptyMembers() => Container(
    padding: EdgeInsets.all(18 * _s),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(20 * _s),
    ),
    child: Row(
      children: [
        _icon('users', 22, color: homeMuted),
        SizedBox(width: 10 * _s),
        Expanded(
          child: _text(
            'Mahasiswa yang menerima undangan akan muncul di sini.',
            13,
            20,
            color: homeMuted,
          ),
        ),
      ],
    ),
  );

  Widget _footer(LecturerActivity a) => Padding(
    padding: EdgeInsets.fromLTRB(24 * _s, 8 * _s, 24 * _s, 12 * _s),
    child: FilledButton(
      key: const ValueKey('lecturer-find-students'),
      onPressed:
          widget.onFindStudents ??
          () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LecturerRecommendationsPage(
                activity: a,
                lecturerUid: widget.lecturerUid,
              ),
            ),
          ),
      style: FilledButton.styleFrom(
        backgroundColor: homeRed,
        foregroundColor: Colors.white,
        minimumSize: Size(0, 48 * _s),
        shape: const StadiumBorder(),
      ),
      child: _text(
        'Cari mahasiswa',
        14,
        22,
        color: Colors.white,
        weight: FontWeight.w600,
      ),
    ),
  );

  Widget _bottomNav() => LecturerNavigation(
    selected: 'Beranda',
    scale: _s,
    onSelected: (tab) => Navigator.pop(context, tab),
  );
}

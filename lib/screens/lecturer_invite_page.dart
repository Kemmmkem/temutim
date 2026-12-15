import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/lecturer_activity.dart';
import '../models/lecturer_candidate_preview.dart';
import '../models/lecturer_invitation_preview.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/student_navigation.dart';
import '../services/faculty_invitation_store.dart';
import '../services/supabase_faculty_invitation_store.dart';
import '../models/faculty_invitation.dart';

class LecturerInvitePage extends StatefulWidget {
  const LecturerInvitePage({
    super.key,
    required this.activity,
    required this.candidate,
    required this.session,
    this.lecturerUid,
    this.invitationStore,
  });
  final LecturerActivity activity;
  final LecturerCandidatePreview candidate;
  final LecturerInvitationPreviewSession session;
  final String? lecturerUid;
  final FacultyInvitationStore? invitationStore;
  @override
  State<LecturerInvitePage> createState() => _LecturerInvitePageState();
}

class _LecturerInvitePageState extends State<LecturerInvitePage> {
  final _message = TextEditingController(), _scroll = ScrollController();
  final _messageKey = GlobalKey();
  String? _roleId, _error;
  bool _confirming = false, _closing = false;
  bool _sending = false;
  FacultyInvitation? _persisted;
  bool get _real => widget.candidate.userId != null;
  LecturerPreviewInvitation? get _pending => _persisted == null
      ? widget.session.pendingFor(widget.activity.id, widget.candidate.id)
      : LecturerPreviewInvitation(
          _persisted!.activity,
          widget.candidate,
          _persisted!.role,
          _persisted!.message,
        );
  List<ActivityRole> get _roles =>
      widget.candidate.matchingRoles(widget.activity);
  ActivityRole? get _role {
    final selected = _roles.where((r) => r.id == _roleId);
    return selected.isEmpty
        ? (_roles.isEmpty ? null : _roles.first)
        : selected.first;
  }

  @override
  void dispose() {
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _finish([String? destination]) {
    if (_closing ||
        _sending ||
        _confirming ||
        !ModalRoute.of(context)!.isCurrent ||
        !Navigator.of(context).canPop()) {
      return;
    }
    _closing = true;
    Navigator.pop(context, destination);
  }

  Widget _text(
    String value,
    double s, {
    double size = 14,
    double line = 22,
    Color color = homeInk,
    bool bold = false,
    TextAlign? align,
  }) => Text(
    value,
    textAlign: align,
    style: lecturerText(
      size * s,
      line * s,
      color: color,
      weight: bold ? FontWeight.w600 : FontWeight.w400,
    ),
  );
  Widget _gap(double h, double s) => SizedBox(height: h * s);
  Widget _action(String title, VoidCallback? callback, double s, {Key? key}) =>
      FilledButton(
        key: key,
        onPressed: _sending ? null : callback,
        style: FilledButton.styleFrom(
          backgroundColor: homeRed,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: Size(0, 44 * s),
          padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 10 * s),
          shape: const StadiumBorder(),
          textStyle: lecturerText(16 * s, 24 * s, weight: FontWeight.w600),
        ),
        child: Text(title, textAlign: TextAlign.center),
      );
  Widget _box(Widget child, double s, {Color color = homeSurface}) => Container(
    padding: EdgeInsets.all(16 * s),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22 * s),
    ),
    child: child,
  );
  Widget _recipient(LecturerCandidatePreview p, double s) => Container(
    constraints: BoxConstraints(minHeight: 92 * s),
    padding: EdgeInsets.all(16 * s),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(22 * s),
    ),
    child: Row(
      children: [
        Container(
          width: 48 * s,
          height: 48 * s,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: homePink,
            shape: BoxShape.circle,
          ),
          child: _text(p.initials, s, size: 16, line: 24, color: homeRed),
        ),
        SizedBox(width: 12 * s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _text(p.name, s, size: 16, line: 24, bold: true),
              _gap(4, s),
              _text(p.program, s, size: 12, line: 18, color: homeMuted),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _brief(LecturerActivity a, double s) => _box(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _text(a.kind.label, s, size: 12, line: 18, color: homeRed),
        _gap(8, s),
        _text(a.title, s, size: 16, line: 24, bold: true),
        _gap(8, s),
        _text(a.period, s, size: 12, line: 18, color: homeMuted),
        _gap(4, s),
        _text(
          '${a.hoursPerWeek} jam / minggu',
          s,
          size: 12,
          line: 18,
          color: homeMuted,
        ),
        _gap(4, s),
        _text(a.workMode, s, size: 12, line: 18, color: homeMuted),
        _gap(4, s),
        _text(
          '${a.studentCount} mahasiswa dibutuhkan',
          s,
          size: 12,
          line: 18,
          color: homeMuted,
        ),
      ],
    ),
    s,
  );

  Future<void> _review() async {
    if (_confirming ||
        _sending ||
        _closing ||
        _pending != null ||
        !widget.activity.isValid ||
        !widget.candidate.eligibleFor(widget.activity) ||
        _role == null) {
      return;
    }
    final message = _message.text.trim(), role = _role!;
    if (message.isEmpty || message.characters.length > 1000) {
      setState(
        () => _error = message.isEmpty
            ? 'Isi pesan terlebih dahulu sebelum melanjutkan.'
            : 'Pesan maksimal 1000 karakter.',
      );
      final target = _messageKey.currentContext;
      if (target != null) {
        await Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
        );
      }
      return;
    }
    FocusScope.of(context).unfocus();
    _confirming = true;
    bool sent = false;
    try {
      sent =
          await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.white,
            barrierColor: homeInk.withValues(alpha: .45),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            builder: (c) {
              final s = math.min(MediaQuery.sizeOf(c).width / 390, 1.2);
              bool closing = false;
              void close(bool send) {
                if (closing || !ModalRoute.of(c)!.isCurrent) return;
                closing = true;
                Navigator.pop(c, send);
              }

              return SizedBox(
                height: MediaQuery.sizeOf(c).height * .93,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24 * s,
                    12 * s,
                    24 * s,
                    math.max(34 * s, MediaQuery.paddingOf(c).bottom),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _text(
                              'Konfirmasi undangan',
                              s,
                              size: 18,
                              line: 24,
                              bold: true,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup konfirmasi undangan',
                            onPressed: () => close(false),
                            icon: lecturerIcon('x', 20 * s),
                          ),
                        ],
                      ),
                      _gap(28, s),
                      _recipient(widget.candidate, s),
                      _gap(16, s),
                      _brief(widget.activity, s),
                      _gap(20, s),
                      _text(
                        'Peran mahasiswa',
                        s,
                        size: 13,
                        line: 20,
                        bold: true,
                      ),
                      _gap(8, s),
                      _text(role.title, s, size: 13, line: 20, color: homeRed),
                      _gap(24, s),
                      _text(
                        'Pesan undangan',
                        s,
                        size: 13,
                        line: 20,
                        bold: true,
                      ),
                      _gap(8, s),
                      _text(message, s, color: homeMuted),
                      _gap(20, s),
                      _text(
                        'Mahasiswa bergabung setelah menerima undangan. Kamu tetap menentukan pilihan.',
                        s,
                        size: 12,
                        line: 18,
                        color: homeMuted,
                      ),
                      _gap(12, s),
                      _text(
                        _real
                            ? 'Undangan akan dikirim ke akun mahasiswa ini.'
                            : 'Simulasi · tidak dikirim ke mahasiswa.',
                        s,
                        size: 12,
                        line: 18,
                        color: homeRed,
                      ),
                      _gap(32, s),
                      _action(
                        _real ? 'Kirim undangan' : 'Kirim undangan contoh',
                        () => close(true),
                        s,
                        key: const ValueKey('lecturer-confirm-invite'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ) ??
          false;
    } finally {
      _confirming = false;
    }
    if (!mounted || !sent) return;
    final studentUid = widget.candidate.userId;
    final lecturerUid =
        widget.lecturerUid ??
        (studentUid == null
            ? null
            : Supabase.instance.client.auth.currentUser?.id);
    if (studentUid != null) {
      if (lecturerUid == null) {
        setState(() => _error = 'Sesi dosen belum tersedia. Masuk kembali.');
        return;
      }
      setState(() {
        _sending = true;
        _error = null;
      });
      try {
        final saved =
            await (widget.invitationStore ??
                    SupabaseFacultyInvitationStore(
                      client: Supabase.instance.client,
                    ))
                .send(
                  lecturerUid: lecturerUid,
                  studentUid: studentUid,
                  activityId: widget.activity.id,
                  expectedRevision: widget.activity.revision,
                  roleIndex: widget.activity.roles.indexWhere(
                    (r) => r.id == role.id,
                  ),
                  message: message,
                );
        if (mounted) setState(() => _persisted = saved);
      } on FacultyInvitationProblem catch (e) {
        if (mounted) setState(() => _error = e.message);
      } catch (_) {
        if (mounted) {
          setState(
            () => _error = 'Undangan belum terkonfirmasi. Coba lagi; undangan tidak akan digandakan.',
          );
        }
      } finally {
        if (mounted) setState(() => _sending = false);
      }
      return;
    }
    final recorded = widget.session.send(
      widget.activity,
      widget.candidate,
      role.id,
      message,
    );
    if (recorded || _pending != null) {
      setState(() => _error = null);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } else {
      setState(
        () => _error =
            'Simulasi belum tersimpan. Tinjau kembali kebutuhan dan pesanmu.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    final s = math.min(MediaQuery.sizeOf(context).width / 390, 1.2),
        padding = MediaQuery.paddingOf(context),
        pending = _pending;
    final a = pending?.activity ?? widget.activity,
        p = pending?.candidate ?? widget.candidate;
    final compatible = a.isValid && p.eligibleFor(a) && _roles.isNotEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xff781d32), homeRed, Color(0xffed8294)],
                  stops: [0, .68, 1],
                ),
              ),
              padding: EdgeInsets.only(top: math.max(44 * s, padding.top)),
              child: Container(
                constraints: BoxConstraints(minHeight: 76 * s),
                padding: EdgeInsets.symmetric(vertical: 12 * s),
                child: Row(
                  children: [
                    SizedBox(width: 16 * s),
                    SizedBox(
                      width: 44 * s,
                      height: 44 * s,
                      child: IconButton(
                        tooltip: 'Kembali ke profil mahasiswa',
                        onPressed: () => _finish(),
                        icon: lecturerIcon(
                          'arrowleft',
                          20 * s,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: _text(
                        pending == null
                            ? 'Undang mahasiswa'
                            : 'Status undangan',
                        s,
                        size: 24,
                        line: 30,
                        color: Colors.white,
                        bold: true,
                      ),
                    ),
                    SizedBox(width: 12 * s),
                    Image.asset(
                      'assets/temutim/robot.png',
                      width: 44 * s,
                      height: 44 * s,
                      excludeFromSemantics: true,
                    ),
                    SizedBox(width: 26 * s),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                key: const ValueKey('lecturer-invite-scroll'),
                padding: EdgeInsets.all(24 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pending == null) ...[
                      _text(
                        'Ajak mahasiswa berkontribusi',
                        s,
                        size: 18,
                        line: 24,
                        bold: true,
                      ),
                      _gap(8, s),
                      _text(
                        'Sampaikan kebutuhan dan perannya sebelum mahasiswa memutuskan untuk bergabung.',
                        s,
                        color: homeMuted,
                      ),
                      _gap(20, s),
                    ],
                    _recipient(p, s),
                    _gap(20, s),
                    if (pending != null) ...[
                      _box(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _text(
                              _real
                                  ? (_persisted?.status ==
                                            FacultyDecision.accepted
                                        ? 'Undangan diterima'
                                        : _persisted?.status ==
                                              FacultyDecision.rejected
                                        ? 'Undangan ditolak'
                                        : 'Menunggu jawaban')
                                  : 'Menunggu jawaban · simulasi',
                              s,
                              size: 16,
                              line: 24,
                              color: homeRed,
                              bold: true,
                            ),
                            _gap(8, s),
                            _text(
                              _real
                                  ? 'Lihat pembaruan keputusan mahasiswa di halaman Undangan.'
                                  : 'Belum ada mahasiswa yang bergabung. Undangan contoh ini tidak dikirim ke akun asli.',
                              s,
                              color: homeMuted,
                            ),
                          ],
                        ),
                        s,
                        color: homePink,
                      ),
                      _gap(20, s),
                    ],
                    _brief(a, s),
                    _gap(24, s),
                    if (pending != null) ...[
                      _text(
                        'Peran mahasiswa',
                        s,
                        size: 13,
                        line: 20,
                        bold: true,
                      ),
                      _gap(8, s),
                      _text(
                        pending.role.title,
                        s,
                        size: 13,
                        line: 20,
                        color: homeRed,
                      ),
                      _gap(24, s),
                      _text(
                        _real ? 'Pesan undangan' : 'Pesan yang disimulasikan',
                        s,
                        size: 13,
                        line: 20,
                        bold: true,
                      ),
                      _gap(8, s),
                      _text(pending.message, s, color: homeMuted),
                    ] else if (!compatible) ...[
                      _text(
                        'Kebutuhan belum sesuai',
                        s,
                        size: 18,
                        line: 24,
                        bold: true,
                      ),
                      _gap(8, s),
                      _text(
                        'Tinjau skill, periode, jam per minggu, dan metode kegiatan sebelum mengundang mahasiswa ini.',
                        s,
                        color: homeMuted,
                      ),
                    ] else ...[
                      _text(
                        'Peran yang ditawarkan',
                        s,
                        size: 13,
                        line: 20,
                        bold: true,
                      ),
                      _gap(10, s),
                      LayoutBuilder(
                        builder: (c, box) => Wrap(
                          spacing: 12 * s,
                          runSpacing: 10 * s,
                          children: [
                            for (final role in _roles)
                              SizedBox(
                                width: (_roles.length == 1
                                    ? box.maxWidth
                                    : (box.maxWidth - 12 * s) / 2),
                                child: Semantics(
                                  key: ValueKey('lecturer-offer-${role.id}'),
                                  selected: _role?.id == role.id,
                                  button: true,
                                  child: Material(
                                    color: _role?.id == role.id
                                        ? homeRed
                                        : homeSurface,
                                    shape: StadiumBorder(
                                      side: BorderSide(
                                        color: _role?.id == role.id
                                            ? homeRed
                                            : homeBorder,
                                      ),
                                    ),
                                    child: InkWell(
                                      customBorder: const StadiumBorder(),
                                      onTap: () =>
                                          setState(() => _roleId = role.id),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 12 * s,
                                          vertical: 12 * s,
                                        ),
                                        child: _text(
                                          role.title,
                                          s,
                                          align: TextAlign.center,
                                          size: 13,
                                          line: 20,
                                          color: _role?.id == role.id
                                              ? Colors.white
                                              : homeMuted,
                                          bold: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _gap(8, s),
                      _text(
                        '${p.hoursFor(a.kind)} jam tersedia per minggu',
                        s,
                        size: 12,
                        line: 18,
                        color: homeMuted,
                      ),
                      _gap(24, s),
                      _text(
                        'Pesan untuk mahasiswa',
                        s,
                        size: 13,
                        line: 20,
                        bold: true,
                      ),
                      _gap(10, s),
                      Semantics(
                        key: _messageKey,
                        label: 'Pesan untuk mahasiswa',
                        child: TextField(
                          key: const ValueKey('lecturer-invite-message'),
                          controller: _message,
                          minLines: 5,
                          maxLines: null,
                          maxLength: 1000,
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                          textCapitalization: TextCapitalization.sentences,
                          style: lecturerText(14 * s, 22 * s),
                          decoration: InputDecoration(
                            hintText: 'Jelaskan kontribusi yang kamu harapkan dan ajak mahasiswa berdiskusi.',
                            hintStyle: lecturerText(
                              14 * s,
                              22 * s,
                              color: homeMuted,
                            ),
                            filled: true,
                            fillColor: homeSurface,
                            contentPadding: EdgeInsets.all(16 * s),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20 * s),
                              borderSide: const BorderSide(color: homeBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20 * s),
                              borderSide: BorderSide(
                                color: _error == null ? homeBorder : homeRed,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(20 * s),
                              borderSide: const BorderSide(color: homeRed),
                            ),
                            counterStyle: lecturerText(
                              11 * s,
                              16 * s,
                              color: homeMuted,
                            ),
                          ),
                        ),
                      ),
                      _gap(8, s),
                      _text(
                        _error ?? 'Pesan membantu mahasiswa memahami ajakanmu.',
                        s,
                        size: 12,
                        line: 18,
                        color: _error == null ? homeMuted : homeRed,
                      ),
                    ],
                    _gap(16, s),
                    _text(
                      _real
                          ? 'Undangan dan keputusan tersimpan di Supabase.'
                          : 'Simulasi · tidak dikirim ke mahasiswa.',
                      s,
                      size: 12,
                      line: 18,
                      color: homeMuted,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24 * s,
                vertical: 16 * s,
              ),
              child: SizedBox(
                width: double.infinity,
                child: pending != null
                    ? _action(
                        'Kembali ke profil mahasiswa',
                        () => _finish(),
                        s,
                        key: const ValueKey('lecturer-return-profile'),
                      )
                    : compatible
                    ? _action(
                        'Tinjau undangan',
                        _review,
                        s,
                        key: const ValueKey('lecturer-review-invite'),
                      )
                    : _action(
                        'Kembali ke profil mahasiswa',
                        () => _finish(),
                        s,
                      ),
              ),
            ),
            if (!keyboardVisible)
              LecturerNavigation(
                selected: pending == null ? 'Kegiatan' : 'Undangan',
                onSelected: _finish,
                scale: s,
              ),
            if (!keyboardVisible)
              SizedBox(height: math.max(34 * s, padding.bottom)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/lecturer_invitation_preview.dart';
import '../services/account_service.dart';
import '../widgets/lecturer_ui.dart';
import '../widgets/student_navigation.dart';
import '../widgets/faculty_invitation_list.dart';
import '../services/faculty_invitation_store.dart';
import '../widgets/authenticated_brand_header.dart';

class LecturerInvitationsPage extends StatefulWidget {
  const LecturerInvitationsPage({
    super.key,
    required this.user,
    required this.session,
    this.preview = false,
    this.store,
  });
  final AccountUser user;
  final LecturerInvitationPreviewSession session;
  final bool preview;
  final FacultyInvitationStore? store;
  @override
  State<LecturerInvitationsPage> createState() =>
      _LecturerInvitationsPageState();
}

class _LecturerInvitationsPageState extends State<LecturerInvitationsPage> {
  String _tab = 'Terkirim';
  @override
  Widget build(BuildContext context) {
    if (!widget.user.isLecturer || !widget.user.emailVerified) {
      return const Scaffold(
        body: Center(
          child: Text('Halaman ini memerlukan akun dosen terverifikasi.'),
        ),
      );
    }
    final s = (MediaQuery.sizeOf(context).width / 390)
        .clamp(.8, 1.2)
        .toDouble();
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: SafeArea(
        top: false,
        child: LecturerNavigation(
          selected: 'Undangan',
          scale: s,
          onSelected: (tab) {
            if (tab != 'Undangan') Navigator.pop(context, tab);
          },
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: widget.session,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(20, 32, 20, 24 * s),
            children: [
              const AuthenticatedBrandHeader(
                role: AuthenticatedHeaderRole.lecturer,
              ),
              const SizedBox(height: authenticatedHeaderContentGap),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Undangan',
                    style: lecturerText(18, 26, weight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: homeSurface,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    for (final tab in ['Masuk', 'Terkirim'])
                      Expanded(
                        child: TextButton(
                          onPressed: () => setState(() => _tab = tab),
                          style: TextButton.styleFrom(
                            backgroundColor: _tab == tab
                                ? Colors.white
                                : Colors.transparent,
                            foregroundColor: _tab == tab ? homeRed : homeMuted,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(tab),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(
                _tab == 'Terkirim'
                    ? 'Bangun kolaborasi bersama.'
                    : 'Ada ajakan kolaborasi?',
                style: lecturerText(
                  26,
                  34,
                  weight: FontWeight.w700,
                ).copyWith(fontFamily: 'Inter'),
              ),
              const SizedBox(height: 8),
              Text(
                _tab == 'Terkirim'
                    ? 'Pantau undangan mahasiswa untuk kegiatanmu.'
                    : 'Lihat undangan kolaborasi yang ditujukan untukmu.',
                style: lecturerText(14, 22, color: homeMuted),
              ),
              const SizedBox(height: 26),
              if (_tab == 'Terkirim' && !widget.preview)
                FacultyInvitationList(
                  uid: widget.user.uid,
                  lecturer: true,
                  store: widget.store,
                )
              else if (_tab == 'Terkirim' && widget.session.sent.isNotEmpty)
                for (final invitation in widget.session.sent) ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: lecturerCardDecoration(large: true),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: homePink,
                              foregroundColor: homeRed,
                              child: Text(invitation.candidate.initials),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    invitation.candidate.name,
                                    style: lecturerText(
                                      16,
                                      24,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${invitation.candidate.program} · UPI',
                                    style: lecturerText(
                                      12,
                                      18,
                                      color: homeMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Diundang untuk',
                          style: lecturerText(12, 18, color: homeMuted),
                        ),
                        Text(
                          invitation.activity.title,
                          style: lecturerText(20, 28, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        Chip(
                          label: Text('Peran · ${invitation.role.title}'),
                          backgroundColor: homePink,
                          side: BorderSide.none,
                          labelStyle: lecturerText(12, 18, color: homeRed),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          invitation.message,
                          style: lecturerText(14, 22, color: homeMuted),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Pratinjau undangan · data contoh',
                          style: lecturerText(12, 18, color: homeMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ]
              else
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: lecturerCardDecoration(large: true),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.mail_outline_rounded,
                        size: 36,
                        color: homeRed,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _tab == 'Terkirim'
                            ? 'Belum ada undangan terkirim'
                            : 'Belum ada undangan masuk',
                        style: lecturerText(16, 24, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _tab == 'Terkirim'
                            ? 'Pilih mahasiswa dari rekomendasi kegiatan untuk membuat undangan.'
                            : 'Undangan masuk untuk dosen belum tersedia.',
                        textAlign: TextAlign.center,
                        style: lecturerText(13, 20, color: homeMuted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

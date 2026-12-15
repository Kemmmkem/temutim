import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/team_invitation.dart';
import '../services/supabase_team_invitation_store.dart';
import '../services/team_invitation_store.dart';
import 'student_navigation.dart';

class TeamInvitationList extends StatefulWidget {
  const TeamInvitationList({
    super.key,
    required this.uid,
    required this.sent,
    this.store,
  });

  final String uid;
  final bool sent;
  final TeamInvitationStore? store;

  @override
  State<TeamInvitationList> createState() => _TeamInvitationListState();
}

class _TeamInvitationListState extends State<TeamInvitationList> {
  late TeamInvitationStore _store;
  late Stream<List<TeamInvitation>> _stream;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant TeamInvitationList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid ||
        oldWidget.sent != widget.sent ||
        oldWidget.store != widget.store) {
      _bind();
    }
  }

  void _bind() {
    _store =
        widget.store ??
        SupabaseTeamInvitationStore(client: Supabase.instance.client);
    _stream = widget.sent
        ? _store.watchSent(widget.uid)
        : _store.watchIncoming(widget.uid);
  }

  Future<void> _decide(TeamInvitation item, bool accept) async {
    if (_busyId != null) return;
    setState(() => _busyId = item.id);
    try {
      await _store.decide(invitationId: item.id, accept: accept);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Undangan diterima. Kamu sudah masuk ke tim ${item.teamName}.'
                : 'Undangan ditolak.',
          ),
        ),
      );
    } on TeamInvitationProblem catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<TeamInvitation>>(
    stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting &&
          !snapshot.hasData) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: CircularProgressIndicator(color: homeRed),
          ),
        );
      }
      if (snapshot.hasError) {
        return _StateCard(
          title: 'Inbox belum dapat dimuat',
          body: snapshot.error is TeamInvitationProblem
              ? (snapshot.error! as TeamInvitationProblem).message
              : 'Periksa koneksi dan pastikan migrasi undangan sudah dijalankan.',
          icon: Icons.cloud_off_outlined,
        );
      }
      final items = snapshot.data ?? const <TeamInvitation>[];
      if (items.isEmpty) {
        return _StateCard(
          title: widget.sent
              ? 'Belum ada undangan terkirim'
              : 'Belum ada undangan masuk',
          body: widget.sent
              ? 'Undangan yang kamu kirim ke kandidat akan tampil di sini.'
              : 'Saat pemilik tim mengundangmu, ajakannya akan tampil di sini.',
          icon: Icons.mail_outline_rounded,
        );
      }
      return Column(
        children: [
          for (final item in items) ...[
            _InvitationCard(
              item: item,
              sent: widget.sent,
              busy: _busyId == item.id,
              onAccept: () => _decide(item, true),
              onReject: () => _decide(item, false),
            ),
            const SizedBox(height: 12),
          ],
        ],
      );
    },
  );
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    required this.item,
    required this.sent,
    required this.busy,
    required this.onAccept,
    required this.onReject,
  });
  final TeamInvitation item;
  final bool sent, busy;
  final VoidCallback onAccept, onReject;

  String get _status => switch (item.status) {
    TeamInvitationStatus.pending => 'Menunggu',
    TeamInvitationStatus.accepted => 'Diterima',
    TeamInvitationStatus.rejected => 'Ditolak',
  };

  Color get _statusColor => switch (item.status) {
    TeamInvitationStatus.pending => const Color(0xFFA45151),
    TeamInvitationStatus.accepted => const Color(0xFF16855B),
    TeamInvitationStatus.rejected => homeMuted,
  };

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: homeCardDecoration(large: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF1F4),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.group_outlined, color: homeRed),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sent ? item.recipientName : item.senderName,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: homeInk,
                    ),
                  ),
                  Text(
                    sent ? item.recipientProgramStudyId : 'Mengundangmu ke tim',
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 12,
                      color: homeMuted,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _status,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _statusColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          item.teamName,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: homeInk,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          item.competitionName,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            color: homeMuted,
          ),
        ),
        if (item.neededSkills.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: item.neededSkills
                .take(4)
                .map(
                  (skill) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4F6),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 11,
                        color: homeRed,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        if (!sent && item.pending) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onReject,
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : onAccept,
                  style: FilledButton.styleFrom(backgroundColor: homeRed),
                  child: busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Terima'),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.title,
    required this.body,
    required this.icon,
  });
  final String title, body;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        Icon(icon, color: homeRed, size: 30),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: homeInk,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            height: 1.5,
            color: homeMuted,
          ),
        ),
      ],
    ),
  );
}

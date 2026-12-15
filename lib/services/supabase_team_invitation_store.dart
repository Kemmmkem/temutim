import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/team_invitation.dart';
import '../models/team_member.dart';
import 'team_invitation_store.dart';

class SupabaseTeamInvitationStore implements TeamInvitationStore {
  SupabaseTeamInvitationStore({required SupabaseClient client})
    // ignore: prefer_initializing_formals
    : _client = client;

  final SupabaseClient _client;

  String _uid() {
    final user = _client.auth.currentUser;
    if (user == null || user.emailConfirmedAt == null) {
      throw const TeamInvitationProblem(
        'Masuk dan verifikasi email kampusmu terlebih dahulu.',
      );
    }
    return user.id;
  }

  @override
  Future<TeamInvitation> send({
    required String teamNeedId,
    required String recipientUserId,
  }) async {
    _uid();
    if (teamNeedId.isEmpty || recipientUserId.isEmpty) {
      throw const TeamInvitationProblem('Tim atau kandidat belum tersedia.');
    }
    try {
      final result = await _client.rpc(
        'send_team_invitation',
        params: {
          'p_team_need_id': teamNeedId,
          'p_recipient_user_id': recipientUserId,
        },
      );
      return TeamInvitation.fromDatabaseRow(_rpcRow(result));
    } on PostgrestException catch (error) {
      throw teamInvitationProblemFromPostgrest(error);
    } on TimeoutException {
      throw const TeamInvitationProblem(
        'Undangan belum terkirim. Periksa koneksi lalu coba lagi.',
      );
    } catch (error) {
      if (error is TeamInvitationProblem) rethrow;
      throw const TeamInvitationProblem(
        'Undangan belum terkirim. Coba lagi sebentar.',
      );
    }
  }

  @override
  Future<TeamInvitation> decide({
    required String invitationId,
    required bool accept,
  }) async {
    _uid();
    try {
      final result = await _client.rpc(
        'decide_team_invitation',
        params: {
          'p_invitation_id': invitationId,
          'p_decision': accept ? 'accepted' : 'rejected',
        },
      );
      return TeamInvitation.fromDatabaseRow(_rpcRow(result));
    } on PostgrestException catch (error) {
      throw teamInvitationProblemFromPostgrest(error);
    } catch (error) {
      if (error is TeamInvitationProblem) rethrow;
      throw const TeamInvitationProblem(
        'Keputusan undangan belum tersimpan. Coba lagi.',
      );
    }
  }

  @override
  Stream<List<TeamInvitation>> watchIncoming(String uid) =>
      _watchInvitations(column: 'recipient_user_id', uid: uid);

  @override
  Stream<List<TeamInvitation>> watchSent(String uid) =>
      _watchInvitations(column: 'sender_user_id', uid: uid);

  Stream<List<TeamInvitation>> _watchInvitations({
    required String column,
    required String uid,
  }) async* {
    if (_uid() != uid) {
      throw const TeamInvitationProblem('Sesi akun undangan tidak sesuai.');
    }
    try {
      yield* _client
          .from('team_invitations')
          .stream(primaryKey: ['id'])
          .eq(column, uid)
          .order('created_at', ascending: false)
          .map(
            (rows) => rows
                .map(TeamInvitation.fromDatabaseRow)
                .toList(growable: false),
          );
    } on PostgrestException catch (error) {
      throw teamInvitationProblemFromPostgrest(error);
    }
  }

  @override
  Stream<List<TeamMember>> watchMembers(String teamNeedId) async* {
    _uid();
    try {
      yield* _client
          .from('team_members')
          .stream(primaryKey: ['team_need_id', 'user_id'])
          .eq('team_need_id', teamNeedId)
          .order('joined_at')
          .map(
            (rows) =>
                rows.map(TeamMember.fromDatabaseRow).toList(growable: false),
          );
    } on PostgrestException catch (error) {
      throw teamInvitationProblemFromPostgrest(error);
    }
  }
}

Map<String, dynamic> _rpcRow(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  if (value is List && value.isNotEmpty && value.first is Map) {
    return Map<String, dynamic>.from(value.first as Map);
  }
  throw const TeamInvitationProblem(
    'Supabase tidak mengembalikan data undangan yang valid.',
  );
}

/// Public so the database error contract can be regression tested without
/// depending on the Supabase HTTP client's response parsing.
TeamInvitationProblem teamInvitationProblemFromPostgrest(
  PostgrestException error,
) {
  final message = error.message.toLowerCase();
  if (error.code == '23505') {
    return const TeamInvitationProblem(
      'Kandidat ini sudah pernah diundang ke tim tersebut.',
    );
  }
  if (error.code == '42501') {
    return const TeamInvitationProblem(
      'Akun ini tidak memiliki akses untuk mengubah undangan tersebut.',
    );
  }
  if (message.contains('team is full')) {
    return const TeamInvitationProblem(
      'Tim sudah penuh. Ubah kebutuhan anggota sebelum mengundang lagi.',
    );
  }
  if (message.contains('already a member')) {
    return const TeamInvitationProblem(
      'Mahasiswa ini sudah menjadi anggota tim.',
    );
  }
  if (message.contains('cannot invite yourself')) {
    return const TeamInvitationProblem(
      'Kamu tidak dapat mengundang akun sendiri.',
    );
  }
  if (error.code == 'P0002' && message.contains('sender student profile')) {
    return const TeamInvitationProblem(
      'Profilmu belum tersedia untuk mengirim undangan. Simpan ulang profil lalu coba lagi.',
    );
  }
  if (error.code == 'P0002' && message.contains('recipient profile')) {
    return const TeamInvitationProblem(
      'Kandidat ini sudah tidak aktif atau profilnya belum tersedia.',
    );
  }
  if (error.code == 'P0002' && message.contains('student profile')) {
    return const TeamInvitationProblem(
      'Profil mahasiswa belum tersedia. Simpan profil lalu coba lagi.',
    );
  }
  if (error.code == 'PGRST202' ||
      error.code == 'PGRST204' ||
      error.code == 'PGRST205' ||
      error.code == '42P01' ||
      error.code == '42883') {
    return const TeamInvitationProblem(
      'Fitur undangan belum aktif. Jalankan migrasi undangan tim terbaru di Supabase.',
    );
  }
  return TeamInvitationProblem(
    'Supabase menolak undangan (${error.code ?? 'tanpa kode'}). Coba lagi.',
  );
}

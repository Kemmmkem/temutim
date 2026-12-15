import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:temutim/models/team_invitation.dart';
import 'package:temutim/services/supabase_team_invitation_store.dart';
import 'package:temutim/services/team_invitation_store.dart';

const _uid = '10000000-0000-4000-8000-000000000001';

void main() {
  test('rejects invitation operations without a verified session', () async {
    final client = SupabaseClient(
      'https://temutim-test.supabase.co',
      'public-test-key',
    );
    addTearDown(client.dispose);
    final store = SupabaseTeamInvitationStore(client: client);

    await expectLater(
      store.send(teamNeedId: 'need-1', recipientUserId: 'recipient-1'),
      throwsA(
        isA<TeamInvitationProblem>().having(
          (problem) => problem.message,
          'message',
          contains('Masuk dan verifikasi'),
        ),
      ),
    );
  });

  test('send and decide use guarded RPC parameters and decode rows', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://temutim-test.supabase.co',
      'public-test-key',
      authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/auth/v1/signup')) {
          return http.Response(
            jsonEncode({
              'access_token': 'test-access-token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'refresh_token': 'test-refresh-token',
              'user': _user(),
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path.contains('/rest/v1/rpc/')) {
          requests.add(request);
          final accepted = request.url.path.endsWith('/decide_team_invitation');
          return http.Response(
            jsonEncode([_invitationRow(accepted: accepted)]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        return http.Response('not found', 404);
      }),
    );
    addTearDown(client.dispose);
    await client.auth.signUp(email: 'student@upi.edu', password: 'rahasia-123');
    final store = SupabaseTeamInvitationStore(client: client);

    late TeamInvitation sent;
    late TeamInvitation accepted;
    try {
      sent = await store.send(
        teamNeedId: 'need-1',
        recipientUserId: 'recipient-1',
      );
      accepted = await store.decide(invitationId: 'invitation-1', accept: true);
    } on TeamInvitationProblem catch (error) {
      fail(
        '${error.message}; requests: '
        '${requests.map((request) => request.url.path).join(', ')}',
      );
    }

    expect(sent.status, TeamInvitationStatus.pending);
    expect(accepted.status, TeamInvitationStatus.accepted);
    expect(jsonDecode(requests[0].body), {
      'p_team_need_id': 'need-1',
      'p_recipient_user_id': 'recipient-1',
    });
    expect(jsonDecode(requests[1].body), {
      'p_invitation_id': 'invitation-1',
      'p_decision': 'accepted',
    });
  });

  test('send explains when the recipient profile is unavailable', () {
    final problem = teamInvitationProblemFromPostgrest(
      const PostgrestException(
        code: 'P0002',
        message: 'recipient profile is not available',
      ),
    );

    expect(problem.message, contains('tidak aktif'));
  });
}

class _MemoryStorage extends GotrueAsyncStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async => _values.remove(key);
}

Map<String, dynamic> _user() => {
  'id': _uid,
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': 'student@upi.edu',
  'email_confirmed_at': '2026-11-17T08:00:00Z',
  'created_at': '2026-11-17T08:00:00Z',
  'updated_at': '2026-11-17T08:00:00Z',
  'app_metadata': {
    'provider': 'email',
    'providers': ['email'],
  },
  'user_metadata': {'full_name': 'Student'},
};

Map<String, dynamic> _invitationRow({required bool accepted}) => {
  'id': 'invitation-1',
  'team_need_id': 'need-1',
  'sender_user_id': _uid,
  'recipient_user_id': 'recipient-1',
  'sender_name': 'Student',
  'recipient_name': 'Recipient',
  'recipient_program_study_id': 'bisnis-digital',
  'team_name': 'Tim Nusantara',
  'competition_name': 'Business Case',
  'needed_role': 'Riset & analisis',
  'needed_skills': ['Riset'],
  'status': accepted ? 'accepted' : 'pending',
  'created_at': '2026-11-17T08:00:00.000Z',
  'updated_at': '2026-11-17T09:00:00.000Z',
  'decided_at': accepted ? '2026-11-17T09:00:00.000Z' : null,
};

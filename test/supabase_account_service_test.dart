import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:temutim/models/account_role.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/supabase_account_service.dart';

const _userId = '10000000-0000-4000-8000-000000000001';
const _email = 'kemal@upi.edu';

void main() {
  group('AccountRole.fromDatabaseValue', () {
    test('maps the three server-managed roles', () {
      expect(AccountRole.fromDatabaseValue('student'), AccountRole.student);
      expect(AccountRole.fromDatabaseValue('lecturer'), AccountRole.lecturer);
      expect(AccountRole.fromDatabaseValue('admin'), AccountRole.admin);
    });

    test('rejects unknown or missing server roles', () {
      expect(AccountRole.fromDatabaseValue('owner'), isNull);
      expect(AccountRole.fromDatabaseValue(null), isNull);
    });
  });

  group('SupabaseAccountService', () {
    test('signup always creates a student and sends no role claim', () async {
      http.Request? signupRequest;
      final client = SupabaseClient(
        'https://temutim-test.supabase.co',
        'test-public-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/signup')) {
            signupRequest = request;
            return http.Response(
              jsonEncode(_user(email: _email, confirmedAt: null)),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('not found', 404);
        }),
      );

      final result = await SupabaseAccountService(client: client)
          .registerStudent(
            name: '  Muhammad Kemal ',
            email: ' KEMAL@UPI.EDU ',
            password: 'rahasia-123',
          );

      expect(result.user.role, AccountRole.student);
      expect(result.user.email, _email);
      final body = jsonDecode(signupRequest!.body) as Map<String, dynamic>;
      expect(body['email'], _email);
      final metadata = body['data'] as Map<String, dynamic>;
      expect(metadata['full_name'], 'Muhammad Kemal');
      expect(
        metadata['verification_proof'],
        isA<String>().having((v) => v.length, 'length', 64),
      );
      expect(metadata.containsKey('role'), isFalse);
    });

    test('lecturer signup requests server enrollment without client role claim', () async {
      http.Request? signupRequest;
      final lecturer = {
        ..._user(),
        'user_metadata': {
          'full_name': 'Dosen Contoh',
          'requested_lecturer_nip': '123456789012345678',
        },
      };
      final client = SupabaseClient(
        'https://temutim-test.supabase.co',
        'test-public-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/signup')) {
            signupRequest = request;
            return http.Response(
              jsonEncode({
                'access_token': 'test-access-token',
                'token_type': 'bearer',
                'expires_in': 3600,
                'refresh_token': 'test-refresh-token',
                'user': lecturer,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('/rest/v1/app_user_roles')) {
            return http.Response(
              '[{"role":"student"}]',
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          if (request.url.path.endsWith('/rest/v1/rpc/enroll_lecturer')) {
            return http.Response(
              '{"user_id":"$_userId","full_name":"Dosen Contoh","nip":"123456789012345678"}',
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          return http.Response('not found', 404);
        }),
      );

      final result = await SupabaseAccountService(client: client)
          .registerLecturer(
            name: 'Dosen Contoh',
            nip: '123456789012345678',
            email: _email,
            password: 'rahasia-123',
          );

      expect(result.user.role, AccountRole.lecturer);
      expect(result.user.nip, '123456789012345678');
      final body = jsonDecode(signupRequest!.body) as Map<String, dynamic>;
      final metadata = body['data'] as Map<String, dynamic>;
      expect(metadata['full_name'], 'Dosen Contoh');
      expect(metadata['requested_lecturer_nip'], '123456789012345678');
      expect(
        metadata['verification_proof'],
        isA<String>().having((v) => v.length, 'length', 64),
      );
      expect(metadata.containsKey('role'), isFalse);
    });

    test(
      'signup can resend confirmation before an auth session exists',
      () async {
        http.Request? resendRequest;
        final client = SupabaseClient(
          'https://temutim-test.supabase.co',
          'test-public-key',
          authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('/auth/v1/signup')) {
              return http.Response(
                jsonEncode(_user(email: _email, confirmedAt: null)),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            if (request.url.path.endsWith('/auth/v1/resend')) {
              resendRequest = request;
              return http.Response(
                '{}',
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response('not found', 404);
          }),
        );
        final service = SupabaseAccountService(client: client);

        await service.registerStudent(
          name: 'Muhammad Kemal',
          email: _email,
          password: 'rahasia-123',
        );
        await service.sendVerification();

        final resendBody =
            jsonDecode(resendRequest!.body) as Map<String, dynamic>;
        expect(resendBody['type'], 'signup');
        expect(resendBody['email'], _email);
      },
    );

    test('student cannot enter through the lecturer sign-in route', () async {
      final client = SupabaseClient(
        'https://temutim-test.supabase.co',
        'test-public-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({
                'access_token': 'test-access-token',
                'token_type': 'bearer',
                'expires_in': 3600,
                'refresh_token': 'test-refresh-token',
                'user': _user(email: _email),
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('/rest/v1/app_user_roles')) {
            return http.Response(
              '[{"role":"student"}]',
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          if (request.url.path.endsWith('/auth/v1/logout')) {
            return http.Response('', 204);
          }
          return http.Response('not found', 404);
        }),
      );

      await expectLater(
        SupabaseAccountService(client: client)
            .signIn(email: _email, password: 'rahasia-123', lecturer: true),
        throwsA(
          isA<AccountProblem>().having(
            (problem) => problem.code,
            'code',
            'lecturer-access-required',
          ),
        ),
      );
    });

    test('student cannot enter through the admin sign-in route', () async {
      final client = SupabaseClient(
        'https://temutim-test.supabase.co',
        'test-public-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/auth/v1/token')) {
            return http.Response(
              jsonEncode({
                'access_token': 'test-access-token',
                'token_type': 'bearer',
                'expires_in': 3600,
                'refresh_token': 'test-refresh-token',
                'user': _user(email: _email),
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('/rest/v1/app_user_roles')) {
            return http.Response(
              '[{"role":"student"}]',
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          if (request.url.path.endsWith('/auth/v1/logout')) {
            return http.Response('', 204);
          }
          return http.Response('not found', 404);
        }),
      );

      await expectLater(
        SupabaseAccountService(client: client)
            .signInAdmin(email: _email, password: 'rahasia-123'),
        throwsA(
          isA<AccountProblem>().having(
            (problem) => problem.code,
            'code',
            'admin-access-required',
          ),
        ),
      );
    });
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

Map<String, dynamic> _user({
  String email = _email,
  String? confirmedAt = '2026-10-22T10:00:00Z',
}) => {
  'id': _userId,
  'aud': 'authenticated',
  'role': 'authenticated',
  'email': email,
  'email_confirmed_at': confirmedAt,
  'created_at': '2026-10-20T10:00:00Z',
  'updated_at': '2026-10-20T10:00:00Z',
  'app_metadata': {
    'provider': 'email',
    'providers': ['email'],
  },
  'user_metadata': {'full_name': 'Muhammad Kemal'},
};

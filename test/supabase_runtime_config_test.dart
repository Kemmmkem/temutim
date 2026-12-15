import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/supabase_runtime_config.dart';

void main() {
  test('rejects missing public Supabase settings with actionable message', () {
    expect(
      () => const SupabaseRuntimeConfig(url: '', publishableKey: '').validate(),
      throwsA(
        isA<SupabaseConfigurationProblem>().having(
          (dynamic problem) => problem.message,
          'message',
          contains('SUPABASE_URL'),
        ),
      ),
    );
  });

  test('rejects invalid endpoint and secret-key values', () {
    expect(
      () => const SupabaseRuntimeConfig(
        url: 'http://localhost:54321',
        publishableKey: 'sb_secret_do_not_ship',
      ).validate(),
      throwsA(isA<SupabaseConfigurationProblem>()),
    );
  });

  test('accepts HTTP only for local Supabase endpoints', () {
    for (final url in [
      'http://127.0.0.1:54321',
      'http://localhost:54321',
      'http://10.0.2.2:54321',
    ]) {
      expect(
        () => SupabaseRuntimeConfig(
          url: url,
          publishableKey: 'sb_publishable_local',
        ).validate(),
        returnsNormally,
        reason: url,
      );
    }
  });

  test('rejects insecure non-local Supabase endpoint', () {
    expect(
      () => const SupabaseRuntimeConfig(
        url: 'http://supabase.example.com',
        publishableKey: 'sb_publishable_example',
      ).validate(),
      throwsA(isA<SupabaseConfigurationProblem>()),
    );
  });

  test('accepts HTTPS URL and publishable key', () {
    expect(
      () => const SupabaseRuntimeConfig(
        url: 'https://project.supabase.co',
        publishableKey: 'sb_publishable_example',
      ).validate(),
      returnsNormally,
    );
  });
}


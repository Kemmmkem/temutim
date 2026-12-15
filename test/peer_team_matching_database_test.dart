import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('peer team matching uses student profiles, not lecturer readiness', () {
    final migration = File(
      'supabase/migrations/202611240001_peer_team_matching_profiles.sql',
    );

    expect(migration.existsSync(), isTrue);
    final sql = migration.readAsStringSync();
    expect(sql, contains('create or replace function public.find_team_candidates'));
    expect(sql, contains('from public.student_profiles as profiles'));
    expect(sql, isNot(contains('join public.student_directory as directory')));
    expect(sql, contains('v_recipient public.student_profiles'));
    expect(
      sql,
      contains(
        'select * into v_recipient from public.student_profiles',
      ),
    );
  });
}

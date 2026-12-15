import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:temutim/models/student_profile.dart';
import 'package:temutim/models/team_need.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/profile_repository.dart';
import 'package:temutim/services/portfolio_reader.dart';
import 'package:temutim/services/student_directory_repository.dart';
import 'package:temutim/services/team_repository.dart';

void main() {
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      'https://temutim-test.supabase.co',
      'public-test-key',
    );
  });
  tearDown(() async => client.dispose());

  test('profile repository rejects reads without a verified session', () async {
    await expectLater(
      SupabaseProfileRepository(client: client).load('student-1'),
      throwsA(isA<ProfileProblem>()),
    );
  });

  test('team repository rejects reads without a verified session', () async {
    await expectLater(
      SupabaseTeamRepository(client: client).load('student-1'),
      throwsA(isA<TeamProblem>()),
    );
  });

  test(
    'readiness repository rejects directory access without a session',
    () async {
      await expectLater(
        SupabaseStudentDirectoryRepository(client: client).findEligible(),
        throwsA(isA<DirectoryProblem>()),
      );
    },
  );

  test(
    'private file reader rejects reads without a verified session',
    () async {
      const user = AccountUser(
        uid: 'student-1',
        email: 'student@upi.edu',
        name: 'Student',
        emailVerified: true,
        isLecturer: false,
      );
      await expectLater(
        SupabasePortfolioReader(client: client).read(user, {
          'bucket': 'portfolios',
          'path': 'student-1/${'a' * 32}.png',
          'name': 'Portofolio.png',
          'size': 1,
          'contentType': 'image/png',
        }),
        throwsA(isA<ProfileProblem>()),
      );
    },
  );
}

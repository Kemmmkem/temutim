import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/admin_dashboard_metrics.dart';

void main() {
  test('decodes Supabase admin aggregate metrics', () {
    final metrics = AdminDashboardMetrics.fromDatabase({
      'schema_version': 1,
      'updated_at': '2026-10-25T02:00:00.000Z',
      'metrics': {
        'profiles': {
          'total': 3,
          'complete': 2,
          'byProgram': {'bisnis-digital': 3},
          'bySkill': {'riset': 2},
          'byInterest': {'karya-ilmiah': 1},
        },
        'readiness': {
          'active': 2,
          'byActivityType': {'scientific': 2},
        },
        'collaboration': {
          'teamNeeds': 1,
          'lecturerActivities': 2,
          'requestedPositions': 7,
          'filledPositions': 3,
          'uniqueStudents': 3,
        },
        'invitations': {'pending': 1, 'accepted': 2},
        'competitions': {
          'total': 4,
          'byStatus': {'published': 3, 'draft': 1},
          'byCategory': {'Teknologi': 4},
        },
      },
    });

    expect(metrics.profiles.total, 3);
    expect(metrics.profiles.complete, 2);
    expect(metrics.readiness.byActivityType['scientific'], 2);
    expect(metrics.collaboration.openPositions, 4);
    expect(metrics.invitations['accepted'], 2);
    expect(metrics.competitions.published, 3);
    expect(metrics.updatedAt, DateTime.utc(2026, 10, 25, 2));
  });

  test('rejects malformed or unsupported Supabase aggregate data', () {
    expect(
      () => AdminDashboardMetrics.fromDatabase({'schema_version': 9}),
      throwsA(isA<FormatException>()),
    );
  });
}

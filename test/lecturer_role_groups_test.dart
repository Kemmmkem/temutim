import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/lecturer_activity.dart';

LecturerActivity grouped({
  ActivityKind kind = ActivityKind.community,
  int total = 7,
  List<ActivityRole>? roles,
}) => LecturerActivity(
  id: 'grouped',
  kind: kind,
  title: 'Literasi digital',
  description: 'Mendampingi masyarakat.',
  studentCount: total,
  startDate: DateTime.utc(2026, 11, 2),
  hoursPerWeek: kind.hours.first,
  workMode: 'Hybrid',
  roleGroups:
      roles ??
      [
        ActivityRole.custom(
          id: 'r1',
          title: 'Pendamping',
          quantity: 3,
          skillIds: ['komunikasi', 'public-speaking'],
        ),
        ActivityRole.custom(
          id: 'r2',
          title: 'Materi edukasi',
          quantity: 2,
          skillIds: ['desain-grafis'],
        ),
        ActivityRole.custom(
          id: 'r3',
          title: 'Dokumentasi',
          quantity: 2,
          skillIds: ['dokumentasi'],
        ),
      ],
);
void main() {
  test('Both activity kinds accept7students allocated3+2+2 and serialize explicit roles', () {
    for (final kind in ActivityKind.values) {
      final a = grouped(kind: kind);
      expect(a.isValid, true);
      expect(a.content['schemaVersion'], 2);
      expect(a.content['roles'][0]['quantity'], 3);
      expect(a.content.containsKey('roleIds'), false);
      expect(a.roles.length, 3);
    }
  });
  test('One role can represent all7students; invalid totals and unknown skills rejected', () {
    expect(
      grouped(
        roles: [
          ActivityRole.custom(
            id: 'r',
            title: 'Pendamping',
            quantity: 7,
            skillIds: ['komunikasi'],
          ),
        ],
      ).isValid,
      true,
    );
    expect(grouped(total: 6).isValid, false);
    expect(grouped(total: 0).isValid, false);
    expect(
      grouped(
        roles: [
          ActivityRole.custom(
            id: 'r',
            title: ' ',
            quantity: 7,
            skillIds: ['komunikasi'],
          ),
        ],
      ).isValid,
      false,
    );
    expect(
      grouped(
        roles: [
          ActivityRole.custom(
            id: 'r',
            title: 'P',
            quantity: 7,
            skillIds: ['admin'],
          ),
        ],
      ).isValid,
      false,
    );
    expect(
      grouped(
        roles: [
          ActivityRole.custom(
            id: 'r',
            title: 'P',
            quantity: 7,
            skillIds: ['komunikasi', 'komunikasi'],
          ),
        ],
      ).isValid,
      false,
    );
  });
  test('Legacy schema1 remains readable with its original fixed roles', () {
    final a = LecturerActivity(
      id: 'old',
      kind: ActivityKind.scientific,
      title: 'Old',
      description: 'Existing activity',
      studentCount: 2,
      startDate: DateTime.utc(2026, 11, 2),
      hoursPerWeek: 4,
      workMode: 'Daring',
    );
    expect(a.isValid, true);
    expect(a.content['schemaVersion'], 1);
    expect(a.roles.map((r) => r.title), ['Riset literatur', 'Penulisan']);
  });
}

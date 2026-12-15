import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';

void main() {
  test(
    'team capacity excludes the owner and closes at the requested count',
    () {
      final need = TeamNeed(
        competitionId: 'Business',
        competitionCategory: 'Business case',
        name: 'Tim Penuh',
        role: 'Riset & analisis',
        additionalMembers: 2,
        skills: const ['Riset'],
      );

      expect(need.joinedMembersFromTotal(1), 0);
      expect(need.joinedMembersFromTotal(2), 1);
      expect(need.joinedMembersFromTotal(3), 2);
      expect(need.isFullAtTotalMembers(2), false);
      expect(need.isFullAtTotalMembers(3), true);
    },
  );
}

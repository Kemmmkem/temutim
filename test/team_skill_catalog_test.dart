import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/team_need.dart';

void main() {
  test(
    'Business teams can seek complementary skills beyond the initial three',
    () {
      final need = TeamNeed(
        competitionId: 'Business',
        name: 'Lintas Bidang',
        role: 'Riset & analisis',
        additionalMembers: 3,
        skills: [
          'Riset',
          'Desain UI/UX',
          'Pemrograman',
          'Analisis data',
          'Penulisan',
        ],
      );
      expect(need.isValid, isTrue);
      expect(TeamNeed.fromJson(need.toJson()).skills, need.skills);
    },
  );
}

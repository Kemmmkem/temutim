import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/models/candidate_preview.dart';
import 'package:temutim/models/team_invitation.dart';
import 'package:temutim/models/team_member.dart';
import 'package:temutim/screens/my_teams_page.dart';
import 'package:temutim/services/team_invitation_store.dart';
import 'package:temutim/services/team_repository.dart';

import 'candidate_detail_test.dart' show detailNeed;
import 'team_need_test.dart' show MemoryTeams;

class _MembershipStore implements TeamInvitationStore {
  _MembershipStore({
    this.incoming = const [],
    this.sent = const [],
    this.members = const {},
  });

  final List<TeamInvitation> incoming;
  final List<TeamInvitation> sent;
  final Map<String, List<TeamMember>> members;

  @override
  Stream<List<TeamInvitation>> watchIncoming(String uid) =>
      Stream.value(incoming);

  @override
  Stream<List<TeamInvitation>> watchSent(String uid) => Stream.value(sent);

  @override
  Stream<List<TeamMember>> watchMembers(String teamNeedId) =>
      Stream.value(members[teamNeedId] ?? const []);

  @override
  Future<TeamInvitation> send({
    required String teamNeedId,
    required String recipientUserId,
  }) => throw UnimplementedError();

  @override
  Future<TeamInvitation> decide({
    required String invitationId,
    required bool accept,
  }) => throw UnimplementedError();
}

TeamInvitation _invitation({
  required String id,
  required String teamNeedId,
  required String senderUserId,
  required String recipientUserId,
  required TeamInvitationStatus status,
}) {
  final created = DateTime.utc(2026, 11, 17, 8);
  return TeamInvitation(
    id: id,
    teamNeedId: teamNeedId,
    senderUserId: senderUserId,
    recipientUserId: recipientUserId,
    senderName: 'Aji Hidayat',
    recipientName: 'Zikri Syadhan',
    recipientProgramStudyId: 'Bisnis Digital',
    teamName: 'Tim Nusantara',
    competitionName: 'Business Case',
    neededRole: 'Riset & analisis',
    neededSkills: const ['Riset'],
    status: status,
    createdAt: created,
    updatedAt: created,
    decidedAt: status == TeamInvitationStatus.pending ? null : created,
  );
}

TeamMember _member({
  required String teamNeedId,
  required String userId,
  required String name,
}) => TeamMember(
  teamNeedId: teamNeedId,
  userId: userId,
  invitationId: 'invitation-$userId',
  fullName: name,
  programStudyId: 'Bisnis Digital',
  joinedAt: DateTime.utc(2026, 11, 17, 9),
);

void main() {
  testWidgets(
    'Team separates confirmed owner membership from a pending example invitation',
    (tester) async {
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = MemoryTeams()..items = [detailNeed('Business')];
      final teams = TeamWorkspace(uid: 'owner', repository: repository);
      addTearDown(teams.dispose);
      teams.invitationPreview.send(
        candidateExamples['Business']!.first,
        repository.items.single,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: MyTeamsPage(teams: teams, ownerName: 'Zikri Syadhan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Anggota bergabung'), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('Undangan menunggu · 1'), findsOneWidget);
      expect(find.text('1 anggota · Kamu pembuat tim'), findsOneWidget);
      expect(repository.saves, 0);
    },
  );

  testWidgets(
    'Tim Saya renders accepted Supabase members and joined teams without preview data',
    (tester) async {
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/temutim/manrope.ttf'))).load();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ownedNeed = detailNeed(
        'Business',
      ).withIdentity(id: 'owned-need', ownerUserId: 'zikri');
      final repository = MemoryTeams()..items = [ownedNeed];
      final teams = TeamWorkspace(uid: 'zikri', repository: repository);
      addTearDown(teams.dispose);
      final store = _MembershipStore(
        incoming: [
          _invitation(
            id: 'accepted-invitation',
            teamNeedId: 'joined-need',
            senderUserId: 'aji',
            recipientUserId: 'zikri',
            status: TeamInvitationStatus.accepted,
          ),
        ],
        sent: [
          _invitation(
            id: 'pending-invitation',
            teamNeedId: 'owned-need',
            senderUserId: 'zikri',
            recipientUserId: 'candidate',
            status: TeamInvitationStatus.pending,
          ),
        ],
        members: {
          'owned-need': [
            _member(
              teamNeedId: 'owned-need',
              userId: 'fikhry',
              name: 'Fikhry Ramadhan',
            ),
          ],
          'joined-need': [
            _member(
              teamNeedId: 'joined-need',
              userId: 'zikri',
              name: 'Zikri Syadhan',
            ),
          ],
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Manrope'),
          home: MyTeamsPage(
            teams: teams,
            ownerName: 'Zikri Syadhan',
            teamStore: store,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('Fikhry Ramadhan'), findsOneWidget);
      expect(find.text('2 anggota · Kamu pembuat tim'), findsOneWidget);
      expect(find.text('Undangan menunggu · 1'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('team-choice-joined-joined-need')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aji Hidayat'), findsOneWidget);
      expect(find.text('Zikri Syadhan · Kamu'), findsOneWidget);
      expect(find.textContaining('contoh'), findsNothing);
      expect(find.text('Cari anggota'), findsNothing);
      expect(find.text('Ubah kebutuhan tim'), findsNothing);
    },
  );
}

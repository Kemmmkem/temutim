import 'package:flutter/material.dart';

import 'models/candidate_preview.dart';
import 'models/preview_invitations.dart';
import 'models/team_need.dart';
import 'screens/candidate_detail_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CandidateInvitePreviewApp());
}

class CandidateInvitePreviewApp extends StatelessWidget {
  const CandidateInvitePreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    final need = TeamNeed(
      competitionId: 'Business',
      competitionCategory: 'Bisnis',
      name: 'Tim Business Case Challenge',
      role: 'Ketua tim',
      additionalMembers: 2,
      skills: ['Riset', 'Analisis bisnis', 'Pitching'],
      memberSkills: {
        'Anggota 1': ['Riset', 'Analisis bisnis'],
        'Anggota 2': ['Pitching', 'Presentasi'],
      },
      revision: 0,
    ).forMember(1);
    final candidates = candidateExamples['Business'] ?? const [];

    return MaterialApp(
      title: 'Preview Undang Kandidat TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCE263F),
        ),
        useMaterial3: true,
      ),
      home: candidates.isEmpty
          ? const Scaffold(
              body: Center(child: Text('Kandidat contoh tidak tersedia.')),
            )
          : CandidateDetailPage(
              candidate: candidates.first.withMatch(need),
              need: need,
              invitationSession: InvitationPreviewSession(),
            ),
    );
  }
}

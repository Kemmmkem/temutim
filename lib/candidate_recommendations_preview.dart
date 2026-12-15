import 'package:flutter/material.dart';

import 'models/team_need.dart';
import 'screens/candidate_recommendations_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CandidateRecommendationsPreviewApp());
}

class CandidateRecommendationsPreviewApp extends StatelessWidget {
  const CandidateRecommendationsPreviewApp({super.key});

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
    );

    return MaterialApp(
      title: 'Preview Kandidat TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCE263F),
        ),
        useMaterial3: true,
      ),
      home: CandidateRecommendationsPage(
        need: need,
        liveCandidates: false,
      ),
    );
  }
}

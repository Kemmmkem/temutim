import 'package:flutter/material.dart';

import 'models/competition_preview.dart';
import 'screens/create_team_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CollaborationPreviewApp());
}

class CollaborationPreviewApp extends StatelessWidget {
  const CollaborationPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    const competition = CompetitionPreview(
      'preview-business-case',
      'Bisnis',
      'Business case',
      'Business Case Challenge',
      '25 Des 2026',
      '3–5 anggota · Nasional',
      'Riset · Analisis bisnis · Pitching',
      description:
          'Kompetisi analisis kasus bisnis untuk mahasiswa lintas program studi.',
    );

    return MaterialApp(
      title: 'Preview Kebutuhan Kolaborasi TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCE263F),
        ),
        useMaterial3: true,
      ),
      home: const CreateTeamPage(competition: competition),
    );
  }
}

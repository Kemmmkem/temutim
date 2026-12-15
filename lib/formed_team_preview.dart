import 'package:flutter/material.dart';

import 'models/preview_invitations.dart';
import 'screens/my_teams_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FormedTeamPreviewApp());
}

class FormedTeamPreviewApp extends StatefulWidget {
  const FormedTeamPreviewApp({super.key});

  @override
  State<FormedTeamPreviewApp> createState() => _FormedTeamPreviewAppState();
}

class _FormedTeamPreviewAppState extends State<FormedTeamPreviewApp> {
  late final InvitationPreviewSession _session = InvitationPreviewSession(
    studentName: 'Muhammad Kemal',
  )..decide(PreviewDecision.accepted);

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Preview Tim Terbentuk TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCE263F),
        ),
        useMaterial3: true,
      ),
      home: MyTeamsPage(
        ownerName: 'Muhammad Kemal',
        showJoinedPreview: true,
        previewSession: _session,
      ),
    );
  }
}

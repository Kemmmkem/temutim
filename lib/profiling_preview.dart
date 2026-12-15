import 'package:flutter/material.dart';

import 'models/student_profile.dart';
import 'screens/profile_page.dart';
import 'services/account_service.dart';
import 'services/profile_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProfilingPreviewApp());
}

class ProfilingPreviewApp extends StatelessWidget {
  const ProfilingPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    const user = AccountUser(
      uid: 'profiling-preview-student',
      email: 'kemm.kemm604@upi.edu',
      name: 'Muhammad Kemal',
      emailVerified: true,
      isLecturer: false,
    );

    return MaterialApp(
      title: 'Preview Profiling TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCE263F),
        ),
        useMaterial3: true,
      ),
      home: ProfilePage(
        user: user,
        initialNim: '2303728',
        repository: PreviewProfileRepository(),
        drafts: _MemoryProfileDraftStore(),
        onHome: () {},
      ),
    );
  }
}

class _MemoryProfileDraftStore implements ProfileDraftStore {
  StudentProfile? _draft;

  @override
  Future<StudentProfile?> load(String uid) async => _draft;

  @override
  Future<void> save(String uid, StudentProfile data) async {
    _draft = data;
  }

  @override
  Future<void> clear(String uid) async {
    _draft = null;
  }
}

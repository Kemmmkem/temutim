import 'package:flutter/material.dart';

import 'screens/account_entry.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LoginPreviewApp());
}

class LoginPreviewApp extends StatelessWidget {
  const LoginPreviewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Preview Masuk TemuTim',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Manrope',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCE263F),
        ),
        useMaterial3: true,
      ),
      home: const AccountEntryPage(
        role: 'Mahasiswa',
        register: false,
        preview: true,
      ),
    );
  }
}

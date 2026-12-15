// Local visual QA fixture only. No Firebase initialization, claims or writes.
import 'package:flutter/material.dart';
import 'package:temutim/screens/lecturer_home_page.dart';
import 'package:temutim/services/account_service.dart';

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Manrope'),
    home: const LecturerHomePage(preview: true,
      user: AccountUser(
        uid: 'local-lecturer-preview',
        email: 'raka@upi.edu',
        name: 'Pak Raka',
        emailVerified: true,
        isLecturer: true,
      ),
    ),
  ),
);

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../firebase_options.dart';
import '../main.dart' show PembukaTemuTim;
import '../services/account_service.dart';
import 'account_session.dart';

class AccountStartupPage extends StatefulWidget {
  const AccountStartupPage({super.key, this.service});
  final AccountService? service;
  @override
  State<AccountStartupPage> createState() => _AccountStartupPageState();
}

class _AccountStartupPageState extends State<AccountStartupPage> {
  AccountService? _service;
  late Future<AccountUser?> _start = _initialize();
  Future<AccountUser?> _initialize() async {
    if (widget.service == null) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    _service = widget.service ?? FirebaseAccountService();
    return _service!.restore();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AccountUser?>(
    future: _start,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sesi akun belum dapat dibuka.',
                      style: TextStyle(fontSize: 22),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      accountProblem(snapshot.error!).message,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() {
                        _start = _initialize();
                      }),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      final user = snapshot.data;
      if (user == null) return const PembukaTemuTim();
      return AccountSessionPage(
        service: _service!,
        user: user,
        onSignedOut: () => setState(() {
          _start = Future.value(null);
        }),
      );
    },
  );
}

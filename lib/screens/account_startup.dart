import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart' show PembukaTemuTim;
import '../services/account_service.dart';
import '../services/supabase_account_service.dart';
import '../services/supabase_runtime_config.dart';
import 'account_entry.dart';
import 'account_session.dart';

class AccountStartupPage extends StatefulWidget {
  const AccountStartupPage({
    super.key,
    this.service,
    this.openLogin = false,
  });
  final AccountService? service;
  final bool openLogin;
  @override
  State<AccountStartupPage> createState() => _AccountStartupPageState();
}

class _AccountStartupPageState extends State<AccountStartupPage> {
  AccountService? _service;
  late Future<AccountUser?> _start = _initialize();
  Future<AccountUser?> _initialize() async {
    try {
      if (widget.service == null) {
        final config = SupabaseRuntimeConfig.fromEnvironment;
        config.validate();
        await Supabase.initialize(
          url: config.url.trim(),
          publishableKey: config.publishableKey.trim(),
        );
      }
      _service =
          widget.service ??
          SupabaseAccountService(client: Supabase.instance.client);
      return await _service!.restore();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        final detail = switch (error) {
          AccountProblem(:final code) => 'AccountProblem/$code',
          AuthException(:final code, :final statusCode) =>
            'AuthException/${code ?? statusCode ?? 'unknown'}',
          PostgrestException(:final code) =>
            'PostgrestException/${code ?? 'unknown'}',
          _ => error.runtimeType.toString(),
        };
        debugPrint('TemuTim account startup failed: $detail');
        if (error is AssertionError) {
          debugPrintStack(stackTrace: stackTrace, maxFrames: 12);
        }
      }
      rethrow;
    }
  }

  void _retry() {
    final next = Completer<AccountUser?>();
    setState(() {
      _start = next.future;
    });
    // FutureBuilder subscribes during this rebuild. Only start work after the
    // frame so a fast configuration failure is delivered to that subscriber.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        next.complete(await _initialize());
      } catch (error, stackTrace) {
        next.completeError(error, stackTrace);
      }
    });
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
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      accountProblem(snapshot.error!).message,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _retry,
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
      if (user == null) {
        if (widget.openLogin) {
          return AccountEntryPage(
            role: 'Mahasiswa',
            register: false,
            service: _service!,
          );
        }
        return const PembukaTemuTim();
      }
      return AccountSessionPage(
        service: _service!,
        user: user,
        openAreaOnStart: true,
        onSignedOut: () => setState(() {
          _start = Future.value(null);
        }),
      );
    },
  );
}

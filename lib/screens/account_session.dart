import 'dart:async';

import 'package:flutter/material.dart';

import '../services/account_service.dart';
import '../widgets/verification_view.dart';
import '../services/email_code_service.dart';
import 'account_entry.dart';
import 'onboarding.dart';
import 'student_area.dart';

class AccountSessionPage extends StatefulWidget {
  const AccountSessionPage({
    super.key,
    required this.service,
    required this.user,
    this.sendVerificationOnOpen = false,
    this.warning,
    this.onSignedOut,
    this.codes,
    this.initialNim = '',
  });
  final String initialNim;
  final AccountService service;
  final AccountUser user;
  final bool sendVerificationOnOpen;
  final String? warning;
  final VoidCallback? onSignedOut;
  final EmailCodeService? codes;
  @override
  State<AccountSessionPage> createState() => _AccountSessionPageState();
}

class _AccountSessionPageState extends State<AccountSessionPage> {
  late AccountUser _user = widget.user;
  bool _busy = false;
  String? _message;
  int _seconds = 0;
  Timer? _timer;
  final _code = TextEditingController();
  bool _messageIsError = false;
  bool get _usingCodes => widget.codes != null || emailCodeEnabled;
  EmailCodeService? _cachedCodes;
  EmailCodeService get _codes =>
      widget.codes ?? (_cachedCodes ??= FirebaseEmailCodeService());
  void _leave() {
    if (widget.onSignedOut != null) {
      widget.onSignedOut!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.sendVerificationOnOpen && !_user.emailVerified) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _send();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || _seconds > 0) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final delivery = _usingCodes ? await _codes.send() : null;
      if (!_usingCodes) await widget.service.sendVerification();
      if (!mounted) return;
      setState(() {
        _message = _usingCodes
            ? 'Kode sudah dikirim. Periksa kotak masuk atau spam.'
            : 'Tautan sudah dikirim. Periksa kotak masuk atau spam.';
        _seconds = delivery?.retryAfterSeconds ?? 60;
        _code.clear();
        _messageIsError = false;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _seconds--);
        if (_seconds <= 0) timer.cancel();
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = accountProblem(error).message;
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    if (_busy) return;
    if (_usingCodes && !RegExp(r'^\d{6}$').hasMatch(_code.text)) {
      setState(() {
        _message = 'Masukkan kode 6 digit terlebih dahulu.';
        _messageIsError = true;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_usingCodes) await _codes.verify(_code.text);
      final user = await widget.service.reloadUser();
      if (!mounted) return;
      if (user == null) {
        _leave();
        return;
      }
      setState(() {
        _user = user;
        _messageIsError = !user.emailVerified;
        _message = user.emailVerified ? null : 'Email belum terverifikasi. Periksa kembali setelah menyelesaikan verifikasi.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = accountProblem(error).message;
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.service.signOut();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      widget.onSignedOut?.call();
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
        (_) => false,
      );
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => AccountEntryPage(
            role: _user.isLecturer ? 'Dosen' : 'Mahasiswa',
            register: false,
            service: widget.service,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _message = accountProblem(error).message;
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: VerificationView(
      email: _user.email,
      verified: _user.emailVerified,
      useCode: _usingCodes,
      busy: _busy,
      seconds: _seconds,
      code: _code,
      message: _message,
      warning: widget.warning,
      error: _messageIsError,
      onVerify: _check,
      onResend: _send,
      onBack: _logout,
      onContinue: _user.emailVerified && !_user.isLecturer
          ? () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    StudentAreaPage(user: _user, initialNim: widget.initialNim),
              ),
            )
          : null,
      successDescription:
          '${_user.name.isEmpty ? 'Selamat datang' : 'Halo, ${_user.name}'}. ${_user.isLecturer ? 'Sesi dosen sudah aktif.' : 'Lengkapi profil untuk membantu tim mengenal skill dan minatmu.'}',
    ),
  );
}

class PasswordResetDialog extends StatefulWidget {
  const PasswordResetDialog({
    super.key,
    required this.service,
    required this.email,
  });
  final AccountService service;
  final String email;
  @override
  State<PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<PasswordResetDialog> {
  late final _email = TextEditingController(text: widget.email);
  bool _busy = false;
  bool _sent = false;
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.resetPassword(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = accountProblem(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('Pulihkan kata sandi'),
      content: _sent
          ? const Text(
              'Jika email terdaftar, tautan pemulihan akan dikirim. Periksa kotak masuk atau spam.',
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Masukkan email kampus yang digunakan untuk akunmu.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Email kampus',
                    hintText: 'nama@upi.edu',
                  ),
                ),
                if (_error != null)
                  Semantics(liveRegion: true, child: Text(_error!)),
              ],
            ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(_sent ? 'Tutup' : 'Batal'),
        ),
        if (!_sent)
          FilledButton(
            onPressed: _busy ? null : _send,
            child: Text(_busy ? 'Mengirim…' : 'Kirim tautan'),
          ),
      ],
    ),
  );
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../services/account_service.dart';
import '../widgets/verification_view.dart';
import '../services/email_code_service.dart';
import '../widgets/entry_style.dart'
    show brandRed, border, entryGradient, ink, secondary;
import 'account_entry.dart';
import 'onboarding.dart';
import 'student_area.dart';
import 'lecturer_home_page.dart';
import '../admin/admin_shell.dart';

bool shouldOpenAccountAreaOnStart({
  required bool emailVerified,
  required bool isLecturer,
  required bool isAdmin,
  required bool openAreaOnStart,
}) =>
    emailVerified && (openAreaOnStart || isLecturer || isAdmin);

class AccountSessionPage extends StatefulWidget {
  const AccountSessionPage({
    super.key,
    required this.service,
    required this.user,
    this.sendVerificationOnOpen = false,
    this.registrationEmailSent = false,
    this.openAreaOnStart = false,
    this.preview = false,
    this.warning,
    this.onSignedOut,
    this.codes,
    this.initialNim = '',
  });
  final String initialNim;
  final AccountService service;
  final AccountUser user;
  final bool sendVerificationOnOpen;
  final bool registrationEmailSent;
  final bool openAreaOnStart;
  final bool preview;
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
  int _successSeconds = 0;
  Timer? _successTimer;
  bool _returningToLogin = false;
  final _code = TextEditingController();
  bool _messageIsError = false;
  bool get _usingCodes => widget.codes != null;
  EmailCodeService get _codes => widget.codes!;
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
    if (shouldOpenAccountAreaOnStart(
      emailVerified: _user.emailVerified,
      isLecturer: _user.isLecturer,
      isAdmin: _user.isAdmin,
      openAreaOnStart: widget.openAreaOnStart,
    )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openArea();
      });
    }
    if (widget.sendVerificationOnOpen && !_user.emailVerified) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _send();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _successTimer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startSuccessCountdown() {
    if (!mounted || !_user.emailVerified || _successSeconds > 0) return;
    setState(() => _successSeconds = 5);
    _successTimer?.cancel();
    _successTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_successSeconds <= 1) {
        timer.cancel();
        _successTimer = null;
        _logout();
        return;
      }
      setState(() => _successSeconds--);
    });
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
    var verifiedNow = false;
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
        verifiedNow = user.emailVerified;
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
    if (mounted && verifiedNow) _startSuccessCountdown();
  }

  Future<void> _logout() async {
    if (_busy || _returningToLogin) return;
    _returningToLogin = true;
    _successTimer?.cancel();
    _successTimer = null;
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
            role: _user.isAdmin
                ? 'Admin'
                : _user.isLecturer
                ? 'Dosen'
                : 'Mahasiswa',
            register: false,
            service: widget.service,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _returningToLogin = false;
          _message = accountProblem(error).message;
          _messageIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _openingArea = false;
  Future<void> _openArea() async {
    if (_openingArea || _busy || !_user.emailVerified) return;
    _openingArea = true;
    try {
      if (_user.isAdmin) {
        final refreshed = await widget.service.reloadUser();
        if (!mounted) return;
        if (refreshed == null ||
            !refreshed.emailVerified ||
            !refreshed.isAdmin) {
          setState(() {
            if (refreshed != null) _user = refreshed;
            _messageIsError = true;
            _message = 'Akses Admin sudah tidak tersedia. Masuk kembali atau hubungi pengelola TemuTim.';
          });
          return;
        }
        setState(() => _user = refreshed);
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _user.isAdmin
              ? AdminShell(user: _user, accounts: widget.service)
              : _user.isLecturer
              ? LecturerHomePage(
                  user: _user,
                  accounts: widget.service,
                  preview: widget.preview,
                )
              : StudentAreaPage(
                  user: _user,
                  initialNim: widget.initialNim,
                  accounts: widget.service,
                  preview: widget.preview,
                ),
        ),
      );
    } finally {
      _openingArea = false;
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
      successSeconds: _successSeconds,
      code: _code,
      message: _message,
      warning: widget.warning,
      error: _messageIsError,
      onVerify: _check,
      onResend: _send,
      onBack: _logout,
      onContinue: _user.emailVerified ? _openArea : null,
      continueLabel: _user.isAdmin
          ? 'Buka Dashboard Admin'
          : _user.isLecturer
          ? 'Buka Beranda Dosen'
          : 'Selanjutnya',
      successDescription:
          '${_user.name.isEmpty ? 'Selamat datang' : 'Halo, ${_user.name}'}. ${_user.isAdmin
              ? 'Sesi Admin sudah aktif.'
              : _user.isLecturer
              ? 'Sesi dosen sudah aktif.'
              : 'Lengkapi profil untuk membantu tim mengenal skill dan minatmu.'}',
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
    child: Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: brandRed.withValues(alpha: 0.10),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _sent ? 'Periksa emailmu' : 'Pulihkan kata sandi',
                style: const TextStyle(
                  color: ink,
                  fontSize: 20,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _sent
                    ? 'Jika email terdaftar, tautan pemulihan sudah dikirim. Periksa kotak masuk atau spam.'
                    : 'Masukkan email kampus yang digunakan untuk akunmu.',
                style: const TextStyle(
                  color: secondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              if (!_sent) ...[
                const SizedBox(height: 20),
                const Text(
                  'Email kampus',
                  style: TextStyle(
                    color: ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'nama@upi.edu / nama@student.upi.edu',
                    filled: true,
                    fillColor: const Color(0xFFF7F7F8),
                    hintStyle: const TextStyle(color: secondary, fontSize: 14),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 15,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: brandRed, width: 1.4),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: brandRed,
                          size: 17,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: brandRed,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: secondary,
                        minimumSize: const Size(0, 46),
                        side: const BorderSide(color: border),
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      child: Text(_sent ? 'Tutup' : 'Batal'),
                    ),
                  ),
                  if (!_sent) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GradientActionButton(
                        label: 'Kirim tautan',
                        busy: _busy,
                        onPressed: _send,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _GradientActionButton extends StatelessWidget {
  const _GradientActionButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: entryGradient,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: brandRed.withValues(alpha: 0.18),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: busy ? null : onPressed,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 46,
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

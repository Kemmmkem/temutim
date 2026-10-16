import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/entry_style.dart';
import '../services/account_service.dart';
import 'account_session.dart';
import '../models/student_profile.dart';
import '../services/profile_repository.dart';

class AccountEntryPage extends StatefulWidget {
  const AccountEntryPage({
    super.key,
    required this.role,
    required this.register,
    this.service,
  });
  final String role;
  final bool register;
  final AccountService? service;
  @override
  State<AccountEntryPage> createState() => _AccountEntryPageState();
}

class _AccountEntryPageState extends State<AccountEntryPage> {
  final _form = GlobalKey<FormState>();
  bool _hidden = true;
  bool get _lecturer => widget.role == 'Dosen';

  final _name = TextEditingController();
  final _nim = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  AccountService? _cachedService;
  AccountService get _service =>
      widget.service ?? (_cachedService ??= FirebaseAccountService());

  @override
  void dispose() {
    _name.dispose();
    _nim.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final service = _service;
      AccountUser user;
      String? warning;
      if (widget.register) {
        final result = await service.registerStudent(
          name: _name.text,
          email: _email.text,
          password: _password.text,
        );
        user = result.user;
        warning = result.warning;
        try {
          await LocalProfileDraftStore().save(
            user.uid,
            StudentProfile(fullName: _name.text.trim(), nim: _nim.text.trim()),
          );
        } catch (_) {
          warning ??=
              'Akun sudah dibuat. Lengkapi kembali NIM pada halaman profil.';
        }
      } else {
        user = await service.signIn(
          email: _email.text,
          password: _password.text,
          lecturer: _lecturer,
        );
      }
      if (!mounted) return;
      _password.clear();
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => AccountSessionPage(
            service: service,
            user: user,
            sendVerificationOnOpen: widget.register,
            initialNim: widget.register ? _nim.text.trim() : '',
            warning: warning,
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = accountProblem(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_busy) return;
    try {
      final service = _service;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            PasswordResetDialog(service: service, email: _email.text),
      );
    } catch (error) {
      if (mounted) setState(() => _error = accountProblem(error).message);
    }
  }

  void _switch() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => AccountEntryPage(
        role: widget.role,
        register: !widget.register,
        service: widget.service,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: entryOverlay,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final scale = constraints.maxWidth / 390;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 214 * scale,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF781D32),
                          brandRed,
                          Color(0xFFED8294),
                        ],
                        stops: [0, 0.65, 1],
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 190 * scale,
                        child: Stack(
                          children: [
                            Positioned(
                              top: 62 * scale,
                              left: 16 * scale,
                              child: IconButton(
                                tooltip: 'Kembali',
                                onPressed: _busy
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 20 * scale,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 70 * scale,
                              left: 68 * scale,
                              right: 68 * scale,
                              height: 38 * scale,
                              child: Center(
                                child: MediaQuery.withNoTextScaling(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.asset(
                                        'assets/temutim/brand-mark.png',
                                        width: 26 * scale,
                                        height: 26 * scale,
                                        excludeFromSemantics: true,
                                      ),
                                      SizedBox(width: 8 * scale),
                                      Text(
                                        'TemuTim',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22 * scale,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            constraints.maxHeight - 190 * scale,
                          ),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(32 * scale),
                          ),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                24 * scale,
                                60 * scale,
                                24 * scale,
                                24 * scale +
                                    MediaQuery.viewPaddingOf(context).bottom,
                              ),
                              child: Form(
                                key: _form,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      widget.register
                                          ? 'Daftar TemuTim'
                                          : _lecturer
                                          ? 'Masuk sebagai dosen'
                                          : 'Masuk ke TemuTim',
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 28 * scale,
                                        height: 36 / 28,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.8 * scale,
                                      ),
                                    ),
                                    SizedBox(height: 8 * scale),
                                    Text(
                                      widget.register
                                          ? 'Buat akun untuk menemukan tim lombamu.'
                                          : _lecturer
                                          ? 'Kelola kegiatan dan temukan mahasiswa untuk berkolaborasi.'
                                          : 'Lanjutkan langkahmu menemukan tim yang tepat.',
                                      style: TextStyle(
                                        color: secondary,
                                        fontSize: 14 * scale,
                                        height: 22 / 14,
                                      ),
                                    ),
                                    SizedBox(height: 24 * scale),
                                    if (widget.register) ...[
                                      _field(
                                        'Nama lengkap',
                                        'Nama sesuai data akademik',
                                        scale,
                                        controller: _name,
                                        validator: (v) =>
                                            v == null || v.trim().isEmpty
                                            ? 'Isi nama lengkapmu.'
                                            : null,
                                      ),
                                      _field(
                                        'NIM',
                                        'Nomor induk mahasiswa',
                                        scale,
                                        controller: _nim,
                                        keyboard: TextInputType.number,
                                        validator: (v) =>
                                            v == null ||
                                                !RegExp(r'^\d+$')
                                                    .hasMatch(v.trim())
                                            ? 'Isi NIM dengan angka.'
                                            : null,
                                      ),
                                    ],
                                    _field(
                                      'Email kampus',
                                      'nama@upi.edu',
                                      scale,
                                      controller: _email,
                                      keyboard: TextInputType.emailAddress,
                                      validator: (v) =>
                                          v == null ||
                                              !RegExp(
                                                r'^[^\s@]+@upi\.edu$',
                                                caseSensitive: false,
                                              ).hasMatch(v.trim())
                                          ? 'Gunakan email kampus @upi.edu.'
                                          : null,
                                    ),
                                    _field(
                                      'Kata sandi',
                                      widget.register
                                          ? 'Minimal 8 karakter'
                                          : 'Masukkan kata sandi',
                                      scale,
                                      controller: _password,
                                      password: true,
                                      validator: (v) => v == null || v.isEmpty
                                          ? 'Isi kata sandimu.'
                                          : widget.register && v.length < 8
                                          ? 'Gunakan minimal 8 karakter.'
                                          : null,
                                    ),
                                    if (!widget.register)
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: _busy
                                              ? null
                                              : _resetPassword,
                                          child: Text(
                                            _lecturer
                                                ? 'Bantuan akun dosen'
                                                : 'Lupa kata sandi?',
                                            style: const TextStyle(
                                              color: brandRed,
                                            ),
                                          ),
                                        ),
                                      ),
                                    SizedBox(height: 12 * scale),
                                    if (_error != null) ...[
                                      Semantics(
                                        liveRegion: true,
                                        child: Text(
                                          _error!,
                                          style: const TextStyle(
                                            color: brandRed,
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 12 * scale),
                                    ],
                                    FilledButton(
                                      onPressed: _busy ? null : _submit,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: brandRed,
                                        foregroundColor: Colors.white,
                                        minimumSize: Size(0, 56 * scale),
                                        padding: EdgeInsets.symmetric(
                                          vertical: 16 * scale,
                                        ),
                                        textStyle: TextStyle(
                                          fontFamily: 'Manrope',
                                          fontSize: 16 * scale,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      child: Text(
                                        _busy
                                            ? 'Memproses…'
                                            : widget.register
                                            ? 'Buat akun'
                                            : 'Masuk',
                                      ),
                                    ),
                                    SizedBox(height: 12 * scale),
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : _lecturer
                                          ? () => Navigator.of(context).pop()
                                          : _switch,
                                      child: Text(
                                        _lecturer
                                            ? 'Ganti peran akun'
                                            : widget.register
                                            ? 'Sudah punya akun? Masuk'
                                            : 'Belum punya akun? Daftar',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: brandRed,
                                          fontSize: 13 * scale,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              top: -28 * scale,
                              right: 24 * scale,
                              child: Container(
                                width: 64 * scale,
                                height: 64 * scale,
                                decoration: BoxDecoration(
                                  color: soft,
                                  borderRadius: BorderRadius.circular(
                                    22 * scale,
                                  ),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 4 * scale,
                                  ),
                                ),
                                child: Image.asset(
                                  'assets/temutim/robot.png',
                                  fit: BoxFit.contain,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _field(
    String label,
    String hint,
    double scale, {
    TextInputType? keyboard,
    required TextEditingController controller,
    bool password = false,
    String? Function(String?)? validator,
  }) => Padding(
    padding: EdgeInsets.only(bottom: 16 * scale),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            color: ink,
            fontSize: 14 * scale,
            height: 20 / 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8 * scale),
        TextFormField(
          key: ValueKey('account-$label'),
          controller: controller,
          enabled: !_busy,
          onFieldSubmitted: password ? (_) => _submit() : null,
          obscureText: password && _hidden,
          keyboardType: keyboard,
          enableSuggestions: !password,
          autocorrect: false,
          textInputAction: password
              ? TextInputAction.done
              : TextInputAction.next,
          validator: validator,
          style: TextStyle(fontSize: 14 * scale, color: ink),
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: const Color(0xFFF7F7F8),
            hintStyle: TextStyle(
              color: const Color(0xFF8B919E),
              fontSize: 14 * scale,
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 20 * scale,
              vertical: 18 * scale,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28 * scale),
              borderSide: const BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28 * scale),
              borderSide: const BorderSide(color: border),
            ),
            suffixIcon: password
                ? IconButton(
                    tooltip: _hidden
                        ? 'Tampilkan kata sandi'
                        : 'Sembunyikan kata sandi',
                    onPressed: _busy
                        ? null
                        : () => setState(() => _hidden = !_hidden),
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: secondary,
                      size: 20 * scale,
                    ),
                  )
                : null,
          ),
        ),
      ],
    ),
  );
}

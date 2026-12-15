import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/account_service.dart';
import '../widgets/entry_style.dart' show entryOverlay;
import '../widgets/student_navigation.dart';
import '../widgets/temutim_design_system.dart';

class PasswordRecoveryPage extends StatefulWidget {
  const PasswordRecoveryPage({
    super.key,
    required this.user,
    required this.accounts,
  });
  final AccountUser user;
  final AccountService accounts;
  @override
  State<PasswordRecoveryPage> createState() => _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends State<PasswordRecoveryPage> {
  late final _email = TextEditingController(text: widget.user.email);
  bool _busy = false, _sent = false, _closing = false;
  String _submitted = '';
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _back() {
    if (_busy || _closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    Navigator.pop(context);
  }

  Future<void> _send() async {
    if (_busy || _closing || _sent) return;
    String address;
    try {
      address = campusEmail(_email.text);
    } catch (e) {
      setState(() => _error = accountProblem(e).message);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.accounts.resetPassword(address);
      if (mounted) {
        setState(() {
          _submitted = address;
          _sent = true;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = accountProblem(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  TextStyle _text(
    double n,
    double h,
    double s, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: n * s,
    height: h / n,
    color: color,
    fontWeight: weight,
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: entryOverlay,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, c) {
            final s = math.min(1.25, c.maxWidth / 390),
                panelTop = math.max(
                  190 * s,
                  MediaQuery.viewPaddingOf(context).top + 142 * s,
                ),
                bottom = math.max(
                  34 * s,
                  MediaQuery.viewPaddingOf(context).bottom,
                );
            Widget gap(double n) => SizedBox(height: n * s);
            Widget button(String label, VoidCallback? action) => SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: action,
                style: FilledButton.styleFrom(
                  backgroundColor: homeRed,
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 56 * s),
                  padding: EdgeInsets.symmetric(
                    horizontal: 16 * s,
                    vertical: 16 * s,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: _text(16, 24, s, weight: FontWeight.w600),
                ),
                child: Text(label),
              ),
            );
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: panelTop + 24 * s,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(gradient: temutimWarmRedGradient),
                    child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
                  ),
                ),
                SingleChildScrollView(
                  key: const ValueKey('password-recovery-scroll'),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    children: [
                      SizedBox(
                        height: panelTop,
                        child: Stack(
                          children: [
                            Positioned(
                              top: panelTop - 128 * s,
                              left: 16 * s,
                              child: IconButton(
                                tooltip: 'Kembali ke pengaturan',
                                onPressed: _busy ? null : _back,
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 20 * s,
                                ),
                              ),
                            ),
                            Positioned(
                              top: panelTop - 120 * s,
                              left: 68 * s,
                              right: 68 * s,
                              height: 38 * s,
                              child: Center(
                                child: MediaQuery.withNoTextScaling(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.asset(
                                        'assets/temutim/brand-mark.png',
                                        width: 26 * s,
                                        height: 26 * s,
                                        excludeFromSemantics: true,
                                      ),
                                      SizedBox(width: 8 * s),
                                      Text(
                                        'TemuTim',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22 * s,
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
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: double.infinity,
                            constraints: BoxConstraints(
                              minHeight: math.max(0, c.maxHeight - panelTop),
                            ),
                            padding: EdgeInsets.fromLTRB(
                              24 * s,
                              36 * s,
                              24 * s,
                              32 * s + bottom,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(32 * s),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_sent) ...[
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      width: 64 * s,
                                      height: 64 * s,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: homePink,
                                        borderRadius: BorderRadius.circular(
                                          20 * s,
                                        ),
                                      ),
                                      child: Image.asset(
                                        'assets/temutim/settings-mailcheck.png',
                                        width: 28 * s,
                                        height: 28 * s,
                                        color: homeRed,
                                        excludeFromSemantics: true,
                                      ),
                                    ),
                                  ),
                                  gap(24),
                                  Text(
                                    'Periksa emailmu',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 28 * s,
                                      height: 36 / 28,
                                      color: homeInk,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.8 * s,
                                    ),
                                  ),
                                  gap(12),
                                  Text(
                                    'Jika email terdaftar, tautan untuk mengatur ulang kata sandi akan dikirim ke emailmu.',
                                    style: _text(14, 22, s, color: homeMuted),
                                  ),
                                  gap(24),
                                  Container(
                                    padding: EdgeInsets.all(16 * s),
                                    decoration: BoxDecoration(
                                      color: homeSurface,
                                      borderRadius: BorderRadius.circular(
                                        16 * s,
                                      ),
                                    ),
                                    child: Text(
                                      _submitted,
                                      style: _text(14, 22, s),
                                    ),
                                  ),
                                  gap(16),
                                  Text(
                                    'Belum terlihat? Cek folder spam atau pastikan alamat emailmu sudah benar.',
                                    style: _text(12, 18, s, color: homeMuted),
                                  ),
                                  gap(28),
                                  button('Kembali ke pengaturan', _back),
                                  gap(12),
                                  TextButton(
                                    onPressed: () => setState(() {
                                      _sent = false;
                                      _error = null;
                                    }),
                                    child: Text(
                                      'Ubah alamat email',
                                      style: _text(14, 22, s, color: homeRed),
                                    ),
                                  ),
                                ] else ...[
                                  Text(
                                    'AKSES AKUN',
                                    style: _text(12, 18, s, color: homeRed),
                                  ),
                                  gap(8),
                                  Text(
                                    'Lupa kata sandi?',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 28 * s,
                                      height: 36 / 28,
                                      color: homeInk,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.8 * s,
                                    ),
                                  ),
                                  gap(12),
                                  Text(
                                    'Masukkan email UPI untuk mendapatkan tautan pengaturan ulang kata sandi.',
                                    style: _text(14, 22, s, color: homeMuted),
                                  ),
                                  gap(28),
                                  Text('Email UPI', style: _text(14, 22, s)),
                                  gap(8),
                                  TextField(
                                    key: const ValueKey(
                                      'settings-recovery-email',
                                    ),
                                    controller: _email,
                                    enabled: !_busy,
                                    keyboardType: TextInputType.emailAddress,
                                    autocorrect: false,
                                    textCapitalization: TextCapitalization.none,
                                    style: _text(14, 22, s),
                                    onSubmitted: (_) => _send(),
                                    decoration: InputDecoration(
                                      hintText:
                                          'nama@upi.edu / nama@student.upi.edu',
                                      filled: true,
                                      fillColor: homeSurface,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 20 * s,
                                        vertical: 17 * s,
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          28 * s,
                                        ),
                                        borderSide: const BorderSide(
                                          color: homeBorder,
                                        ),
                                      ),
                                      disabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          28 * s,
                                        ),
                                        borderSide: const BorderSide(
                                          color: homeBorder,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          28 * s,
                                        ),
                                        borderSide: const BorderSide(
                                          color: homeRed,
                                        ),
                                      ),
                                    ),
                                  ),
                                  gap(8),
                                  Text(
                                    'Gunakan email yang terdaftar di TemuTim.',
                                    style: _text(12, 18, s, color: homeMuted),
                                  ),
                                  gap(8),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: 18 * s,
                                    ),
                                    child: _error == null
                                        ? const SizedBox()
                                        : Semantics(
                                            liveRegion: true,
                                            child: Text(
                                              _error!,
                                              style: _text(
                                                12,
                                                18,
                                                s,
                                                color: homeRed,
                                              ),
                                            ),
                                          ),
                                  ),
                                  gap(20),
                                  button(
                                    _busy ? 'Mengirim…' : 'Kirim tautan reset',
                                    _busy ? null : _send,
                                  ),
                                  gap(12),
                                  TextButton(
                                    onPressed: _busy ? null : _back,
                                    child: Text(
                                      'Kembali ke pengaturan',
                                      style: _text(14, 22, s, color: homeRed),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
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
}

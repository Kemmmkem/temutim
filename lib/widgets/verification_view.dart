import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/entry_style.dart';
import '../widgets/temutim_design_system.dart';

class VerificationView extends StatelessWidget {
  const VerificationView({
    super.key,
    required this.email,
    required this.verified,
    required this.useCode,
    required this.busy,
    required this.seconds,
    required this.successSeconds,
    required this.code,
    required this.onVerify,
    required this.onResend,
    required this.onBack,
    this.message,
    this.warning,
    this.error = false,
    this.successDescription = '',
    this.onContinue,
    this.continueLabel = 'Selanjutnya',
  });
  final String email;
  final bool verified;
  final bool useCode;
  final bool busy;
  final int seconds;
  final int successSeconds;
  final TextEditingController code;
  final VoidCallback onVerify;
  final VoidCallback onResend;
  final VoidCallback onBack;
  final String? message;
  final String? warning;
  final bool error;
  final String successDescription;
  final VoidCallback? onContinue;
  final String continueLabel;

  Widget _success(BuildContext context, BoxConstraints constraints, double s) =>
      SingleChildScrollView(
        key: const ValueKey('verification-success-hero'),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 430 * s,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF970027),
                      Color(0xFFC91E3D),
                      Color(0xFFF07870),
                    ],
                    stops: [0, .48, 1],
                  ),
                ),
                child: CustomPaint(
                  painter: TemuTimWarmGradientArtwork(),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        SizedBox(height: 14 * s),
                        MediaQuery.withNoTextScaling(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/temutim/brand-mark.png',
                                width: 24 * s,
                                height: 24 * s,
                                excludeFromSemantics: true,
                              ),
                              SizedBox(width: 8 * s),
                              Text(
                                'TemuTim',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16 * s,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Image.asset(
                            'assets/temutim/Joyful TemuTim Verification Robot.png',
                                  key: const ValueKey(
                                    'verification-success-mascot',
                                  ),
                                  width: 235 * s,
                                  height: 235 * s,
                                  fit: BoxFit.contain,
                                  semanticLabel: 'Maskot TemuTim merayakan verifikasi email berhasil',
                                ),
                                Positioned(
                                  right: 2 * s,
                                  top: 8 * s,
                                  child: Container(
                                    width: 48 * s,
                                    height: 48 * s,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF7A0021)
                                              .withValues(alpha: .18),
                                          blurRadius: 18 * s,
                                          offset: Offset(0, 6 * s),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      color: brandRed,
                                      size: 27 * s,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 18 * s),
                      ],
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -30 * s),
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - 400 * s),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    28 * s,
                    38 * s,
                    28 * s,
                    24 * s + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(34 * s),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'VERIFIKASI BERHASIL',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: brandRed,
                          fontSize: 12 * s,
                          height: 18 / 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4 * s,
                        ),
                      ),
                      SizedBox(height: 10 * s),
                      Text(
                          'Selamat datang di TemuTim',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ink,
                          fontFamily: 'Inter',
                          fontSize: 27 * s,
                          height: 35 / 27,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.7 * s,
                        ),
                      ),
                      SizedBox(height: 12 * s),
                      Text(
                        'Akunmu sudah terverifikasi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ink,
                          fontSize: 15 * s,
                          height: 22 / 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 6 * s),
                      Text(
                        'Silakan masuk menggunakan email dan kata sandimu untuk kembali ke TemuTim.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: secondary,
                          fontSize: 13 * s,
                          height: 20 / 13,
                        ),
                      ),
                      SizedBox(height: 18 * s),
                      if (successSeconds > 0)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            'Kembali ke Masuk dalam $successSeconds detik…',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: secondary,
                              fontSize: 12 * s,
                              height: 18 / 12,
                            ),
                          ),
                        ),
                      SizedBox(height: 18 * s),
                      FilledButton(
                        key: const ValueKey('verification-success-back'),
                        onPressed: busy ? null : onBack,
                        style: FilledButton.styleFrom(
                          backgroundColor: brandRed,
                          foregroundColor: Colors.white,
                          minimumSize: Size(double.infinity, 54 * s),
                          shape: const StadiumBorder(),
                          textStyle: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 15 * s,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Kembali ke Masuk'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: entryOverlay,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth / 390;
          if (verified) return _success(context, constraints, s);
          return Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 214 * s,
                child: const DecoratedBox(
                  decoration: BoxDecoration(gradient: temutimWarmRedGradient),
                  child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
                ),
              ),
              SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 190 * s,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 16 * s,
                            top: 62 * s,
                            child: SizedBox(
                              width: 44 * s,
                              height: 44 * s,
                              child: IconButton(
                                tooltip: 'Kembali ke Masuk',
                                padding: EdgeInsets.zero,
                                onPressed: busy ? null : onBack,
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  size: 20 * s,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 68 * s,
                            right: 68 * s,
                            top: 70 * s,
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
                                        fontSize: 22 * s,
                                        color: Colors.white,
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
                      key: const ValueKey('verification-panel'),
                      constraints: BoxConstraints(
                        minHeight: math.max(0, constraints.maxHeight - 190 * s),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(32 * s),
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              24 * s,
                              60 * s,
                              24 * s,
                              32 * s + MediaQuery.viewPaddingOf(context).bottom,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'EMAIL UPI',
                                  style: TextStyle(
                                    color: brandRed,
                                    fontSize: 12 * s,
                                    height: 18 / 12,
                                  ),
                                ),
                                SizedBox(height: 8 * s),
                                Text(
                                  verified
                                      ? 'Akunmu sudah terverifikasi'
                                      : 'Verifikasi emailmu',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 28 * s,
                                    height: 36 / 28,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -.8 * s,
                                  ),
                                ),
                                SizedBox(height: 12 * s),
                                Text(
                                  verified
                                      ? successDescription
                                      : useCode
                                      ? 'Masukkan kode 6 digit yang dikirim ke\nemail UPI yang kamu daftarkan.'
                                      : 'Buka tautan verifikasi yang dikirim ke\nemail UPI yang kamu daftarkan.',
                                  style: TextStyle(
                                    color: secondary,
                                    fontSize: 14 * s,
                                    height: 22 / 14,
                                  ),
                                ),
                                SizedBox(height: 16 * s),
                                Container(
                                  key: const ValueKey('verification-email'),
                                  constraints: BoxConstraints(
                                    minHeight: 56 * s,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16 * s,
                                    vertical: 16 * s,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7F7F8),
                                    borderRadius: BorderRadius.circular(16 * s),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    email,
                                    style: TextStyle(
                                      color: ink,
                                      fontSize: 14 * s,
                                      height: 22 / 14,
                                    ),
                                  ),
                                ),
                                if (!verified) ...[
                                  SizedBox(height: 24 * s),
                                  Text(
                                    useCode
                                        ? 'Kode verifikasi'
                                        : 'Langkah verifikasi',
                                    style: TextStyle(
                                      color: ink,
                                      fontSize: 13 * s,
                                      height: 20 / 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  SizedBox(height: 12 * s),
                                  if (useCode)
                                    SixDigitCodeField(
                                      controller: code,
                                      enabled: !busy,
                                      error: error,
                                      scale: s,
                                    )
                                  else
                                    Container(
                                      constraints: BoxConstraints(
                                        minHeight: 56 * s,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 16 * s,
                                        vertical: 10 * s,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF7F7F8),
                                        borderRadius: BorderRadius.circular(
                                          16 * s,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.mark_email_read_outlined,
                                            size: 22 * s,
                                            color: brandRed,
                                          ),
                                          SizedBox(width: 12 * s),
                                          Expanded(
                                            child: Text(
                                              'Buka tautan di email. Jika konfirmasi dilakukan di browser lain, kembali ke Masuk lalu masuk dengan akunmu.',
                                              style: TextStyle(
                                                fontSize: 12 * s,
                                                height: 18 / 12,
                                                color: secondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  SizedBox(height: 12 * s),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: 18 * s,
                                    ),
                                    child: message == null
                                        ? const SizedBox.shrink()
                                        : Semantics(
                                            liveRegion: true,
                                            child: Text(
                                              message!,
                                              style: TextStyle(
                                                color: error
                                                    ? brandRed
                                                    : secondary,
                                                fontSize: 12 * s,
                                                height: 18 / 12,
                                              ),
                                            ),
                                          ),
                                  ),
                                  if (warning != null)
                                    Text(
                                      warning!,
                                      style: TextStyle(
                                        color: secondary,
                                        fontSize: 12 * s,
                                        height: 18 / 12,
                                      ),
                                    ),
                                  SizedBox(height: 20 * s),
                                  FilledButton(
                                    key: const ValueKey('verification-submit'),
                                    onPressed: busy ? null : onVerify,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: verified
                                          ? brandRed
                                          : const Color(0xFF9EA3AB),
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor: const Color(
                                        0xFF9EA3AB,
                                      ),
                                      minimumSize: Size(
                                        double.infinity,
                                        56 * s,
                                      ),
                                      padding: EdgeInsets.symmetric(
                                        vertical: 16 * s,
                                      ),
                                      shape: const StadiumBorder(),
                                      textStyle: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontSize: 16 * s,
                                        height: 24 / 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    child: Text(
                                      busy
                                          ? 'Memproses…'
                                          : useCode
                                          ? 'Verifikasi email'
                                          : 'Cek status verifikasi',
                                    ),
                                  ),
                                  SizedBox(height: 12 * s),
                                  TextButton(
                                    onPressed: busy || seconds > 0
                                        ? null
                                        : onResend,
                                    style: TextButton.styleFrom(
                                      foregroundColor: brandRed,
                                      minimumSize: Size(
                                        double.infinity,
                                        44 * s,
                                      ),
                                      textStyle: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontSize: 13 * s,
                                        height: 20 / 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    child: Text(
                                      seconds > 0
                                          ? 'Kirim ulang dalam $seconds detik'
                                          : useCode
                                          ? 'Kirim ulang kode'
                                          : 'Kirim ulang tautan',
                                    ),
                                  ),
                                  SizedBox(height: 4 * s),
                                ] else if (warning != null ||
                                    message != null) ...[
                                  SizedBox(height: 16 * s),
                                  Text(
                                    warning ?? message!,
                                    style: TextStyle(
                                      color: secondary,
                                      fontSize: 12 * s,
                                      height: 18 / 12,
                                    ),
                                  ),
                                ],
                                if (verified && onContinue != null) ...[
                                  const SizedBox(height: 24),
                                  FilledButton(
                                    onPressed: busy ? null : onContinue,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: brandRed,
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor: brandRed
                                          .withValues(alpha: .5),
                                      minimumSize: Size(
                                        double.infinity,
                                        56 * s,
                                      ),
                                      textStyle: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontSize: 16 * s,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    child: Text(continueLabel),
                                  ),
                                ],
                                TextButton(
                                  onPressed: busy ? null : onBack,
                                  style: TextButton.styleFrom(
                                    foregroundColor: secondary,
                                    minimumSize: Size(double.infinity, 44 * s),
                                    textStyle: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 13 * s,
                                      height: 20 / 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  child: const Text('Kembali ke Masuk'),
                                ),
                              ],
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
  );
}

class SixDigitCodeField extends StatefulWidget {
  const SixDigitCodeField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.error,
    required this.scale,
  });
  final TextEditingController controller;
  final bool enabled;
  final bool error;
  final double scale;
  @override
  State<SixDigitCodeField> createState() => _SixDigitCodeFieldState();
}

class _SixDigitCodeFieldState extends State<SixDigitCodeField> {
  final _focus = FocusNode();
  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56 * widget.scale,
    child: Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: AnimatedBuilder(
              animation: Listenable.merge([widget.controller, _focus]),
              builder: (_, _) => Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) SizedBox(width: 8 * widget.scale),
                    Expanded(
                      child: Container(
                        key: ValueKey('verification-digit-$i'),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F8),
                          borderRadius: BorderRadius.circular(
                            16 * widget.scale,
                          ),
                          border: Border.all(
                            color:
                                widget.error ||
                                    (_focus.hasFocus &&
                                        i ==
                                            math.min(
                                              widget.controller.text.length,
                                              5,
                                            ))
                                ? brandRed
                                : const Color(0xFFEEEDEF),
                          ),
                        ),
                        child: Text(
                          i < widget.controller.text.length
                              ? widget.controller.text[i]
                              : '',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            color: ink,
                            fontSize: 24 * widget.scale,
                            height: 32 / 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Semantics(
            label: 'Kode verifikasi 6 digit',
            child: TextField(
              key: const ValueKey('verification-code-input'),
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              textInputAction: TextInputAction.done,
              showCursor: false,
              enableInteractiveSelection: false,
              style: const TextStyle(color: Colors.transparent),
              cursorColor: Colors.transparent,
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onTap: () =>
                  widget.controller.selection = TextSelection.collapsed(
                    offset: widget.controller.text.length,
                  ),
            ),
          ),
        ),
      ],
    ),
  );
}

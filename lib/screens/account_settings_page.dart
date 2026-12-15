import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../services/notification_preferences.dart';
import '../services/competition_availability.dart';
import '../widgets/student_navigation.dart';
import 'account_entry.dart';
import 'onboarding.dart';
import 'password_recovery_page.dart';

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({
    super.key,
    required this.user,
    required this.profile,
    required this.accounts,
    this.preferences,
    this.availability,
  });
  final AccountUser user;
  final StudentProfile profile;
  final AccountService accounts;
  final NotificationPreferenceStore? preferences;
  final CompetitionAvailabilityStore? availability;
  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  late final _store = widget.preferences ?? LocalNotificationPreferenceStore();
  NotificationPreferences _value = const NotificationPreferences();
  bool _loading = true, _saving = false, _opening = false, _signingOut = false;
  String? _error;
  bool _loadFailed = false, _loadInFlight = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loadInFlight || !mounted) return;
    _loadInFlight = true;
    if (!_loading) setState(() => _loading = true);
    try {
      final value = await _store.load(widget.user.uid);
      if (mounted) {
        setState(() {
          _value = value;
          _error = null;
          _loadFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Pilihan notifikasi belum dapat dimuat. Coba lagi.';
          _loadFailed = true;
        });
      }
    } finally {
      _loadInFlight = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(bool invitation) async {
    if (_loading || _saving || _loadFailed || _signingOut) return;
    final next = NotificationPreferences(
      invitations: invitation ? !_value.invitations : _value.invitations,
      deadlines: invitation ? _value.deadlines : !_value.deadlines,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _store.save(widget.user.uid, next);
      if (mounted) setState(() => _value = next);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Pilihan belum tersimpan. Coba ubah kembali.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _back() {
    if (!_signingOut && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  Future<void> _password() async {
    if (_opening || _signingOut) return;
    _opening = true;
    try {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => PasswordRecoveryPage(
            user: widget.user,
            accounts: widget.accounts,
          ),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _logout(double s) async {
    if (_opening || _signingOut) return;
    _opening = true;
    final accounts = widget.accounts;
    final role = widget.user.isLecturer ? 'Dosen' : 'Mahasiswa';
    var busy = false, closing = false;
    String? error;
    void close(BuildContext ctx) {
      if (busy ||
          closing ||
          !ctx.mounted ||
          ModalRoute.of(ctx)?.isCurrent != true) {
        return;
      }
      closing = true;
      Navigator.pop(ctx);
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        enableDrag: false,
        useSafeArea: true,
        backgroundColor: Colors.white,
        barrierColor: homeInk.withValues(alpha: .48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28 * s)),
        ),
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, update) => PopScope(
            canPop: !busy,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) closing = true;
            },
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24 * s,
                  24 * s,
                  24 * s,
                  math.max(34 * s, MediaQuery.viewPaddingOf(ctx).bottom),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 36 * s,
                        height: 4 * s,
                        decoration: BoxDecoration(
                          color: homeBorder,
                          borderRadius: BorderRadius.circular(2 * s),
                        ),
                      ),
                    ),
                    SizedBox(height: 16 * s),
                    Text(
                      'Keluar dari TemuTim?',
                      style: _text(
                        24,
                        32,
                        s,
                        weight: FontWeight.w700,
                      ).copyWith(fontFamily: 'Inter'),
                    ),
                    SizedBox(height: 8 * s),
                    Text(
                      'Masuk kembali untuk mengakses profil\ndan tim lombamu.',
                      style: _text(14, 22, s, color: homeMuted),
                    ),
                    if (error != null)
                      Padding(
                        padding: EdgeInsets.only(top: 12 * s),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error!,
                            style: _text(12, 18, s, color: homeRed),
                          ),
                        ),
                      ),
                    SizedBox(height: 24 * s),
                    _button(
                      busy ? 'Keluar…' : 'Ya, keluar',
                      s,
                      busy
                          ? null
                          : () async {
                              if (busy || closing || _signingOut) return;
                              update(() => busy = true);
                              _signingOut = true;
                              try {
                                await accounts.signOut();
                                if (!mounted) return;
                                closing = true;
                                final navigator = Navigator.of(context);
                                navigator.pushAndRemoveUntil<void>(
                                  MaterialPageRoute(
                                    builder: (_) => const OnboardingPage(),
                                  ),
                                  (_) => false,
                                );
                                navigator.push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => AccountEntryPage(
                                      role: role,
                                      register: false,
                                      service: accounts,
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (ctx.mounted) {
                                  update(
                                    () => error = accountProblem(e).message,
                                  );
                                }
                              } finally {
                                if (!closing) {
                                  _signingOut = false;
                                  if (ctx.mounted) update(() => busy = false);
                                }
                              }
                            },
                      key: const ValueKey('settings-confirm-logout'),
                    ),
                    SizedBox(height: 12 * s),
                    _button(
                      'Batal',
                      s,
                      busy ? null : () => close(ctx),
                      outline: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  TextStyle _text(
    double size,
    double line,
    double s, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size * s,
    height: line / size,
    color: color,
    fontWeight: weight,
  );
  Widget _icon(String name, double size, double s, {Color color = homeRed}) =>
      Image.asset(
        'assets/temutim/settings-$name.png',
        width: size * s,
        height: size * s,
        color: color,
        excludeFromSemantics: true,
      );
  Widget _button(
    String label,
    double s,
    VoidCallback? onPressed, {
    bool outline = false,
    Key? key,
  }) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      key: key,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: outline ? Colors.white : homeRed,
        foregroundColor: outline ? homeRed : Colors.white,
        minimumSize: Size(double.infinity, 56 * s),
        padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 16 * s),
        shape: StadiumBorder(
          side: outline ? const BorderSide(color: homeRed) : BorderSide.none,
        ),
        textStyle: _text(16, 24, s, weight: FontWeight.w600),
      ),
      child: Text(label),
    ),
  );
  Widget _row(
    String title,
    String description,
    String icon,
    double s, {
    VoidCallback? onTap,
    bool? value,
    Key? key,
  }) => InkWell(
    key: key,
    onTap: onTap,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: (value == null ? 64 : 72) * s),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 10 * s),
        child: Row(
          children: [
            Container(
              width: 32 * s,
              height: 32 * s,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: homePink,
                borderRadius: BorderRadius.circular(10 * s),
              ),
              child: _icon(icon, 18, s),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _text(14, 22, s, weight: FontWeight.w600)),
                  SizedBox(height: 2 * s),
                  Text(description, style: _text(12, 18, s, color: homeMuted)),
                ],
              ),
            ),
            SizedBox(width: 12 * s),
            if (value == null)
              _icon('chevronright', 20, s, color: homeMuted)
            else
              Semantics(
                label: 'Notifikasi ${title.toLowerCase()}',
                toggled: value,
                enabled: onTap != null,
                onTap: onTap,
                child: ExcludeSemantics(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44 * s,
                    height: 26 * s,
                    padding: EdgeInsets.all(3 * s),
                    decoration: BoxDecoration(
                      color: value ? homeRed : homeMuted,
                      borderRadius: BorderRadius.circular(13 * s),
                    ),
                    alignment: value
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: 20 * s,
                      height: 20 * s,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  Widget _group(List<Widget> children, double s) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: homeCardShadowColor,
    clipBehavior: Clip.antiAlias,
    shape: homeCardShape(large: true),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16 * s),
              child: const Divider(height: 1, thickness: 1, color: homeBorder),
            ),
          children[i],
        ],
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: SafeArea(
        top: false,
        child: StudentNavigation(
          selected: 'Profil',
          scale: math.min(1.25, MediaQuery.sizeOf(context).width / 390),
          enabledTabs: _signingOut
              ? const {}
              : const {'Beranda', 'Lomba', 'Tim', 'Profil'},
          onSelected: (tab) {
            if (tab != 'Profil' && !_opening && !_signingOut) {
              Navigator.pop(context, tab);
            }
          },
        ),
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final s = math.min(1.25, c.maxWidth / 390),
              top = math.max(44 * s, MediaQuery.viewPaddingOf(context).top),
              bottom = math.max(
                34 * s,
                MediaQuery.viewPaddingOf(context).bottom,
              );
          final enabled = !_loading && !_saving && !_loadFailed && !_signingOut;
          return Column(
            children: [
              SizedBox(height: top),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16 * s),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 64 * s),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke profil',
                        onPressed: _back,
                        icon: Image.asset(
                          'assets/temutim/detail-back.png',
                          width: 20 * s,
                          height: 20 * s,
                          excludeFromSemantics: true,
                        ),
                      ),
                      SizedBox(width: 8 * s),
                      Expanded(
                        child: Text(
                          'Pengaturan akun',
                          style: _text(18, 24, s, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('settings-scroll'),
                  padding: EdgeInsets.fromLTRB(24 * s, 8 * s, 24 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        constraints: BoxConstraints(minHeight: 88 * s),
                        padding: EdgeInsets.all(16 * s),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20 * s),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF781D32),
                              homeRed,
                              Color(0xFFED8294),
                            ],
                            stops: [0, .65, 1],
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44 * s,
                              height: 44 * s,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: homePink,
                                borderRadius: BorderRadius.circular(16 * s),
                              ),
                              child: Text(
                                widget.profile.fullName
                                    .trim()
                                    .characters
                                    .first
                                    .toUpperCase(),
                                style: _text(
                                  18,
                                  24,
                                  s,
                                  color: homeRed,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(width: 12 * s),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.profile.fullName,
                                    style: _text(
                                      14,
                                      22,
                                      s,
                                      color: Colors.white,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(height: 4 * s),
                                  Text(
                                    widget.user.email,
                                    style: _text(
                                      12,
                                      18,
                                      s,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20 * s),
                      Text(
                        'Akun',
                        style: _text(18, 24, s, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8 * s),
                      _group([
                        _row(
                          'Kelola profil',
                          'Skill, minat lomba, dan portofolio',
                          'userround',
                          s,
                          onTap: _back,
                          key: const ValueKey('settings-profile'),
                        ),
                        _row(
                          'Atur ulang kata sandi',
                          'Kirim tautan reset melalui email UPI',
                          'keyround',
                          s,
                          onTap: _password,
                          key: const ValueKey('settings-password'),
                        ),
                      ], s),
                      SizedBox(height: 20 * s),
                      Text(
                        'Notifikasi',
                        style: _text(18, 24, s, weight: FontWeight.w600),
                      ),
                      SizedBox(height: 8 * s),
                      _group([
                        _row(
                          'Undangan tim',
                          'Kabar saat ada undangan untukmu',
                          'mail',
                          s,
                          value: _value.invitations,
                          onTap: enabled ? () => _toggle(true) : null,
                          key: const ValueKey('settings-invitations'),
                        ),
                        _row(
                          'Tenggat lomba',
                          'Pengingat batas pendaftaran lomba',
                          'calendardays',
                          s,
                          value: _value.deadlines,
                          onTap: enabled ? () => _toggle(false) : null,
                          key: const ValueKey('settings-deadlines'),
                        ),
                      ], s),
                      if (_loading || _saving)
                        Padding(
                          padding: EdgeInsets.only(top: 8 * s),
                          child: Text(
                            _loading ? 'Memuat pilihan…' : 'Menyimpan pilihan…',
                            style: _text(12, 18, s, color: homeMuted),
                          ),
                        ),
                      if (_error != null)
                        Padding(
                          padding: EdgeInsets.only(top: 8 * s),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: _text(12, 18, s, color: homeRed),
                            ),
                          ),
                        ),
                      if (_loadFailed)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _loading ? null : _load,
                            child: const Text('Muat ulang pilihan'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 24 * s,
                  vertical: 10 * s,
                ),
                child: _button(
                  'Keluar akun',
                  s,
                  () => _logout(s),
                  outline: true,
                  key: const ValueKey('settings-logout'),
                ),
              ),
              SizedBox(height: bottom),
            ],
          );
        },
      ),
    ),
  );
}

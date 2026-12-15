import 'package:flutter/material.dart';

import '../services/account_service.dart';
import '../services/supabase_account_service.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/lecturer_ui.dart';
import '../widgets/student_navigation.dart';
import 'account_entry.dart';
import 'onboarding.dart';
import 'password_recovery_page.dart';
import '../widgets/authenticated_brand_header.dart';
import '../widgets/temutim_design_system.dart';

class LecturerProfilePage extends StatefulWidget {
  const LecturerProfilePage({super.key, required this.user, this.accounts});
  final AccountUser user;
  final AccountService? accounts;

  @override
  State<LecturerProfilePage> createState() => _LecturerProfilePageState();
}

class _LecturerProfilePageState extends State<LecturerProfilePage> {
  bool _available = true;
  bool _busy = false;

  AccountService get _accounts =>
      widget.accounts ??
      SupabaseAccountService(client: Supabase.instance.client);

  Future<void> _password() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PasswordRecoveryPage(user: widget.user, accounts: _accounts),
      ),
    );
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _accounts.signOut();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      navigator.pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
        (_) => false,
      );
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => AccountEntryPage(
            role: 'Dosen',
            register: false,
            service: _accounts,
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(accountProblem(error).message)));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (MediaQuery.sizeOf(context).width / 390)
        .clamp(.85, 1.2)
        .toDouble();
    final name = widget.user.name.isEmpty ? 'Dosen TemuTim' : widget.user.name;
    return Scaffold(
      backgroundColor: const Color(0xfff7f7f8),
      bottomNavigationBar: SafeArea(
        top: false,
        child: LecturerNavigation(
          selected: 'Profil',
          scale: s,
          enabled: !_busy,
          onSelected: (tab) {
            if (tab != 'Profil' && !_busy) Navigator.pop(context, tab);
          },
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 32),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: AuthenticatedBrandHeader(
                role: AuthenticatedHeaderRole.lecturer,
              ),
            ),
            const SizedBox(height: authenticatedHeaderContentGap),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8 * s),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: homeInk,
                  ),
                  Text(
                    'Pengaturan akun',
                    style: lecturerText(
                      17 * s,
                      24 * s,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(24 * s, 12 * s, 24 * s, 30 * s),
                children: [
                  Container(
                    padding: EdgeInsets.all(16 * s),
                    decoration: BoxDecoration(
                      gradient: temutimWarmRedGradient,
                      borderRadius: BorderRadius.circular(18 * s),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52 * s,
                          height: 52 * s,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16 * s),
                          ),
                          child: Text(
                            name.characters.first.toUpperCase(),
                            style: lecturerText(
                              19 * s,
                              24 * s,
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
                                name,
                                style: lecturerText(
                                  14 * s,
                                  20 * s,
                                  color: Colors.white,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 3 * s),
                              Text(
                                widget.user.email,
                                style: lecturerText(
                                  11 * s,
                                  16 * s,
                                  color: Colors.white.withValues(alpha: .9),
                                ),
                              ),
                              if (widget.user.nip.isNotEmpty)
                                Text(
                                  'NIP ${widget.user.nip}',
                                  style: lecturerText(
                                    11 * s,
                                    16 * s,
                                    color: Colors.white.withValues(alpha: .9),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 22 * s),
                  _heading('Akun', s),
                  _item(
                    Icons.person_outline_rounded,
                    'Kelola profil',
                    'Nama, email kampus, dan NIP',
                    _showProfileDialog,
                    s,
                  ),
                  _item(
                    Icons.key_outlined,
                    'Atur ulang kata sandi',
                    'Kirim tautan reset melalui email UPI',
                    _password,
                    s,
                  ),
                  SizedBox(height: 22 * s),
                  _heading('Kesiapan kolaborasi', s),
                  _item(
                    Icons.people_outline_rounded,
                    'Ketersediaan menerima mahasiswa',
                    _available
                        ? 'Profil dapat muncul pada rekomendasi'
                        : 'Tidak menerima undangan untuk sementara',
                    () => setState(() => _available = !_available),
                    s,
                    trailing: Switch(
                      value: _available,
                      onChanged: (_) =>
                          setState(() => _available = !_available),
                      activeThumbColor: homeRed,
                    ),
                  ),
                  _item(
                    Icons.assignment_outlined,
                    'Kegiatan aktif',
                    'Lihat ringkasan kebutuhan mahasiswa yang sedang berjalan',
                    () => Navigator.pop(context, 'Kegiatan'),
                    s,
                  ),
                  SizedBox(height: 30 * s),
                  OutlinedButton(
                    onPressed: _busy ? null : _logout,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: homeRed,
                      side: const BorderSide(color: homeRed),
                      minimumSize: Size.fromHeight(50 * s),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      _busy ? 'Keluar…' : 'Keluar akun',
                      style: lecturerText(
                        14 * s,
                        22 * s,
                        color: homeRed,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String value, double s) => Padding(
    padding: EdgeInsets.only(bottom: 8 * s),
    child: Text(
      value,
      style: lecturerText(16 * s, 22 * s, weight: FontWeight.w600),
    ),
  );

  Widget _item(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
    double s, {
    Widget? trailing,
  }) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: lecturerCardShadowColor,
    shape: lecturerCardShape(),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: onTap,
      leading: Container(
        width: 34 * s,
        height: 34 * s,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: homePink,
          borderRadius: BorderRadius.circular(10 * s),
        ),
        child: Icon(icon, size: 19 * s, color: homeRed),
      ),
      title: Text(
        title,
        style: lecturerText(13 * s, 18 * s, weight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: lecturerText(11 * s, 16 * s, color: homeMuted),
      ),
      trailing:
          trailing ??
          Icon(Icons.chevron_right_rounded, color: homeMuted, size: 22 * s),
    ),
  );

  Future<void> _showProfileDialog() => showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: temutimCardBorderColor),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: homePink,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.badge_outlined,
                      color: homeRed,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profil dosen',
                          style: lecturerText(18, 25, weight: FontWeight.w700),
                        ),
                        Text(
                          'Informasi akun dan institusi',
                          style: lecturerText(11, 17, color: homeMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _profileInfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Nama lengkap',
                value: widget.user.name.isEmpty ? 'Dosen' : widget.user.name,
              ),
              const SizedBox(height: 8),
              _profileInfoRow(
                icon: Icons.alternate_email_rounded,
                label: 'Email kampus',
                value: widget.user.email,
              ),
              const SizedBox(height: 8),
              _profileInfoRow(
                icon: Icons.numbers_rounded,
                label: 'NIP',
                value: widget.user.nip.isEmpty
                    ? 'Belum tersedia'
                    : widget.user.nip,
              ),
              const SizedBox(height: 8),
              _profileInfoRow(
                icon: Icons.account_balance_outlined,
                label: 'Peran & institusi',
                value: 'Dosen · Universitas Pendidikan Indonesia',
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: FilledButton.styleFrom(
                    backgroundColor: homeRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                    textStyle: lecturerText(
                      14,
                      20,
                      color: Colors.white,
                      weight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _profileInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: temutimCardDecoration(compact: true, boxShadow: const []),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: homePink,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: homeRed, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: lecturerText(
                  10,
                  15,
                  color: homeMuted,
                  weight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: lecturerText(12, 18, weight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}

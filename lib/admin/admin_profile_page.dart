import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../models/admin_dashboard_metrics.dart';
import '../models/admin_report.dart';
import '../screens/account_entry.dart';
import '../screens/account_session.dart';
import '../screens/onboarding.dart';
import '../services/account_service.dart';
import '../services/competition_repository.dart';
import 'admin_ui.dart';
import 'admin_excel_export.dart';
import '../widgets/authenticated_brand_header.dart';
import '../widgets/temutim_design_system.dart';

class AdminProfilePage extends StatefulWidget {
  const AdminProfilePage({
    super.key,
    required this.user,
    required this.accounts,
    required this.metrics,
    required this.repository,
  });
  final AccountUser user;
  final AccountService accounts;
  final AdminDashboardMetrics? metrics;
  final CompetitionRepository repository;

  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  bool _busy = false;
  bool _exporting = false;

  Future<void> _resetPassword() => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        PasswordResetDialog(service: widget.accounts, email: widget.user.email),
  );

  Future<void> _logout() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: temutimCardBorderColor),
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(
          'Keluar dari akun Admin?',
          style: adminText(18, 25, weight: FontWeight.w700),
        ),
        content: Text(
          'Kamu perlu masuk kembali untuk membuka dashboard Admin.',
          style: adminText(13, 20, color: adminMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: adminRed),
            child: Text(
              'Batal',
              style: adminText(
                14,
                20,
                color: adminRed,
                weight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: adminRed,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            ),
            child: Text(
              'Keluar',
              style: adminText(
                14,
                20,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (approved != true || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.accounts.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
        (_) => false,
      );
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AccountEntryPage(
            role: 'Admin',
            register: false,
            service: widget.accounts,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _downloadReport() async {
    if (_exporting) return;
    if (widget.metrics == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ringkasan kampus masih dimuat.')),
      );
      return;
    }
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: temutimCardBorderColor),
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(
          'Apakah Anda yakin ingin mengunduh?',
          style: adminText(18, 25, weight: FontWeight.w700),
        ),
        content: Text(
          'Laporan berisi ringkasan mahasiswa, dosen, kolaborasi, dan lomba kampus.',
          style: adminText(13, 20, color: adminMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: adminRed),
            child: Text(
              'Batal',
              style: adminText(
                14,
                20,
                color: adminRed,
                weight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: adminRed,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(
              'Unduh',
              style: adminText(
                14,
                20,
                color: Colors.white,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _exporting = true);
    try {
      final now = DateTime.now();
      final competitions = await widget.repository.watchForAdmin().first;
      final report = AdminReport.fromCompetitions(competitions, now: now);
      final bytes = buildAdminReportWorkbook(
        generatedAt: now,
        metrics: widget.metrics!,
        competitionReport: report,
      );
      final date =
          '${now.year}${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}';
      final time =
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}'
          '${now.second.toString().padLeft(2, '0')}';
      final fileName = 'TemuTim_Dashboard_Manajerial_v3_${date}_$time.xlsx';
      final saved = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (mounted && saved != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$fileName berhasil disimpan.')));
      }
    } catch (error, stackTrace) {
      debugPrint('Admin Excel export gagal: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 12),
            content: Text(
              error.toString(),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Color(0xFFFFF9FB),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFAFC), Color(0xFFFFF4F7), Color(0xFFFFFBFC)],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          top: 10,
          right: -80,
          child: _softCircle(210, const Color(0xFFFFDDE5)),
        ),
        Positioned(
          top: 190,
          right: -112,
          child: _softCircle(260, const Color(0xFFFFE7EC)),
        ),
        Column(
          children: [
            _profileHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                children: [
                  _profileCard(),
                  const SizedBox(height: 18),
                  Text(
                    'Pengaturan Akun',
                    style: adminText(18, 24, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  _settingCard(
                    icon: Icons.verified_user_outlined,
                    title: 'Status email',
                    subtitle: widget.user.emailVerified
                        ? 'Email akun sudah terverifikasi.'
                        : 'Email akun belum terverifikasi.',
                    trailing: _verificationBadge(widget.user.emailVerified),
                  ),
                  const SizedBox(height: 8),
                  _settingCard(
                    icon: Icons.lock_reset_rounded,
                    title: 'Pulihkan kata sandi',
                    subtitle: 'Kirim tautan untuk mengatur ulang kata sandi ke email akun.',
                    onTap: _resetPassword,
                  ),
                  const SizedBox(height: 8),
                  _settingCard(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang TemuTim',
                    subtitle: 'Platform kolaborasi lomba dan kegiatan kampus.',
                    onTap: _showAbout,
                  ),
                  const SizedBox(height: 8),
                  _settingCard(
                    icon: Icons.download_rounded,
                    title: _exporting
                        ? 'Menyiapkan laporan...'
                        : 'Unduh laporan Excel',
                    subtitle:
                        'Ringkasan mahasiswa, dosen, kolaborasi, dan lomba.',
                    onTap: _exporting ? null : _downloadReport,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _logout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: adminRed,
                        side: const BorderSide(color: adminRed, width: 1.3),
                        shape: const StadiumBorder(),
                        textStyle: adminText(16, 22, weight: FontWeight.w700),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 22),
                      label: Text(_busy ? 'Keluar…' : 'Keluar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _profileHeader() => Padding(
    padding: authenticatedPageInsets.copyWith(bottom: 10),
    child: const AuthenticatedBrandHeader(role: AuthenticatedHeaderRole.admin),
  );

  Widget _softCircle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
      ),
    ),
  );

  Widget _profileCard() => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: temutimWarmRedGradient),
          ),
        ),
        const Positioned.fill(
          child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE9E7),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  (widget.user.name.isEmpty ? 'A' : widget.user.name[0])
                      .toUpperCase(),
                  style: adminText(
                    23,
                    30,
                    color: temutimBurgundy,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user.name.isEmpty
                          ? 'Admin TemuTim'
                          : widget.user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: adminText(
                        16,
                        21,
                        color: Colors.white,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: adminText(
                        11,
                        17,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .22),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CustomPaint(
                      size: Size(14, 14),
                      painter: _GoldCrownPainter(),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Admin Kampus',
                      style: adminText(
                        10,
                        14,
                        color: Colors.white,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _verificationBadge(bool verified) {
    final color = verified ? const Color(0xFF0E9B62) : adminRed;
    final background = verified ? const Color(0xFFDDF7E9) : adminPink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.check_circle_rounded : Icons.error_rounded,
            color: color,
            size: 17,
          ),
          const SizedBox(width: 5),
          Text(
            verified ? 'Terverifikasi' : 'Belum verifikasi',
            style: adminText(10, 14, color: color, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _settingCard({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) => Material(
    color: Colors.white,
    elevation: 1,
    shadowColor: adminCardShadowColor,
    shape: adminCardShape(large: true),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: adminPink,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: adminRed, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: adminText(14, 19, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: adminText(11, 16, color: adminMuted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : const Icon(
                        Icons.chevron_right_rounded,
                        color: adminMuted,
                        size: 25,
                      )),
          ],
        ),
      ),
    ),
  );

  Future<void> _showAbout() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tentang TemuTim',
              style: adminText(20, 27, weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'TemuTim membantu mahasiswa dan dosen menemukan kolaborator untuk lomba dan kegiatan kampus berdasarkan kebutuhan serta kompetensi.',
              style: adminText(13, 20, color: adminMuted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _GoldCrownPainter extends CustomPainter {
  const _GoldCrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final goldPaint = Paint()
      ..color = const Color(0xFFFFC928)
      ..style = PaintingStyle.fill;
    final crown = Path()
      ..moveTo(size.width * 0.08, size.height * 0.25)
      ..lineTo(size.width * 0.34, size.height * 0.48)
      ..lineTo(size.width * 0.5, size.height * 0.08)
      ..lineTo(size.width * 0.67, size.height * 0.48)
      ..lineTo(size.width * 0.93, size.height * 0.23)
      ..lineTo(size.width * 0.82, size.height * 0.76)
      ..lineTo(size.width * 0.18, size.height * 0.76)
      ..close();
    canvas.drawPath(crown, goldPaint);
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        size.width * 0.17,
        size.height * 0.72,
        size.width * 0.83,
        size.height * 0.92,
        topLeft: const Radius.circular(2),
        topRight: const Radius.circular(2),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      ),
      goldPaint,
    );
    for (final point in <Offset>[
      Offset(size.width * 0.08, size.height * 0.19),
      Offset(size.width * 0.5, size.height * 0.06),
      Offset(size.width * 0.93, size.height * 0.17),
    ]) {
      canvas.drawCircle(point, size.width * 0.075, goldPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GoldCrownPainter oldDelegate) => false;
}

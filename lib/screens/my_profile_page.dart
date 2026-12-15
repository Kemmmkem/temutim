import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../widgets/student_navigation.dart';
import '../widgets/portfolio_preview.dart';
import '../widgets/temutim_design_system.dart';
import '../widgets/authenticated_brand_header.dart';

class MyProfilePage extends StatelessWidget {
  const MyProfilePage({
    super.key,
    required this.profile,
    required this.user,
    required this.onEdit,
    required this.onNavigate,
    required this.onInvitations,
    this.onSettings,
  });
  final StudentProfile profile;
  final AccountUser user;
  final VoidCallback onEdit, onInvitations;
  final VoidCallback? onSettings;
  final ValueChanged<String> onNavigate;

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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final s = math.min(1.25, constraints.maxWidth / 390);
          final top = MediaQuery.viewPaddingOf(context).top + 32;
          final bottom = math.max(
            34 * s,
            MediaQuery.viewPaddingOf(context).bottom,
          );
          TextStyle text(
            double size,
            double line, {
            Color color = homeInk,
            FontWeight weight = FontWeight.w400,
          }) => TextStyle(
            fontFamily: 'Manrope',
            fontSize: size * s,
            height: line / size,
            color: color,
            fontWeight: weight,
          );
          Widget gap(double n) => SizedBox(height: n * s);
          Widget heading(String label) => Row(
            children: [
              Container(
                width: 4 * s,
                height: 19 * s,
                decoration: BoxDecoration(
                  color: homeRed,
                  borderRadius: BorderRadius.circular(4 * s),
                ),
              ),
              SizedBox(width: 9 * s),
              Text(label, style: text(17, 23, weight: FontWeight.w700)),
            ],
          );
          Widget chips(List<String> ids, Map<String, String> labels) => Wrap(
            spacing: 8 * s,
            runSpacing: 8 * s,
            children: ids.isEmpty
                ? [
                    Text(
                      'Belum ditambahkan',
                      style: text(13, 20, color: homeMuted),
                    ),
                  ]
                : [
                    for (final id in ids)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12 * s,
                          vertical: 8 * s,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8F7),
                          border: Border.all(color: const Color(0xFFF4DDE0)),
                          borderRadius: BorderRadius.circular(14 * s),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6 * s,
                              height: 6 * s,
                              decoration: const BoxDecoration(
                                color: homeRed,
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: 7 * s),
                            Text(
                              labels[id] ?? id,
                              style: text(
                                12,
                                18,
                                color: homeInk,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
          );
          Widget icon(String asset, double size, {Color? color}) => Image.asset(
            'assets/temutim/$asset.png',
            width: size * s,
            height: size * s,
            color: color,
            excludeFromSemantics: true,
          );
          Widget identityRow({
            required IconData iconData,
            required String label,
            required String value,
          }) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(iconData, size: 19 * s, color: homeRed),
              SizedBox(width: 11 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text(12, 18, color: homeMuted)),
                    SizedBox(height: 2 * s),
                    Text(value, style: text(13, 19, weight: FontWeight.w500)),
                  ],
                ),
              ),
            ],
          );
          Widget profilePanel(List<Widget> children) => Container(
            decoration: homeCardDecoration(large: true),
            child: Column(children: children),
          );
          Widget labeledChips(
            String label,
            List<String> ids,
            Map<String, String> labels,
          ) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text(13, 19, weight: FontWeight.w600)),
              SizedBox(height: 10 * s),
              chips(ids, labels),
            ],
          );
          Widget attachmentRow({
            required Key key,
            required String title,
            required String description,
            required VoidCallback onTap,
          }) => Material(
            color: Colors.transparent,
            child: InkWell(
              key: key,
              onTap: onTap,
              borderRadius: BorderRadius.circular(16 * s),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 15 * s,
                  vertical: 14 * s,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40 * s,
                      height: 40 * s,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: homePink,
                        borderRadius: BorderRadius.circular(13 * s),
                      ),
                      child: icon('candidate-file', 21, color: homeRed),
                    ),
                    SizedBox(width: 12 * s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: text(13, 19, weight: FontWeight.w600),
                          ),
                          SizedBox(height: 3 * s),
                          Text(
                            description,
                            style: text(12, 17, color: homeMuted),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8 * s),
                    icon('candidate-open', 18, color: homeMuted),
                  ],
                ),
              ),
            ),
          );
          final initials = profile.fullName
              .trim()
              .split(RegExp(r'\s+'))
              .where((p) => p.isNotEmpty)
              .take(2)
              .map((p) => p.characters.first)
              .join()
              .toUpperCase();
          final portfolio = profile.portfolio;
          final certificate = profile.certificate;
          return Column(
            children: [
              SizedBox(height: top),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: AuthenticatedBrandHeader(
                  role: AuthenticatedHeaderRole.student,
                ),
              ),
              const SizedBox(height: authenticatedHeaderContentGap),
              SizedBox(
                height: 64 * s,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16 * s),
                  child: Row(
                    children: [
                      Tooltip(
                        message: 'Kembali',
                        child: Semantics(
                          label: 'Kembali',
                          button: true,
                          child: InkWell(
                            key: const ValueKey('profile-back'),
                            borderRadius: BorderRadius.circular(22 * s),
                            onTap: () => onNavigate('Beranda'),
                            child: SizedBox(
                              width: 44 * s,
                              height: 44 * s,
                              child: Center(
                                child: icon('detail-back', 20, color: homeInk),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8 * s),
                      Expanded(
                        child: Text(
                          'Profil',
                          style: text(18, 24, weight: FontWeight.w600),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('profile-invitations'),
                        tooltip: 'Undangan',
                        onPressed: onInvitations,
                        constraints: BoxConstraints.tightFor(
                          width: 44 * s,
                          height: 44 * s,
                        ),
                        icon: icon('home-mail', 20, color: homeRed),
                      ),
                      if (onSettings != null)
                        IconButton(
                          key: const ValueKey('profile-settings'),
                          tooltip: 'Pengaturan akun',
                          onPressed: onSettings,
                          constraints: BoxConstraints.tightFor(
                            width: 44 * s,
                            height: 44 * s,
                          ),
                          icon: icon('settings-settings', 20, color: homeRed),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('my-profile-scroll'),
                  padding: EdgeInsets.fromLTRB(20 * s, 8 * s, 20 * s, 24 * s),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        key: const ValueKey('my-profile-hero'),
                        borderRadius: BorderRadius.circular(24 * s),
                        child: Stack(
                          children: [
                            const Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: temutimWarmRedGradient,
                                ),
                              ),
                            ),
                            const Positioned.fill(
                              child: CustomPaint(
                                painter: TemuTimWarmGradientArtwork(),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(14 * s),
                              child: Row(
                                children: [
                                  Container(
                                    width: 52 * s,
                                    height: 52 * s,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFFE9E7),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      initials,
                                      style: text(
                                        23,
                                        30,
                                        color: temutimBurgundy,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12 * s),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          profile.fullName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text(
                                            16,
                                            21,
                                            color: Colors.white,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        SizedBox(height: 2 * s),
                                        Text(
                                          '${programStudies[profile.programStudyId] ?? profile.programStudyId} · UPI',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text(
                                            12,
                                            17,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 8 * s),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 9 * s,
                                      vertical: 8 * s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: .16,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        22 * s,
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: .22,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.badge_outlined,
                                          size: 14 * s,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 5 * s),
                                        Text(
                                          'NIM ${profile.nim}',
                                          style: text(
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
                      ),
                      gap(22),
                      heading('Keahlian & minat'),
                      gap(11),
                      profilePanel([
                        Padding(
                          padding: EdgeInsets.all(15 * s),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              labeledChips(
                                'Skill utama',
                                profile.skillIds,
                                profileSkills,
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 14 * s),
                                child: Divider(height: 1, color: homeBorder),
                              ),
                              labeledChips(
                                'Minat lomba',
                                profile.interestIds,
                                competitionInterests,
                              ),
                            ],
                          ),
                        ),
                      ]),
                      gap(20),
                      heading('Pengalaman & karya'),
                      gap(11),
                      profilePanel([
                        Padding(
                          padding: EdgeInsets.all(15 * s),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40 * s,
                                height: 40 * s,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: homePink,
                                  borderRadius: BorderRadius.circular(13 * s),
                                ),
                                child: icon(
                                  'candidate-file',
                                  21,
                                  color: homeRed,
                                ),
                              ),
                              SizedBox(width: 12 * s),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile.experience.trim().isEmpty
                                          ? 'Belum ada pengalaman'
                                          : 'Pengalaman tersimpan',
                                      style: text(
                                        13,
                                        19,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: 3 * s),
                                    Text(
                                      profile.experience.trim().isEmpty
                                          ? 'Tambahkan pengalaman agar calon anggota tim mengenal kontribusimu.'
                                          : profile.experience,
                                      style: text(12, 17, color: homeMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          indent: 15 * s,
                          endIndent: 15 * s,
                          color: homeBorder,
                        ),
                        attachmentRow(
                          key: const ValueKey('my-certificate'),
                          title:
                              certificate?['name']?.toString() ??
                              'Belum ada sertifikat',
                          description: certificate == null
                              ? 'Bukti pengalaman · PDF, JPG, atau PNG'
                              : portfolioDescription(certificate),
                          onTap: certificate == null
                              ? onEdit
                              : () => showPortfolioPreview(
                                  context,
                                  user: user,
                                  metadata: certificate,
                                  title: 'Sertifikat pengalaman',
                                ),
                        ),
                        Divider(
                          height: 1,
                          indent: 15 * s,
                          endIndent: 15 * s,
                          color: homeBorder,
                        ),
                        attachmentRow(
                          key: const ValueKey('my-portfolio'),
                          title:
                              portfolio?['name']?.toString() ??
                              'Belum ada portofolio',
                          description: portfolio == null
                              ? 'Portofolio · PDF, JPG, atau PNG'
                              : portfolioDescription(portfolio),
                          onTap: portfolio == null
                              ? onEdit
                              : () => showPortfolioPreview(
                                  context,
                                  user: user,
                                  metadata: portfolio,
                                ),
                        ),
                      ]),
                      gap(20),
                      heading('Identitas mahasiswa'),
                      gap(11),
                      profilePanel([
                        Padding(
                          padding: EdgeInsets.all(15 * s),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              identityRow(
                                iconData: Icons.mail_outline_rounded,
                                label: 'Email kampus',
                                value: user.email,
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 13 * s),
                                child: Divider(height: 1, color: homeBorder),
                              ),
                              identityRow(
                                iconData: Icons.account_balance_outlined,
                                label: 'Perguruan tinggi',
                                value: 'Universitas Pendidikan Indonesia',
                              ),
                            ],
                          ),
                        ),
                      ]),
                      gap(20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const ValueKey('edit-profile'),
                          onPressed: onEdit,
                          style: FilledButton.styleFrom(
                            backgroundColor: homeRed,
                            foregroundColor: Colors.white,
                            minimumSize: Size(double.infinity, 50 * s),
                            padding: EdgeInsets.symmetric(vertical: 13 * s),
                            shape: const StadiumBorder(),
                            textStyle: text(16, 24, weight: FontWeight.w600),
                          ),
                          child: const Text('Edit profil'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              StudentNavigation(
                selected: 'Profil',
                onSelected: onNavigate,
                scale: s,
                showInvitationShortcut: false,
              ),
              SizedBox(height: bottom),
            ],
          );
        },
      ),
    ),
  );
}

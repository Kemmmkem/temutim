import 'package:flutter/material.dart';

import '../models/lecturer_activity.dart';
import '../models/lecturer_role_catalog.dart';
import '../models/student_directory.dart';
import '../models/student_profile.dart';
import 'lecturer_ui.dart';
import 'student_navigation.dart';

/// Reviews only the public readiness fields before explicit publication.
class FacultyReadinessReview extends StatelessWidget {
  const FacultyReadinessReview({
    super.key,
    required this.entry,
    required this.onCancel,
    required this.onAllow,
  });
  final StudentDirectoryEntry entry;
  final VoidCallback onCancel, onAllow;

  Widget _icon(String name, {double size = 20}) => Image.asset(
    'assets/temutim/$name.png',
    width: size,
    height: size,
    color: homeRed,
    excludeFromSemantics: true,
  );

  Widget _fact(String icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: homePink,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: _icon(icon, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: lecturerText(12, 18, color: homeMuted)),
              const SizedBox(height: 3),
              Text(value, style: lecturerText(14, 22, weight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final initials = entry.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight:
              MediaQuery.sizeOf(context).height -
              MediaQuery.viewInsetsOf(context).bottom -
              MediaQuery.paddingOf(context).vertical -
              48,
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Izinkan profil tampil?',
                style: lecturerText(22, 30, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Tinjau data yang akan dilihat dosen sebelum mengaktifkan kesiapanmu.',
                style: lecturerText(12, 20, color: homeMuted),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: homeSurface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                initials,
                                style: lecturerText(
                                  16,
                                  24,
                                  color: homeRed,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.fullName,
                                    style: lecturerText(
                                      16,
                                      24,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    programStudies[entry.programStudyId] ??
                                        entry.programStudyId,
                                    style: lecturerText(
                                      12,
                                      18,
                                      color: homeMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Skill yang dibagikan',
                        style: lecturerText(14, 22, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: entry.skillIds
                            .map(
                              (id) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: homePink,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  lecturerSkills[id] ?? id,
                                  style: lecturerText(12, 18, color: homeRed),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                      _fact(
                        'lecturer-bookopen',
                        'Jenis kegiatan',
                        entry.activityTypes
                            .map(
                              (type) => type == 'scientific'
                                  ? 'Karya ilmiah'
                                  : 'Pengabdian',
                            )
                            .join(' · '),
                      ),
                      _fact(
                        'needs-calendardays',
                        'Periode tersedia',
                        '${activityDate(entry.startDate)} – ${activityDate(entry.endDate)}',
                      ),
                      _fact(
                        'lecturer-clock',
                        'Waktu luang',
                        '${entry.hoursPerWeek} jam/minggu',
                      ),
                      _fact(
                        'lecturer-users',
                        'Metode yang bersedia diikuti',
                        entry.workModes.join(' · '),
                      ),
                      if (entry.experience.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Pengalaman yang dibagikan',
                          style: lecturerText(14, 22, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          entry.experience,
                          style: lecturerText(12, 20, color: homeMuted),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: homePink,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _icon('settings-keyround'),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Privasi tetap terjaga',
                                    style: lecturerText(
                                      12,
                                      20,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'NIM, email, dan file portofolio tidak dibagikan.',
                                    style: lecturerText(
                                      12,
                                      20,
                                      color: homeMuted,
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
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: onCancel,
                      style: FilledButton.styleFrom(
                        backgroundColor: homeSurface,
                        foregroundColor: homeInk,
                        minimumSize: const Size(0, 48),
                        elevation: 0,
                        shape: const StadiumBorder(),
                        textStyle: lecturerText(
                          14,
                          22,
                          weight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: lecturerButton('Izinkan', onAllow, 1)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

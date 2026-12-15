import 'package:flutter/material.dart';

import '../widgets/student_navigation.dart';
import '../models/faculty_invitation.dart';

class StudentActivityPage extends StatefulWidget {
  const StudentActivityPage({super.key, this.invitation});
  final FacultyInvitation? invitation;
  @override
  State<StudentActivityPage> createState() => _StudentActivityPageState();
}

class _StudentActivityPageState extends State<StudentActivityPage> {
  String _tab = 'Ringkasan';
  TextStyle _text(
    double size, {
    Color color = homeInk,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size,
    height: 1.45,
    color: color,
    fontWeight: weight,
  );
  Widget _card(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: homeSurface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: child,
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [homeRed, Color(0xFFE45A72)]),
            ),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('student-activity-back'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kegiatan saya',
                        style: _text(
                          22,
                          color: Colors.white,
                          weight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Kolaborasi yang sedang kamu ikuti',
                        style: _text(12, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.groups, color: Colors.white, size: 34),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (final tab in ['Ringkasan', 'Jadwal'])
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: tab == 'Ringkasan' ? 8 : 0,
                            ),
                            child: FilledButton(
                              key: ValueKey('student-activity-tab-$tab'),
                              onPressed: () => setState(() => _tab = tab),
                              style: FilledButton.styleFrom(
                                backgroundColor: _tab == tab
                                    ? homeRed
                                    : homeSurface,
                                foregroundColor: _tab == tab
                                    ? Colors.white
                                    : homeMuted,
                                elevation: 0,
                                minimumSize: const Size(0, 44),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(tab),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.invitation?.activity.kind.label ?? 'Karya ilmiah',
                    style: _text(12, color: homeRed),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.invitation?.activity.title ??
                        'Kajian literatur\npembelajaran digital',
                    style: _text(20, weight: FontWeight.w700).copyWith(
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_tab == 'Ringkasan') ...[
                    _card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Keanggotaan dikonfirmasi',
                            style: _text(
                              13,
                              color: const Color(0xFF16865A),
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kontribusimu',
                            style: _text(14, weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.invitation?.studentName ?? 'Nadia Putri',
                            style: _text(14),
                          ),
                          Text(
                            widget.invitation?.role.title ?? 'Riset literatur',
                            style: _text(14, color: homeRed),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Dosen pengundang',
                            style: _text(12, color: homeMuted),
                          ),
                          Text(
                            widget.invitation?.lecturerName ??
                                'Dr. Raka Pratama',
                            style: _text(14),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    _card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Peranmu', style: _text(12, color: homeMuted)),
                          const SizedBox(height: 6),
                          Text(
                            widget.invitation?.role.title ?? 'Riset literatur',
                            style: _text(
                              15,
                              color: homeRed,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Periode kegiatan',
                            style: _text(12, color: homeMuted),
                          ),
                          Text(
                            widget.invitation?.activity.period ??
                                '2 Nov – 14 Des 2026',
                            style: _text(14, weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Komitmen waktu',
                            style: _text(12, color: homeMuted),
                          ),
                          Text(
                            widget.invitation == null
                                ? '4 jam / minggu'
                                : '${widget.invitation!.activity.hoursPerWeek} jam / minggu',
                            style: _text(14, weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Pelaksanaan',
                            style: _text(12, color: homeMuted),
                          ),
                          Text(
                            widget.invitation?.activity.workMode ?? 'Daring',
                            style: _text(14, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
            child: FilledButton(
              key: const ValueKey('student-activity-invitation'),
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                backgroundColor: homeRed,
                minimumSize: const Size(double.infinity, 48),
                shape: const StadiumBorder(),
              ),
              child: const Text('Lihat undangan'),
            ),
          ),
          StudentNavigation(
            selected: 'Tim',
            onSelected: (tab) {
              if (tab != 'Tim') Navigator.pop(context, tab);
            },
            scale: 1,
          ),
        ],
      ),
    ),
  );
}

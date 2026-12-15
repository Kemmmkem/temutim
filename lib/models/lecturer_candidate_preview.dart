import 'lecturer_activity.dart';

import 'package:flutter/widgets.dart' show StringCharacters;

import 'student_directory.dart';
import 'student_profile.dart' show programStudies;
import 'lecturer_role_catalog.dart';

// Figma page22 fictional fixtures. Never loaded from private account profiles.
class LecturerCandidatePreview {
  factory LecturerCandidatePreview.fromDirectory(StudentDirectoryEntry entry) =>
      LecturerCandidatePreview(
        id: entry.uid,
        userId: entry.uid,
        name: entry.fullName,
        initials: entry.fullName
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((s) => s.characters.first)
            .join(),
        program: programStudies[entry.programStudyId] ?? entry.programStudyId,
        skillLabels: entry.skillIds.map((id) => lecturerSkills[id]!).toList(),
        skillIds: entry.skillIds,
        scientific: entry.activityTypes.contains('scientific'),
        community: entry.activityTypes.contains('community'),
        scientificHours: entry.hoursPerWeek,
        communityHours: entry.hoursPerWeek,
        modes: entry.workModes,
        start: entry.startDate.toIso8601String().split('T').first,
        end: entry.endDate.toIso8601String().split('T').first,
        experience: entry.experience,
        active: entry.active,
      );
  const LecturerCandidatePreview({
    required this.id,
    required this.name,
    required this.initials,
    required this.program,
    required this.skillLabels,
    required this.skillIds,
    required this.scientific,
    required this.community,
    required this.scientificHours,
    required this.communityHours,
    required this.modes,
    required this.start,
    required this.end,
    required this.experience,
    this.university = 'UPI',
    this.active = true,
    this.userId,
  });
  final String id, name, initials, program, start, end, experience, university;

  /// Set only when this candidate came from the authenticated student directory.
  /// Fictional Figma fixtures intentionally leave it null.
  final String? userId;
  final List<String> skillLabels, skillIds, modes;
  final bool scientific, community, active;
  final int scientificHours, communityHours;
  int hoursFor(ActivityKind kind) =>
      kind == ActivityKind.scientific ? scientificHours : communityHours;
  bool willingFor(ActivityKind kind) =>
      kind == ActivityKind.scientific ? scientific : community;
  List<ActivityRole> matchingRoles(LecturerActivity a) =>
      a.roles.where((r) => roleSkills(r).any(skillIds.contains)).toList();
  bool eligibleFor(LecturerActivity a) =>
      active &&
      university == 'UPI' &&
      willingFor(a.kind) &&
      hoursFor(a.kind) >= a.hoursPerWeek &&
      modes.contains(a.workMode) &&
      !DateTime.parse('${start}T00:00:00Z').isAfter(activityDay(a.startDate)) &&
      !DateTime.parse('${end}T00:00:00Z').isBefore(a.endDate) &&
      matchingRoles(a).isNotEmpty;
}

List<String> roleSkills(ActivityRole r) => r.skillIds.isNotEmpty
    ? r.skillIds
    : switch (r.id) {
        'literature' => ['kajian-literatur', 'sitasi'],
        'writing' => ['penulisan'],
        'data-analysis' => ['analisis-data', 'statistika'],
        'education-media' => ['desain-grafis', 'penyusunan-materi'],
        'documentation' => ['fotografi', 'editing-video'],
        'mentoring' => ['komunikasi', 'pendampingan'],
        _ => [],
      };
List<LecturerCandidatePreview> lecturerCandidatesFor(LecturerActivity a) {
  final found = lecturerCandidateExamples
      .where((p) => p.eligibleFor(a))
      .toList();
  found.sort((a1, b) {
    final rank = b
        .matchingRoles(a)
        .length
        .compareTo(a1.matchingRoles(a).length);
    return rank != 0
        ? rank
        : lecturerCandidateExamples
              .indexOf(a1)
              .compareTo(lecturerCandidateExamples.indexOf(b));
  });
  return found;
}

const lecturerCandidateExamples = <LecturerCandidatePreview>[
  LecturerCandidatePreview(
    id: "nadia",
    name: "Nadia Putri",
    initials: "NP",
    program: "Pendidikan Ilmu Komputer",
    skillLabels: ["Riset literatur", "Sitasi", "Penulisan akademik"],
    skillIds: ["kajian-literatur", "sitasi", "penulisan"],
    scientific: true,
    community: false,
    scientificHours: 6,
    communityHours: 0,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Menyusun telaah pustaka dan merangkum sumber untuk proyek pembelajaran digital.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "lina",
    name: "Lina Ramadhani",
    initials: "LR",
    program: "Pendidikan Bahasa Indonesia",
    skillLabels: ["Penulisan akademik", "Sitasi", "Penyuntingan"],
    skillIds: ["penulisan", "sitasi", "editing"],
    scientific: true,
    community: false,
    scientificHours: 6,
    communityHours: 0,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience:
        "Menyunting naskah dan menyiapkan daftar referensi untuk karya ilmiah.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "maya",
    name: "Maya Lestari",
    initials: "ML",
    program: "Pendidikan Bahasa Indonesia",
    skillLabels: ["Penulisan akademik", "Komunikasi", "Fasilitasi"],
    skillIds: ["penulisan", "komunikasi", "fasilitasi"],
    scientific: true,
    community: true,
    scientificHours: 6,
    communityHours: 4,
    modes: ["Daring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Menulis laporan kegiatan dan membantu fasilitasi diskusi serta materi edukasi.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "dimas",
    name: "Dimas Ramadhan",
    initials: "DR",
    program: "Ilmu Komputer",
    skillLabels: ["Riset literatur", "Telaah pustaka"],
    skillIds: ["kajian-literatur"],
    scientific: true,
    community: false,
    scientificHours: 4,
    communityHours: 0,
    modes: ["Daring", "Hybrid"],
    start: "2026-11-09",
    end: "2026-12-31",
    experience: "Mencari sumber dan menyusun ringkasan penelitian tentang teknologi pembelajaran.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "bima",
    name: "Bima Pratama",
    initials: "BP",
    program: "Matematika",
    skillLabels: ["Statistika", "Python", "Analisis data"],
    skillIds: ["statistika", "pemrograman", "analisis-data"],
    scientific: true,
    community: false,
    scientificHours: 6,
    communityHours: 0,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Mengolah data survei dan menyusun visualisasi serta interpretasi hasil.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "salsa",
    name: "Salsabila Rahma",
    initials: "SR",
    program: "Teknologi Pendidikan",
    skillLabels: ["Desain konten", "Materi edukasi"],
    skillIds: ["desain-grafis", "penyusunan-materi"],
    scientific: false,
    community: true,
    scientificHours: 0,
    communityHours: 5,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Membuat materi belajar dan media edukasi untuk kegiatan literasi digital.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "rizky",
    name: "Rizky Pradana",
    initials: "RP",
    program: "Pendidikan Multimedia",
    skillLabels: ["Fotografi", "Video", "Pelaporan"],
    skillIds: ["fotografi", "editing-video", "penulisan-laporan"],
    scientific: false,
    community: true,
    scientificHours: 0,
    communityHours: 5,
    modes: ["Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Mendokumentasikan kegiatan lapangan dan menyusun laporan visual kegiatan.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "tara",
    name: "Tara Aulia",
    initials: "TA",
    program: "Pendidikan Multimedia",
    skillLabels: ["Video", "Penyuntingan", "Pelaporan"],
    skillIds: ["editing-video", "editing", "penulisan-laporan"],
    scientific: false,
    community: true,
    scientificHours: 0,
    communityHours: 5,
    modes: ["Daring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Menyunting video edukasi dan mengelola dokumentasi kegiatan secara daring.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "gita",
    name: "Gita Sari",
    initials: "GS",
    program: "Pendidikan Masyarakat",
    skillLabels: ["Komunikasi", "Fasilitasi", "Pendampingan"],
    skillIds: ["komunikasi", "fasilitasi", "pendampingan"],
    scientific: false,
    community: true,
    scientificHours: 0,
    communityHours: 5,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Mendampingi peserta dan memfasilitasi kegiatan edukasi bersama masyarakat.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "wulan",
    name: "Wulan Pertiwi",
    initials: "WP",
    program: "Teknologi Pendidikan",
    skillLabels: ["Desain konten", "Materi edukasi"],
    skillIds: ["desain-grafis", "penyusunan-materi"],
    scientific: false,
    community: true,
    scientificHours: 0,
    communityHours: 3,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-09",
    end: "2026-12-31",
    experience: "Menyiapkan poster dan bahan ajar untuk kegiatan pengabdian masyarakat.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "rafi",
    name: "Rafi Ananda",
    initials: "RA",
    program: "Ilmu Komputer",
    skillLabels: ["Riset literatur", "Desain konten"],
    skillIds: ["kajian-literatur", "desain-grafis"],
    scientific: false,
    community: false,
    scientificHours: 8,
    communityHours: 8,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Profil tidak bersedia menerima kegiatan.",
    university: "UPI",
    active: true,
  ),
  LecturerCandidatePreview(
    id: "outsider",
    name: "Aldi Permana",
    initials: "AP",
    program: "Ilmu Komputer",
    skillLabels: ["Riset literatur", "Desain konten"],
    skillIds: ["kajian-literatur", "desain-grafis"],
    scientific: true,
    community: true,
    scientificHours: 8,
    communityHours: 8,
    modes: ["Daring", "Luring", "Hybrid"],
    start: "2026-11-02",
    end: "2026-12-31",
    experience: "Profil di luar lingkup universitas.",
    university: "Other",
    active: true,
  ),
];

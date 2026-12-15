import 'package:flutter/material.dart';

import '../models/admin_dashboard_metrics.dart';
import '../models/admin_report.dart';
import '../models/competition.dart';
import '../models/student_profile.dart';
import '../models/lecturer_role_catalog.dart' show lecturerSkills;
import '../services/account_service.dart';
import '../services/competition_repository.dart';
import '../widgets/temutim_design_system.dart';
import 'admin_ui.dart';
import 'admin_charts.dart';

enum _AdminReportSection { mahasiswa, dosen, kolaborasi, lomba }

class AdminReportPage extends StatefulWidget {
  const AdminReportPage({
    super.key,
    required this.repository,
    required this.user,
    required this.metricsSnapshot,
    required this.metricsLoading,
    required this.metricsError,
  });

  final CompetitionRepository repository;
  final AccountUser user;
  final AdminMetricsSnapshot? metricsSnapshot;
  final bool metricsLoading;
  final String? metricsError;

  @override
  State<AdminReportPage> createState() => _AdminReportPageState();
}

class _AdminReportPageState extends State<AdminReportPage> {
  int _days = 90;
  bool _showAllSkills = false;
  bool _showAllInterests = false;
  _AdminReportSection _selectedSection = _AdminReportSection.mahasiswa;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AdminPageHeader(title: 'Laporan kampus', trailing: _sectionPicker()),
      if (_selectedSection == _AdminReportSection.lomba)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _days,
                decoration: const InputDecoration(
                  labelText: 'Periode laporan lomba',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(15)),
                    borderSide: BorderSide(color: adminBorder),
                  ),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: 30, child: Text('30 hari terakhir')),
                  DropdownMenuItem(value: 90, child: Text('90 hari terakhir')),
                  DropdownMenuItem(
                    value: 365,
                    child: Text('12 bulan terakhir'),
                  ),
                  DropdownMenuItem(value: 0, child: Text('Semua waktu')),
                ],
                onChanged: (value) => setState(() => _days = value ?? 90),
              ),
              const SizedBox(height: 6),
              Text(
                'Periode ini memfilter lomba yang dicatat; ringkasan mahasiswa dan dosen adalah snapshot terkini.',
                style: adminText(10, 15, color: adminMuted),
              ),
            ],
          ),
        ),
      Expanded(
        child: StreamBuilder<List<Competition>>(
          stream: widget.repository.watchForAdmin(),
          builder: (context, snapshot) {
            final now = DateTime.now();
            final allCompetitions = snapshot.data ?? const <Competition>[];
            final report = AdminReport.fromCompetitions(
              allCompetitions,
              now: now,
              start: _days == 0 ? null : now.subtract(Duration(days: _days)),
            );
            final loading =
                snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 5, 20, 26),
              children: [
                ...switch (_selectedSection) {
                  _AdminReportSection.mahasiswa => [_competencySection()],
                  _AdminReportSection.dosen => [_lecturerSection()],
                  _AdminReportSection.kolaborasi => [_collaborationSection()],
                  _AdminReportSection.lomba => [
                    _competitionSection(
                      report,
                      competitions: allCompetitions,
                      hasAnyCompetitions: allCompetitions.isNotEmpty,
                      loading: loading,
                      error: snapshot.hasError,
                    ),
                  ],
                },
              ],
            );
          },
        ),
      ),
    ],
  );

  Widget _sectionPicker() => PopupMenuButton<_AdminReportSection>(
    key: const ValueKey('admin-report-section-picker'),
    initialValue: _selectedSection,
    tooltip: 'Pilih laporan',
    offset: const Offset(0, 8),
    constraints: const BoxConstraints.tightFor(width: 142),
    color: Colors.white,
    surfaceTintColor: Colors.transparent,
    shadowColor: temutimCardShadowColor,
    elevation: 8,
    shape: temutimCardShape(compact: true),
    onSelected: (value) => setState(() => _selectedSection = value),
    itemBuilder: (context) => [
      _sectionMenuItem(
        value: _AdminReportSection.mahasiswa,
        label: 'Mahasiswa',
      ),
      _sectionMenuItem(value: _AdminReportSection.dosen, label: 'Dosen'),
      _sectionMenuItem(
        value: _AdminReportSection.kolaborasi,
        label: 'Kolaborasi',
      ),
      _sectionMenuItem(value: _AdminReportSection.lomba, label: 'Lomba'),
    ],
    child: Container(
      width: 142,
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: temutimCardDecoration(compact: true),
      child: Row(
        children: [
          Expanded(
            child: Text(
              switch (_selectedSection) {
                _AdminReportSection.mahasiswa => 'Mahasiswa',
                _AdminReportSection.dosen => 'Dosen',
                _AdminReportSection.kolaborasi => 'Kolaborasi',
                _AdminReportSection.lomba => 'Lomba',
              },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: adminText(13, 18, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 19,
            color: adminInk,
          ),
        ],
      ),
    ),
  );

  PopupMenuItem<_AdminReportSection> _sectionMenuItem({
    required _AdminReportSection value,
    required String label,
  }) {
    final selected = _selectedSection == value;
    return PopupMenuItem<_AdminReportSection>(
      key: ValueKey('admin-report-option-${value.name}'),
      value: value,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF1F4) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: adminText(
                  13,
                  18,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? adminRed : adminInk,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_rounded, size: 18, color: adminRed),
          ],
        ),
      ),
    );
  }

  // Kept for the metrics implementation while the summary card is hidden.
  // ignore: unused_element
  Widget _campusSummary() {
    final snapshot = widget.metricsSnapshot;
    if (snapshot == null) {
      return _section(
        title: 'Jumlah mahasiswa',
        trailing: widget.metricsLoading ? 'Memuat' : 'Belum tersedia',
        child: _emptyCard(
          title: 'Data mahasiswa belum tersedia',
          message: widget.metricsError ?? 'Data profil dan kesiapan akan muncul setelah ringkasan kampus tersedia.',
          icon: widget.metricsLoading
              ? Icons.sync_rounded
              : Icons.info_outline_rounded,
        ),
      );
    }

    final metrics = snapshot.metrics;
    return _section(
      title: 'Ikhtisar mahasiswa',
      trailing: widget.metricsError != null
          ? 'Koneksi terputus'
          : snapshot.fromCache
          ? 'Tersimpan'
          : 'Realtime',
      caption:
          'Snapshot terkini · diperbarui ${_time(metrics.updatedAt)} · tidak dipengaruhi periode lomba',
      child: Column(
        children: [
          if (widget.metricsError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Menampilkan data terakhir yang tersimpan.',
                style: adminText(11, 16, color: adminMuted),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _metricCard(
                  value: '${metrics.profiles.total}',
                  label: 'Profil mahasiswa',
                  icon: Icons.groups_2_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metricCard(
                  value: '${metrics.completionPercent}%',
                  label:
                      'Profil lengkap · ${metrics.profiles.complete} dari ${metrics.profiles.total}',
                  icon: Icons.verified_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _metricCard(
                  value: '${metrics.readiness.active}',
                  label: 'Siap ikut kegiatan',
                  icon: Icons.rocket_launch_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metricCard(
                  value:
                      '${metrics.profiles.byInterest.values.fold<int>(0, (a, b) => a + b)}',
                  label: 'Pilihan minat, bisa lebih dari satu per orang',
                  icon: Icons.interests_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _collaborationSection() {
    final metrics = widget.metricsSnapshot?.metrics;
    if (metrics == null) return const SizedBox.shrink();
    final collaboration = metrics.collaboration;
    final invitationCount = metrics.invitations.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final demand = collaboration.teamSkillDemand;
    final ready = metrics.readiness.bySkill;
    final skillIds = {...demand.keys, ...ready.keys}.toList()..sort();
    final hasActivity =
        collaboration.lecturerActivities > 0 ||
        collaboration.teamNeeds > 0 ||
        collaboration.uniqueStudents > 0 ||
        invitationCount > 0 ||
        collaboration.lecturerRequestedPositions > 0;

    return _section(
      title: 'Aktivitas kolaborasi',
      trailing: 'Snapshot terkini',
      caption: 'Data kolaborasi belum mengikuti filter periode di atas.',
      child: !hasActivity
          ? _emptyCard(
              title: 'Belum ada aktivitas kolaborasi',
              message: 'Kebutuhan tim, kegiatan dosen, dan undangan akan diringkas di sini saat tersedia.',
              icon: Icons.groups_outlined,
            )
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _metricCard(
                        value: '${collaboration.lecturerActivities}',
                        label: 'Kegiatan dosen',
                        icon: Icons.school_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _metricCard(
                        value: '${collaboration.uniqueStudents}',
                        label: 'Mahasiswa terlibat',
                        icon: Icons.diversity_3_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _metricCard(
                  value: '$invitationCount',
                  label: 'Undangan kolaborasi',
                  icon: Icons.mail_outline_rounded,
                  horizontal: true,
                ),
                if (invitationCount > 0) ...[
                  const SizedBox(height: 10),
                  _distributionCard(
                    title: 'Status undangan',
                    values: metrics.invitations,
                    labels: {
                      'pending': 'Menunggu',
                      'sent': 'Terkirim',
                      'accepted': 'Diterima',
                      'rejected': 'Ditolak',
                    },
                    denominator: invitationCount,
                    denominatorLabel: 'dari seluruh undangan',
                  ),
                ],
                if (collaboration.breakdownAvailable &&
                    collaboration.lecturerRequestedPositions > 0) ...[
                  const SizedBox(height: 10),
                  _distributionCard(
                    title: 'Posisi kegiatan dosen',
                    values: {
                      'Terisi': collaboration.filledPositions,
                      'Belum terisi': collaboration.openLecturerPositions,
                    },
                    denominator: collaboration.lecturerRequestedPositions,
                    denominatorLabel: 'posisi yang dibuka dosen',
                  ),
                ],
                if (collaboration.teamNeeds > 0) ...[
                  const SizedBox(height: 10),
                  _metricCard(
                    value: '${collaboration.teamNeeds}',
                    label: 'Iklan kebutuhan tim mahasiswa',
                    icon: Icons.hub_outlined,
                    horizontal: true,
                  ),
                ],
                const SizedBox(height: 10),
                if (collaboration.breakdownAvailable)
                  AdminSkillDemandChart(
                    title: 'Kebutuhan skill dan kesiapan mahasiswa',
                    data: [
                      for (final id in skillIds)
                        AdminSkillGapDatum(
                          label: profileSkills[id] ?? lecturerSkills[id] ?? id,
                          demand: demand[id] ?? 0,
                          ready: ready[id] ?? 0,
                        ),
                    ],
                  )
                else
                  _emptyCard(
                    title: 'Perbandingan skill belum tersedia',
                    message: 'Terapkan migrasi laporan stakeholder di Supabase untuk membuka ringkasan kebutuhan skill dan kesiapan.',
                    icon: Icons.info_outline_rounded,
                  ),
              ],
            ),
    );
  }

  Widget _competencySection() {
    final metrics = widget.metricsSnapshot?.metrics;
    if (metrics == null) return const SizedBox.shrink();
    final profiles = metrics.profiles;
    return profiles.total == 0
        ? _emptyCard(
            title: 'Belum ada profil mahasiswa',
            message: 'Distribusi program studi, skill, dan minat akan muncul setelah mahasiswa melengkapi profil.',
            icon: Icons.school_outlined,
          )
        : Column(
            children: [
              AdminDonutChart(
                key: const ValueKey('admin-program-pie-chart'),
                title: 'Program studi',
                data: _rankedChartData(
                  profiles.byProgram,
                  labels: programStudies,
                ),
                pie: true,
              ),
              const SizedBox(height: 10),
              _skillDistributionCard(profiles),
              const SizedBox(height: 10),
              _interestDistributionCard(profiles),
            ],
          );
  }

  Widget _lecturerSection() {
    final metrics = widget.metricsSnapshot?.metrics;
    if (metrics == null || !metrics.lecturers.available) {
      return _section(
        title: 'Laporan dosen',
        trailing: widget.metricsLoading ? 'Memuat' : null,
        child: _emptyCard(
          title: 'Data dosen belum tersedia',
          message: widget.metricsError ?? 'Agregat dosen akan tersedia setelah migrasi laporan stakeholder diterapkan.',
          icon: Icons.school_outlined,
        ),
      );
    }

    final lecturer = metrics.lecturers;
    const activityLabels = {
      'scientific': 'Karya ilmiah',
      'community': 'Pengabdian',
    };
    final inactiveLecturers = (lecturer.total - lecturer.activeCount).clamp(
      0,
      lecturer.total,
    );
    final monthlyActivities = lecturer.activitiesByMonth.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Column(
      children: [
        KeyedSubtree(
          key: const ValueKey('admin-lecturer-participation'),
          child: AdminDonutChart(
            title: 'Partisipasi dosen',
            data: [
              AdminChartDatum(
                label: 'Aktif',
                value: lecturer.activeCount,
                color: adminRed,
              ),
              AdminChartDatum(
                label: 'Belum aktif',
                value: inactiveLecturers,
                color: const Color(0xFFF2B53D),
              ),
            ],
            centerValue: lecturer.total == 0
                ? '0%'
                : '${(lecturer.activeCount * 100 / lecturer.total).round()}%',
            centerLabel: 'aktif',
            caption:
                '${lecturer.activeCount} dari ${lecturer.total} dosen aktif',
          ),
        ),
        const SizedBox(height: 10),
        KeyedSubtree(
          key: const ValueKey('admin-lecturer-activity-trend'),
          child: AdminLineChart(
            title: 'Perkembangan kegiatan',
            data: [
              for (var index = 0; index < monthlyActivities.length; index++)
                AdminChartDatum(
                  label: _monthLabel(monthlyActivities[index].key),
                  value: monthlyActivities[index].value,
                  color: index == monthlyActivities.length - 1
                      ? adminRed
                      : const Color(0xFFF2B53D),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        KeyedSubtree(
          key: const ValueKey('admin-lecturer-activity-types'),
          child: AdminDonutChart(
            title: 'Jenis kegiatan',
            data: adminChartData({
              'scientific': lecturer.activitiesByType['scientific'] ?? 0,
              'community': lecturer.activitiesByType['community'] ?? 0,
            }, labels: activityLabels),
            pie: true,
            caption: '${lecturer.activityCount} kegiatan tercatat',
          ),
        ),
        const SizedBox(height: 10),
        _lecturerStudentInvolvement(lecturer),
      ],
    );
  }

  String _monthLabel(String key) {
    final parts = key.split('-');
    final month = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (month == null || month < 1 || month > 12) return key;
    return const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ][month - 1];
  }

  Widget _lecturerStudentInvolvement(AdminLecturerMetrics lecturer) {
    final requested = lecturer.requestedPositions;
    final filled = lecturer.filledPositions.clamp(0, requested);
    final open = (requested - filled).clamp(0, requested);
    return Container(
      key: const ValueKey('admin-lecturer-student-involvement'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: adminCardDecoration(large: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Keterlibatan mahasiswa',
            style: adminText(13, 19, weight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Text(
            '${lecturer.uniqueStudents} mahasiswa unik',
            style: adminText(18, 24, weight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            '$filled terisi · $requested posisi',
            style: adminText(11, 16, color: adminMuted),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: requested == 0
                  ? const ColoredBox(color: adminSurface)
                  : Row(
                      children: [
                        if (filled > 0)
                          Expanded(
                            flex: filled,
                            child: const ColoredBox(color: adminRed),
                          ),
                        if (open > 0)
                          Expanded(
                            flex: open,
                            child: const ColoredBox(color: Color(0xFFF2B53D)),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _legendLabel('Terisi', adminRed),
              const SizedBox(width: 16),
              _legendLabel('Masih kosong', const Color(0xFFF2B53D)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendLabel(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: adminText(9, 13, color: adminMuted)),
    ],
  );

  Widget _competitionSection(
    AdminReport report, {
    required List<Competition> competitions,
    required bool hasAnyCompetitions,
    required bool loading,
    required bool error,
  }) => _section(
    title: 'Laporan lomba',
    trailing: _periodLabel(),
    child: Column(
      children: [
        if (error)
          _emptyCard(
            title: 'Laporan lomba belum dapat dimuat',
            message: 'Ringkasan kampus tetap tersedia. Periksa koneksi lalu coba lagi.',
            icon: Icons.cloud_off_outlined,
          )
        else if (loading)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (!error)
          _deadlineCard(
            report,
            hasAnyCompetitions: hasAnyCompetitions,
            loading: loading,
          ),
        if (!error && !loading && report.total > 0) ...[
          const SizedBox(height: 10),
          _distributionCard(
            title: 'Status lomba',
            values: {
              for (final status in CompetitionStatus.values)
                status.name: report.byStatus[status] ?? 0,
            },
            labels: {
              for (final status in CompetitionStatus.values)
                status.name: status.label,
            },
            denominator: report.total,
            denominatorLabel: 'lomba pada periode ini',
          ),
          const SizedBox(height: 10),
          _distributionCard(
            title: 'Kategori lomba',
            values: report.byCategory,
            denominator: report.total,
            denominatorLabel: 'lomba pada periode ini',
          ),
          const SizedBox(height: 10),
          AdminMonthlyBarChart(
            title: 'Jadwal mulai lomba · 12 bulan terakhir',
            data: [
              for (final entry in AdminReport.eventStartsByMonth(
                competitions,
                now: DateTime.now(),
              ).entries)
                AdminChartDatum(
                  label: const [
                    'Jan',
                    'Feb',
                    'Mar',
                    'Apr',
                    'Mei',
                    'Jun',
                    'Jul',
                    'Agu',
                    'Sep',
                    'Okt',
                    'Nov',
                    'Des',
                  ][int.parse(entry.key.substring(5)) - 1],
                  value: entry.value,
                  color: adminRed,
                ),
            ],
          ),
        ] else if (!error && !loading && hasAnyCompetitions) ...[
          const SizedBox(height: 10),
          _emptyCard(
            title: 'Belum ada lomba pada periode ini',
            message: 'Coba pilih rentang waktu yang lebih panjang untuk melihat data lomba.',
            icon: Icons.calendar_month_outlined,
          ),
        ],
      ],
    ),
  );

  Widget _deadlineCard(
    AdminReport report, {
    required bool hasAnyCompetitions,
    required bool loading,
  }) {
    final Color background;
    final Color accent;
    final IconData icon;
    final String title;
    final String description;

    if (loading) {
      background = Colors.white;
      accent = adminMuted;
      icon = Icons.sync_rounded;
      title = 'Memuat laporan lomba';
      description = 'Mengambil informasi sesuai periode terpilih.';
    } else if (!hasAnyCompetitions) {
      background = adminSurface;
      accent = adminMuted;
      icon = Icons.event_note_outlined;
      title = 'Belum ada lomba';
      description =
          'Tambahkan lomba melalui menu Informasi lomba di halaman Laporan.';
    } else if (report.total == 0) {
      background = adminSurface;
      accent = adminMuted;
      icon = Icons.calendar_month_outlined;
      title = 'Belum ada lomba pada periode ini';
      description = 'Ubah periode untuk melihat data dari rentang waktu lain.';
    } else if (report.nearDeadline > 0) {
      background = const Color(0xFFFFF3E2);
      accent = const Color(0xFFAD6813);
      icon = Icons.event_busy_outlined;
      title = '${report.nearDeadline} tenggat lomba dekat';
      description = 'Ada lomba yang tenggat pendaftarannya dalam tujuh hari.';
    } else {
      background = const Color(0xFFEAF5EE);
      accent = const Color(0xFF278259);
      icon = Icons.event_available_outlined;
      title = 'Tidak ada tenggat dekat';
      description = 'Belum ada lomba dengan tenggat dalam tujuh hari ke depan.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: accent.withValues(alpha: .16)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .78),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: adminText(
                    14,
                    20,
                    color: adminInk,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(description, style: adminText(11, 16, color: adminMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required String? trailing,
    String? caption,
    required Widget child,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: adminText(17, 24, weight: FontWeight.w600),
            ),
          ),
          if (trailing != null)
            Text(trailing, style: adminText(10, 15, color: adminMuted)),
        ],
      ),
      if (caption != null) ...[
        const SizedBox(height: 3),
        Text(caption, style: adminText(10, 15, color: adminMuted)),
      ],
      const SizedBox(height: 10),
      child,
    ],
  );

  Widget _metricCard({
    required String value,
    required String label,
    required IconData icon,
    bool horizontal = false,
  }) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: adminPink,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: adminRed, size: 16),
        ),
        const SizedBox(height: 9),
        Text(value, style: adminText(22, 28, weight: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(label, style: adminText(10, 15, color: adminMuted)),
      ],
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: adminCardDecoration(),
      child: horizontal
          ? Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: adminPink,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: adminRed, size: 18),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: adminText(19, 24, weight: FontWeight.w600),
                      ),
                      Text(label, style: adminText(10, 15, color: adminMuted)),
                    ],
                  ),
                ),
              ],
            )
          : content,
    );
  }

  List<AdminChartDatum> _rankedChartData(
    Map<String, int> values, {
    Map<String, String> labels = const {},
  }) {
    const supportingColors = <Color>[
      Color(0xFFE16F3D),
      Color(0xFFE2A52F),
      Color(0xFFB96536),
      Color(0xFFF0BE4B),
    ];
    final data = adminChartData(
      values,
      labels: labels,
    ).where((item) => item.value > 0).toList();
    return [
      for (var index = 0; index < data.length; index++)
        AdminChartDatum(
          label: data[index].label,
          value: data[index].value,
          color: index == 0
              ? adminRed
              : supportingColors[(index - 1) % supportingColors.length],
        ),
    ];
  }

  Widget _skillDistributionCard(AdminProfileMetrics profiles) =>
      _profileDistributionCard(
        title: 'Skill mahasiswa',
        section: 'Skill',
        id: 'skill',
        itemLabel: 'skill',
        values: profiles.bySkill,
        labels: profileSkills,
        total: profiles.total,
        expanded: _showAllSkills,
        onToggle: () => setState(() => _showAllSkills = !_showAllSkills),
      );

  Widget _interestDistributionCard(AdminProfileMetrics profiles) =>
      _profileDistributionCard(
        title: 'Minat lomba mahasiswa',
        section: 'Minat lomba',
        id: 'interest',
        itemLabel: 'minat lomba',
        values: profiles.byInterest,
        labels: competitionInterests,
        total: profiles.total,
        expanded: _showAllInterests,
        onToggle: () => setState(() => _showAllInterests = !_showAllInterests),
      );

  Widget _profileDistributionCard({
    required String title,
    required String section,
    required String id,
    required String itemLabel,
    required Map<String, int> values,
    required Map<String, String> labels,
    required int total,
    required bool expanded,
    required VoidCallback onToggle,
  }) {
    final entries =
        <MapEntry<String, int>>[
          for (final itemId in labels.keys)
            MapEntry(itemId, values[itemId] ?? 0),
          for (final entry in values.entries)
            if (!labels.containsKey(entry.key)) entry,
        ]..sort((a, b) {
          final byValue = b.value.compareTo(a.value);
          if (byValue != 0) return byValue;
          return (labels[a.key] ?? a.key).compareTo(labels[b.key] ?? b.key);
        });

    final activeEntries = entries.where((entry) => entry.value > 0).toList();
    if (activeEntries.isEmpty) {
      return _emptyCard(
        title: 'Belum ada data $itemLabel',
        message: '$title akan muncul setelah mahasiswa melengkapi profil.',
        icon: Icons.auto_graph_rounded,
      );
    }

    final highestValue = activeEntries.first.value;
    final leaders = activeEntries
        .where((entry) => entry.value == highestValue)
        .toList();
    final leaderNames = leaders
        .map((entry) => labels[entry.key] ?? entry.key)
        .join(' & ');
    final highestPercent = total <= 0
        ? 0
        : (highestValue * 100 / total).round();
    final visibleEntries = expanded ? entries : activeEntries.take(6).toList();
    final ranks = <int>[];
    var currentRank = 0;
    var previousValue = -1;
    for (var index = 0; index < visibleEntries.length; index++) {
      final value = visibleEntries[index].value;
      if (value != previousValue) currentRank = index + 1;
      ranks.add(currentRank);
      previousValue = value;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: adminCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: adminText(13, 19, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Dari $total mahasiswa',
                      style: adminText(10, 15, color: adminMuted),
                    ),
                  ],
                ),
              ),
              if (entries.length > 6)
                TextButton(
                  key: ValueKey('admin-$id-expand-button'),
                  onPressed: onToggle,
                  style: TextButton.styleFrom(
                    foregroundColor: adminRed,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    minimumSize: const Size(44, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    expanded ? 'Tampilkan ringkas' : 'Lihat selengkapnya',
                    style: adminText(10, 15, color: adminRed),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            key: ValueKey('admin-$id-highlight'),
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: adminRedGradient,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: TemuTimWarmGradientArtwork()),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Paling diminati',
                            style: adminText(
                              9,
                              13,
                              color: const Color(0xD9FFFFFF),
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            leaderNames,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: adminText(
                              13,
                              18,
                              color: Colors.white,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            leaders.length > 1
                                ? 'Dipilih masing-masing $highestValue mahasiswa'
                                : 'Dipilih $highestValue mahasiswa',
                            style: adminText(
                              9,
                              13,
                              color: const Color(0xD9FFFFFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 62,
                      height: 62,
                      decoration: const BoxDecoration(
                        color: adminPink,
                        shape: BoxShape.circle,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$highestPercent%',
                            style: adminText(
                              16,
                              20,
                              color: adminRed,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'tertinggi',
                            style: adminText(8, 11, color: adminMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          for (var index = 0; index < visibleEntries.length; index++)
            _profileDistributionRow(
              entry: visibleEntries[index],
              rank: ranks[index],
              denominator: total,
              highlighted: visibleEntries[index].value == highestValue,
              section: section,
              labels: labels,
            ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              expanded
                  ? 'Semua ${entries.length} $itemLabel ditampilkan'
                  : '${entries.length - visibleEntries.length} $itemLabel lainnya tersedia',
              style: adminText(9, 13, color: adminMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileDistributionRow({
    required MapEntry<String, int> entry,
    required int rank,
    required int denominator,
    required bool highlighted,
    required String section,
    required Map<String, String> labels,
  }) {
    final percent = denominator <= 0
        ? 0
        : (entry.value * 100 / denominator).round();
    final fraction = denominator <= 0
        ? 0.0
        : (entry.value / denominator).clamp(0.0, 1.0).toDouble();
    final color = highlighted ? adminRed : const Color(0xFFD49A35);
    final badgeColor = highlighted
        ? const Color(0xFFFFEDF1)
        : const Color(0xFFFFF5E4);

    return Padding(
      key: ValueKey('admin-distribution-$section-${entry.key}'),
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 25,
            height: 25,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$rank',
              style: adminText(9, 13, color: color, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        labels[entry.key] ?? entry.key,
                        style: adminText(10, 15),
                      ),
                    ),
                    Text(
                      '${entry.value} · $percent%',
                      style: adminText(10, 15, weight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 6,
                    backgroundColor: adminSurface,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _distributionCard({
    required String title,
    required Map<String, int> values,
    required int denominator,
    required String denominatorLabel,
    Map<String, String> labels = const {},
    bool includeAllLabels = false,
    bool showAll = false,
    bool rankedColors = false,
  }) {
    final entries = includeAllLabels
        ? <MapEntry<String, int>>[
            for (final key in labels.keys) MapEntry(key, values[key] ?? 0),
            for (final entry in values.entries)
              if (!labels.containsKey(entry.key)) entry,
          ]
        : values.entries.where((entry) => entry.value > 0).toList();
    entries.sort((a, b) {
      final byValue = b.value.compareTo(a.value);
      if (byValue != 0) return byValue;
      final leftLabel = labels[a.key] ?? a.key;
      final rightLabel = labels[b.key] ?? b.key;
      return leftLabel.compareTo(rightLabel);
    });
    final visibleEntries = entries.take(showAll ? entries.length : 5).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: adminCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: adminText(12, 18, weight: FontWeight.w600)),
          const SizedBox(height: 3),
          if (entries.isNotEmpty)
            Text(
              'Dari $denominator $denominatorLabel',
              style: adminText(10, 15, color: adminMuted),
            ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                'Belum ada data $title yang tercatat.',
                style: adminText(11, 16, color: adminMuted),
              ),
            )
          else
            for (var index = 0; index < visibleEntries.length; index++)
              _distributionRow(
                title,
                visibleEntries[index].key,
                labels[visibleEntries[index].key] ?? visibleEntries[index].key,
                visibleEntries[index].value,
                denominator,
                barColor: rankedColors && index > 0
                    ? const Color(0xFFD49A35)
                    : adminRed,
              ),
        ],
      ),
    );
  }

  Widget _distributionRow(
    String section,
    String id,
    String label,
    int value,
    int denominator, {
    required Color barColor,
  }) {
    final percent = denominator <= 0 ? 0 : (value * 100 / denominator).round();
    final fraction = denominator <= 0
        ? 0.0
        : (value / denominator).clamp(0.0, 1.0).toDouble();
    return Padding(
      key: ValueKey('admin-distribution-$section-$id'),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: adminText(10, 15, color: adminMuted)),
              ),
              Text(
                '$value · $percent%',
                style: adminText(10, 15, weight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: adminSurface,
              color: barColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard({
    required String title,
    required String message,
    required IconData icon,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: adminCardDecoration(),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: adminMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: adminText(12, 18, weight: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(message, style: adminText(10, 15, color: adminMuted)),
            ],
          ),
        ),
      ],
    ),
  );

  String _periodLabel() => switch (_days) {
    30 => '30 hari',
    90 => '90 hari',
    365 => '12 bulan',
    _ => 'Semua waktu',
  };

  String _time(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

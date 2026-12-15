import 'package:flutter/material.dart';

import '../models/admin_dashboard_metrics.dart';
import 'admin_ui.dart';

class AdminCollaborationPage extends StatelessWidget {
  const AdminCollaborationPage({
    super.key,
    required this.metricsSnapshot,
    required this.metricsError,
  });

  final AdminMetricsSnapshot? metricsSnapshot;
  final String? metricsError;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      title: const Text('Kolaborasi kampus'),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
    ),
    body: SafeArea(
      child: metricsSnapshot == null
          ? AdminAsyncMessage(
              title: 'Ringkasan belum tersedia',
              description: metricsError ?? 'Periksa koneksi lalu coba lagi.',
              icon: Icons.cloud_off_outlined,
            )
          : _content(context, metricsSnapshot!),
    ),
  );

  Widget _content(BuildContext context, AdminMetricsSnapshot snapshot) {
    final metrics = snapshot.metrics;
    final collaboration = metrics.collaboration;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Ringkasan operasional',
          style: adminText(20, 28, weight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          'Data kebutuhan tim, kegiatan Dosen, posisi, anggota, dan undangan.',
          style: adminText(12, 18, color: adminMuted),
        ),
        const SizedBox(height: 6),
        Text(
          '${snapshot.fromCache ? 'Data tersimpan' : 'Realtime'} · diperbarui ${_time(metrics.updatedAt)}',
          style: adminText(10, 15, color: adminMuted),
        ),
        if (metricsError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Menampilkan data terakhir tersimpan.',
              style: adminText(11, 16, color: adminRed),
            ),
          ),
        const SizedBox(height: 16),
        _row('Kebutuhan tim mahasiswa', collaboration.teamNeeds),
        _row('Kegiatan Dosen', collaboration.lecturerActivities),
        _row('Total kolaborasi', collaboration.totalNeeds),
        if (collaboration.breakdownAvailable) ...[
          _row(
            'Posisi pada kegiatan dosen',
            collaboration.lecturerRequestedPositions,
          ),
          _row('Posisi terisi', collaboration.filledPositions),
          _row(
            'Posisi belum terisi pada kegiatan dosen',
            collaboration.openLecturerPositions,
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Rincian posisi belum tersedia. Terapkan migrasi laporan stakeholder di Supabase.',
              style: adminText(11, 16, color: adminMuted),
            ),
          ),
        _row('Mahasiswa unik terlibat', collaboration.uniqueStudents),
        for (final status in ['pending', 'accepted', 'rejected'])
          _row('Undangan ${_label(status)}', metrics.invitations[status] ?? 0),
      ],
    );
  }

  Widget _row(String label, int value) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: adminCardDecoration(compact: true),
    child: Row(
      children: [
        Expanded(child: Text(label, style: adminText(13, 20))),
        Text('$value', style: adminText(18, 24, weight: FontWeight.w600)),
      ],
    ),
  );

  String _label(String value) => switch (value) {
    'pending' => 'menunggu',
    'accepted' => 'diterima',
    'rejected' => 'ditolak',
    _ => value,
  };

  String _time(DateTime value) {
    final local = value.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

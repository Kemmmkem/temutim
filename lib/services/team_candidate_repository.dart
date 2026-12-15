import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/candidate_preview.dart';

class TeamCandidateProblem implements Exception {
  const TeamCandidateProblem(this.message);
  final String message;
}

class TeamCandidateRepository {
  // ignore: prefer_initializing_formals
  TeamCandidateRepository({required SupabaseClient client}) : _client = client;

  final SupabaseClient _client;

  Future<List<CandidatePreview>> load(String competitionId) async {
    final user = _client.auth.currentUser;
    if (user == null ||
        user.emailConfirmedAt == null ||
        !RegExp(r'^[^\s@]+@(student\.)?upi\.edu$').hasMatch(user.email ?? '')) {
      throw const TeamCandidateProblem(
        'Masuk dengan email kampus yang sudah terverifikasi untuk mencari anggota.',
      );
    }

    try {
      final rows = await _client
          .rpc(
            'find_team_candidates',
            params: {'p_competition_id': competitionId},
          )
          .timeout(const Duration(seconds: 12));
      return (rows as List)
          .map(
            (row) => CandidatePreview.fromStudentProfileRow(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .where((candidate) => candidate.id != user.id)
          .toList(growable: false);
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' || error.code == '42883') {
        throw const TeamCandidateProblem(
          'Pencarian profil belum aktif. Perbarui skema Supabase lalu coba lagi.',
        );
      }
      if (error.code == '42501') {
        throw const TeamCandidateProblem(
          'Simpan kebutuhan tim untuk lomba ini sebelum mencari anggota.',
        );
      }
      throw TeamCandidateProblem(
        'Profil mahasiswa belum dapat dimuat (${error.code ?? 'koneksi'}). Coba lagi.',
      );
    } on TimeoutException {
      throw const TeamCandidateProblem(
        'Pencarian terlalu lama. Periksa koneksi lalu coba lagi.',
      );
    } on TeamCandidateProblem {
      rethrow;
    } catch (_) {
      throw const TeamCandidateProblem(
        'Profil mahasiswa belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    }
  }
}

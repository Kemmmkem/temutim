// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_dashboard_metrics.dart';
import 'admin_dashboard_metrics_repository.dart';

/// Reads the admin-only aggregate and refreshes it when its safe change marker
/// is updated. Individual student records are never streamed to this client.
class SupabaseAdminDashboardMetricsRepository
    implements AdminDashboardMetricsRepository {
  SupabaseAdminDashboardMetricsRepository({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  Stream<AdminMetricsSnapshot> watch() {
    late final StreamController<AdminMetricsSnapshot> controller;
    StreamSubscription<List<Map<String, dynamic>>>? changes;
    Timer? debounce;
    var loading = false;
    var rerun = false;

    Future<void> refresh() async {
      if (loading) {
        rerun = true;
        return;
      }
      loading = true;
      try {
        do {
          rerun = false;
          final result = await _client.rpc('admin_dashboard_metrics');
          if (result is! Map) {
            throw const FormatException('Ringkasan admin tidak valid.');
          }
          final data = Map<String, dynamic>.from(result);
          try {
            final extra = await _client.rpc('admin_stakeholder_metrics');
            if (extra is Map && data['metrics'] is Map) {
              final metrics = Map<String, dynamic>.from(data['metrics'] as Map);
              final readiness = Map<String, dynamic>.from(
                metrics['readiness'] as Map,
              );
              final collaboration = Map<String, dynamic>.from(
                metrics['collaboration'] as Map,
              );
              final extended = Map<String, dynamic>.from(extra);
              final extraCollaboration = extended['collaboration'] is Map
                  ? Map<String, dynamic>.from(extended['collaboration'] as Map)
                  : const <String, dynamic>{};
              metrics['lecturers'] = extended['lecturers'];
              readiness['bySkill'] = extended['readinessBySkill'];
              collaboration['teamSkillDemand'] = extended['teamSkillDemand'];
              collaboration['lecturerRequestedPositions'] =
                  extraCollaboration['lecturerRequestedPositions'] ?? 0;
              collaboration['filledPositions'] =
                  extraCollaboration['filledPositions'] ??
                  collaboration['filledPositions'];
              collaboration['uniqueStudents'] =
                  extraCollaboration['uniqueStudents'] ??
                  collaboration['uniqueStudents'];
              collaboration['breakdownAvailable'] =
                  extraCollaboration.isNotEmpty;
              metrics['readiness'] = readiness;
              metrics['collaboration'] = collaboration;
              data['metrics'] = metrics;
            }
          } on PostgrestException catch (error) {
            if (!{'42883', 'PGRST202'}.contains(error.code)) rethrow;
          }
          try {
            final lecturerDecision = await _client.rpc(
              'admin_lecturer_decision_metrics',
            );
            if (lecturerDecision is Map && data['metrics'] is Map) {
              final metrics = Map<String, dynamic>.from(data['metrics'] as Map);
              final lecturers = metrics['lecturers'] is Map
                  ? Map<String, dynamic>.from(metrics['lecturers'] as Map)
                  : <String, dynamic>{};
              lecturers.addAll(Map<String, dynamic>.from(lecturerDecision));
              metrics['lecturers'] = lecturers;
              data['metrics'] = metrics;
            }
          } on PostgrestException catch (error) {
            if (!{'42883', 'PGRST202'}.contains(error.code)) rethrow;
          }
          if (!controller.isClosed) {
            controller.add(
              AdminMetricsSnapshot(
                metrics: AdminDashboardMetrics.fromDatabase(data),
                fromCache: false,
              ),
            );
          }
        } while (rerun && !controller.isClosed);
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      } finally {
        loading = false;
      }
    }

    void scheduleRefresh() {
      debounce?.cancel();
      debounce = Timer(const Duration(milliseconds: 120), refresh);
    }

    controller = StreamController<AdminMetricsSnapshot>(
      onListen: () {
        // The RPC enforces the admin role server-side. This table contains only
        // a timestamp marker and is safe to subscribe to under admin-only RLS.
        changes = _client
            .from('admin_metrics_events')
            .stream(primaryKey: ['id'])
            .listen((_) => scheduleRefresh(), onError: controller.addError);
        unawaited(refresh());
      },
      onCancel: () async {
        debounce?.cancel();
        await changes?.cancel();
      },
    );
    return controller.stream;
  }
}

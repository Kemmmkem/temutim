import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/account_service.dart';
import '../services/admin_collaboration_repository.dart';
import '../models/admin_dashboard_metrics.dart';
import '../services/admin_dashboard_metrics_repository.dart';
import '../services/supabase_admin_dashboard_metrics_repository.dart';
import '../services/competition_repository.dart';
import '../services/supabase_competition_repository.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_dashboard_page.dart';
import 'admin_navigation.dart';
import 'admin_profile_page.dart';
import 'admin_report_page.dart';
import 'admin_ui.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.user,
    required this.accounts,
    this.competitions,
    this.collaborations,
  });
  final AccountUser user;
  final AccountService accounts;
  final CompetitionRepository? competitions;
  final AdminCollaborationRepository? collaborations;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selected = 0;
  late final CompetitionRepository _competitions =
      widget.competitions ??
      SupabaseCompetitionRepository(client: Supabase.instance.client);
  late final AdminDashboardMetricsRepository _metricsRepository =
      SupabaseAdminDashboardMetricsRepository(client: Supabase.instance.client);
  late final Stream<AdminMetricsSnapshot> _metricsStream = _metricsRepository
      .watch();

  @override
  Widget build(BuildContext context) {
    if (!widget.user.isAdmin || !widget.user.emailVerified) {
      return const Scaffold(
        body: SafeArea(
          child: AdminAsyncMessage(
            title: 'Akses Admin tidak tersedia',
            description: 'Halaman ini hanya dapat dibuka oleh akun Admin yang terverifikasi.',
            icon: Icons.lock_outline_rounded,
          ),
        ),
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: adminSurface,
        body: SafeArea(
          bottom: false,
          child: StreamBuilder<AdminMetricsSnapshot>(
            stream: _metricsStream,
            builder: (context, snapshot) => IndexedStack(
              index: _selected,
              children: [
                AdminDashboardPage(
                  repository: _competitions,
                  user: widget.user,
                  metricsSnapshot: snapshot.data,
                  metricsLoading:
                      snapshot.connectionState == ConnectionState.waiting,
                  metricsError: snapshot.hasError
                      ? snapshot.error.toString()
                      : null,
                ),
                AdminReportPage(
                  repository: _competitions,
                  user: widget.user,
                  metricsSnapshot: snapshot.data,
                  metricsLoading:
                      snapshot.connectionState == ConnectionState.waiting,
                  metricsError: snapshot.hasError
                      ? snapshot.error.toString()
                      : null,
                ),
                AdminProfilePage(
                  user: widget.user,
                  accounts: widget.accounts,
                  metrics: snapshot.data?.metrics,
                  repository: _competitions,
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: AdminNavigation(
            selectedIndex: _selected,
            onSelected: (index) => setState(() => _selected = index),
          ),
        ),
      ),
    );
  }
}

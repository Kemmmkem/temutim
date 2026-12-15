import '../models/admin_dashboard_metrics.dart';

class AdminMetricsProblem implements Exception {
  const AdminMetricsProblem(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class AdminDashboardMetricsRepository {
  Stream<AdminMetricsSnapshot> watch();
}

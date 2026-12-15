import '../models/admin_collaboration_report.dart';

abstract interface class AdminCollaborationRepository {
  Future<AdminCollaborationReport> load();
}

import 'competition.dart';

class AdminReport {
  const AdminReport({
    required this.total,
    required this.byStatus,
    required this.byCategory,
    required this.nearDeadline,
  });

  final int total;
  final Map<CompetitionStatus, int> byStatus;
  final Map<String, int> byCategory;
  final int nearDeadline;

  factory AdminReport.fromCompetitions(
    Iterable<Competition> values, {
    required DateTime now,
    DateTime? start,
    DateTime? end,
  }) {
    final rows = values.where((item) {
      final date = item.createdAt ?? item.registrationDeadline;
      return (start == null || !date.isBefore(start)) &&
          (end == null || date.isBefore(end));
    }).toList();
    final statuses = {for (final value in CompetitionStatus.values) value: 0};
    final categories = <String, int>{};
    var near = 0;
    for (final item in rows) {
      statuses[item.status] = statuses[item.status]! + 1;
      categories.update(item.category, (value) => value + 1, ifAbsent: () => 1);
      final remaining = item.registrationDeadline.difference(now);
      if (item.status == CompetitionStatus.published &&
          !remaining.isNegative &&
          remaining <= const Duration(days: 7)) {
        near++;
      }
    }
    return AdminReport(
      total: rows.length,
      byStatus: statuses,
      byCategory: categories,
      nearDeadline: near,
    );
  }

  static Map<String, int> eventStartsByMonth(
    Iterable<Competition> values, {
    required DateTime now,
    int months = 12,
  }) {
    final count = months.clamp(1, 36);
    final first = DateTime(now.year, now.month - count + 1);
    final afterLast = DateTime(now.year, now.month + 1);
    final totals = <String, int>{};
    for (var i = 0; i < count; i++) {
      final month = DateTime(first.year, first.month + i);
      totals[_monthKey(month)] = 0;
    }
    for (final item in values) {
      final start = item.eventStart?.toLocal();
      if (start == null || item.status == CompetitionStatus.draft) continue;
      if (start.isBefore(first) || !start.isBefore(afterLast)) continue;
      final key = _monthKey(DateTime(start.year, start.month));
      totals.update(key, (value) => value + 1, ifAbsent: () => 1);
    }
    return totals;
  }
}

String _monthKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}';

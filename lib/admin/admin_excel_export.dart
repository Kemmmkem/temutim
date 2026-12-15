import 'dart:typed_data';

import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'package:syncfusion_officechart/officechart.dart';

import '../models/admin_dashboard_metrics.dart';
import '../models/admin_report.dart';
import '../models/competition.dart';

const _red = '#CE263F';
const _burgundy = '#71001D';
const _pink = '#FFF1F4';
const _gold = '#E3A62F';
const _ink = '#132238';
const _muted = '#657080';
const _white = '#FFFFFF';
const _border = '#D7DCE2';
const _lightGray = '#F7F8FA';

/// Creates a desktop-oriented managerial workbook with native Excel charts.
Uint8List buildAdminReportWorkbook({
  required DateTime generatedAt,
  required AdminDashboardMetrics metrics,
  required AdminReport competitionReport,
}) {
  final workbook = Workbook(5);
  var stage = 'inisialisasi workbook';
  try {
    final dashboard = workbook.worksheets[0]..name = 'Dashboard';
    final students = workbook.worksheets[1]..name = 'Mahasiswa';
    final lecturers = workbook.worksheets[2]..name = 'Dosen';
    final collaboration = workbook.worksheets[3]..name = 'Kolaborasi';
    final competitions = workbook.worksheets[4]..name = 'Lomba';
    stage = 'membuat Dashboard';
    _buildDashboard(dashboard, generatedAt, metrics, competitionReport);
    stage = 'membuat sheet Mahasiswa';
    _buildStudentSheet(students, metrics);
    stage = 'membuat sheet Dosen';
    _buildLecturerSheet(lecturers, metrics);
    stage = 'membuat sheet Kolaborasi';
    _buildCollaborationSheet(collaboration, metrics);
    stage = 'membuat sheet Lomba';
    _buildCompetitionSheet(competitions, competitionReport);
    stage = 'menyimpan workbook';
    final bytes = workbook.saveAsStream();
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw StateError('Gagal membuat file Excel.');
    }
    return Uint8List.fromList(bytes);
  } catch (error, stackTrace) {
    Error.throwWithStackTrace(
      StateError('Gagal saat $stage: $error'),
      stackTrace,
    );
  } finally {
    workbook.dispose();
  }
}

void _buildDashboard(
  Worksheet sheet,
  DateTime generatedAt,
  AdminDashboardMetrics metrics,
  AdminReport report,
) {
  _baseSheet(sheet, lastColumn: 21);
  _setWidths(sheet, {
    'A': 24,
    'B': 12,
    'C': 3,
    'D': 24,
    'E': 12,
    'F:G': 3,
    'H:U': 11,
  });
  _title(sheet, 'A1:U2', 'DASHBOARD MANAJERIAL TEMUTIM');
  _labelValue(sheet, 3, 1, 'Dibuat pada', _dateTime(generatedAt));
  _labelValue(sheet, 3, 4, 'Pembaruan data', _dateTime(metrics.updatedAt));
  _section(sheet, 'A5:F5', 'IKHTISAR KINERJA KAMPUS');
  _kpi(sheet, 6, 1, 'Profil mahasiswa', metrics.profiles.total, _red);
  _kpi(sheet, 7, 1, 'Profil lengkap', metrics.profiles.complete, _gold);
  _kpi(sheet, 8, 1, 'Siap kegiatan', metrics.readiness.active, _red);
  _kpi(
    sheet,
    6,
    4,
    'Dosen',
    metrics.lecturers.available ? metrics.lecturers.total : 0,
    _gold,
  );
  _kpi(sheet, 7, 4, 'Kebutuhan tim', metrics.collaboration.teamNeeds, _red);
  _kpi(sheet, 8, 4, 'Total lomba', report.total, _gold);

  final skillEnd = _table(
    sheet,
    startRow: 11,
    startColumn: 1,
    title: 'KEAHLIAN MAHASISWA TERATAS',
    values: metrics.profiles.bySkill,
    limit: 8,
  );
  final interestEnd = _table(
    sheet,
    startRow: 11,
    startColumn: 4,
    title: 'MINAT MAHASISWA TERATAS',
    values: metrics.profiles.byInterest,
    limit: 8,
  );
  final demandEnd = _table(
    sheet,
    startRow: 23,
    startColumn: 1,
    title: 'PERMINTAAN SKILL KOLABORASI',
    values: metrics.collaboration.teamSkillDemand,
    limit: 8,
  );
  final categoryEnd = _table(
    sheet,
    startRow: 23,
    startColumn: 4,
    title: 'KATEGORI LOMBA',
    values: report.byCategory,
    limit: 8,
  );

  _addChart(
    sheet,
    type: ExcelChartType.bar,
    dataRange: 'A12:B$skillEnd',
    title: 'Keahlian Mahasiswa Teratas',
    topRow: 4,
    bottomRow: 16,
    leftColumn: 8,
    rightColumn: 14,
    showLegend: false,
  );
  _addChart(
    sheet,
    type: ExcelChartType.doughnut,
    dataRange: 'D12:E$interestEnd',
    title: 'Komposisi Minat Mahasiswa',
    topRow: 18,
    bottomRow: 31,
    leftColumn: 8,
    rightColumn: 14,
    showLegend: true,
  );
  _addChart(
    sheet,
    type: ExcelChartType.column,
    dataRange: 'A24:B$demandEnd',
    title: 'Permintaan Skill Kolaborasi',
    topRow: 4,
    bottomRow: 16,
    leftColumn: 15,
    rightColumn: 21,
    showLegend: false,
  );
  _addChart(
    sheet,
    type: ExcelChartType.pie,
    dataRange: 'D24:E$categoryEnd',
    title: 'Komposisi Kategori Lomba',
    topRow: 18,
    bottomRow: 31,
    leftColumn: 15,
    rightColumn: 21,
    showLegend: true,
  );

  _section(sheet, 'A34:U34', 'CATATAN MANAJERIAL');
  final note = sheet.getRangeByName('A35:U37');
  note.merge();
  note.setText(_managerialNote(metrics, report));
  note.cellStyle
    ..fontColor = _muted
    ..italic = true
    ..wrapText = true
    ..vAlign = VAlignType.center;
  _allBorders(note);
}

void _buildStudentSheet(Worksheet sheet, AdminDashboardMetrics metrics) {
  _baseSheet(sheet, lastColumn: 12);
  _setWidths(sheet, {'A': 30, 'B': 12, 'C': 3, 'D:L': 12});
  _title(sheet, 'A1:L2', 'RINGKASAN MAHASISWA');
  _summaryTable(sheet, 4, {
    'Total profil': metrics.profiles.total,
    'Profil lengkap': metrics.profiles.complete,
    'Kelengkapan profil (%)': metrics.completionPercent,
    'Siap mengikuti kegiatan': metrics.readiness.active,
  });
  final programEnd = _table(
    sheet,
    startRow: 11,
    startColumn: 1,
    title: 'PROGRAM STUDI',
    values: metrics.profiles.byProgram,
  );
  final skillStart = programEnd + 3;
  final skillEnd = _table(
    sheet,
    startRow: skillStart,
    startColumn: 1,
    title: 'KEAHLIAN',
    values: metrics.profiles.bySkill,
  );
  final interestStart = skillEnd + 3;
  final interestEnd = _table(
    sheet,
    startRow: interestStart,
    startColumn: 1,
    title: 'MINAT',
    values: metrics.profiles.byInterest,
  );
  _addChart(
    sheet,
    type: ExcelChartType.pie,
    dataRange: 'A12:B$programEnd',
    title: 'Komposisi Program Studi',
    topRow: 4,
    bottomRow: 17,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: true,
  );
  _addChart(
    sheet,
    type: ExcelChartType.bar,
    dataRange: 'A${skillStart + 1}:B$skillEnd',
    title: 'Distribusi Keahlian Mahasiswa',
    topRow: 19,
    bottomRow: 34,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: false,
  );
  _addChart(
    sheet,
    type: ExcelChartType.doughnut,
    dataRange: 'A${interestStart + 1}:B$interestEnd',
    title: 'Distribusi Minat Mahasiswa',
    topRow: 36,
    bottomRow: 50,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: true,
  );
}

void _buildLecturerSheet(Worksheet sheet, AdminDashboardMetrics metrics) {
  _baseSheet(sheet, lastColumn: 12);
  _setWidths(sheet, {'A': 30, 'B': 12, 'C': 3, 'D:L': 12});
  _title(sheet, 'A1:L2', 'RINGKASAN DOSEN');
  if (!metrics.lecturers.available) {
    _emptyState(sheet, 'Data dosen belum tersedia.');
    return;
  }
  _summaryTable(sheet, 4, {
    'Total dosen': metrics.lecturers.total,
    'Kegiatan dosen': metrics.lecturers.activityCount,
    'Kegiatan aktif': metrics.lecturers.activeCount,
    'Mahasiswa terlibat': metrics.lecturers.uniqueStudents,
    'Posisi diminta': metrics.lecturers.requestedPositions,
    'Posisi terisi': metrics.lecturers.filledPositions,
  });
  final typeEnd = _table(
    sheet,
    startRow: 13,
    startColumn: 1,
    title: 'JENIS KEGIATAN',
    values: metrics.lecturers.activitiesByType,
  );
  final monthStart = typeEnd + 3;
  final monthEnd = _table(
    sheet,
    startRow: monthStart,
    startColumn: 1,
    title: 'KEGIATAN PER BULAN',
    values: metrics.lecturers.activitiesByMonth,
  );
  _addChart(
    sheet,
    type: ExcelChartType.pie,
    dataRange: 'A14:B$typeEnd',
    title: 'Komposisi Jenis Kegiatan',
    topRow: 4,
    bottomRow: 18,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: true,
  );
  _addChart(
    sheet,
    type: ExcelChartType.column,
    dataRange: 'A${monthStart + 1}:B$monthEnd',
    title: 'Tren Kegiatan per Bulan',
    topRow: 20,
    bottomRow: 35,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: false,
  );
}

void _buildCollaborationSheet(Worksheet sheet, AdminDashboardMetrics metrics) {
  _baseSheet(sheet, lastColumn: 12);
  _setWidths(sheet, {'A': 30, 'B': 12, 'C': 3, 'D:L': 12});
  _title(sheet, 'A1:L2', 'RINGKASAN KOLABORASI');
  final data = metrics.collaboration;
  _summaryTable(sheet, 4, {
    'Kebutuhan tim': data.teamNeeds,
    'Kegiatan dosen': data.lecturerActivities,
    'Total kebutuhan': data.totalNeeds,
    'Posisi diminta dosen': data.lecturerRequestedPositions,
    'Posisi terisi': data.filledPositions,
    'Posisi dosen terbuka': data.openLecturerPositions,
    'Mahasiswa unik': data.uniqueStudents,
  });
  final end = _table(
    sheet,
    startRow: 14,
    startColumn: 1,
    title: 'PERMINTAAN KEAHLIAN TIM',
    values: data.teamSkillDemand,
  );
  _addChart(
    sheet,
    type: ExcelChartType.bar,
    dataRange: 'A15:B$end',
    title: 'Permintaan Keahlian Kolaborasi',
    topRow: 4,
    bottomRow: 20,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: false,
  );
}

void _buildCompetitionSheet(Worksheet sheet, AdminReport report) {
  _baseSheet(sheet, lastColumn: 12);
  _setWidths(sheet, {'A': 30, 'B': 12, 'C': 3, 'D:L': 12});
  _title(sheet, 'A1:L2', 'RINGKASAN LOMBA');
  _summaryTable(sheet, 4, {
    'Total lomba': report.total,
    'Tenggat dekat (7 hari)': report.nearDeadline,
  });
  final statuses = {
    for (final status in CompetitionStatus.values)
      status.label: report.byStatus[status] ?? 0,
  };
  final statusEnd = _table(
    sheet,
    startRow: 9,
    startColumn: 1,
    title: 'STATUS LOMBA',
    values: statuses,
  );
  final categoryStart = statusEnd + 3;
  final categoryEnd = _table(
    sheet,
    startRow: categoryStart,
    startColumn: 1,
    title: 'KATEGORI LOMBA',
    values: report.byCategory,
  );
  _addChart(
    sheet,
    type: ExcelChartType.doughnut,
    dataRange: 'A10:B$statusEnd',
    title: 'Komposisi Status Lomba',
    topRow: 4,
    bottomRow: 18,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: true,
  );
  _addChart(
    sheet,
    type: ExcelChartType.column,
    dataRange: 'A${categoryStart + 1}:B$categoryEnd',
    title: 'Distribusi Kategori Lomba',
    topRow: 20,
    bottomRow: 35,
    leftColumn: 4,
    rightColumn: 12,
    showLegend: false,
  );
}

void _baseSheet(Worksheet sheet, {required int lastColumn}) {
  sheet.showGridlines = false;
  sheet.getRangeByIndex(1, 1, 80, lastColumn).cellStyle
    ..fontName = 'Arial'
    ..fontSize = 10
    ..fontColor = _ink;
}

void _setWidths(Worksheet sheet, Map<String, double> widths) {
  for (final entry in widths.entries) {
    final columns = entry.key.split(':');
    final address = columns.length == 1
        ? '${columns.first}1'
        : '${columns.first}1:${columns.last}1';
    sheet.getRangeByName(address).columnWidth = entry.value;
  }
}

void _title(Worksheet sheet, String address, String text) {
  final range = sheet.getRangeByName(address);
  range.merge();
  range.setText(text);
  range.rowHeight = 25;
  range.cellStyle
    ..backColor = _burgundy
    ..fontColor = _white
    ..fontSize = 18
    ..bold = true
    ..hAlign = HAlignType.center
    ..vAlign = VAlignType.center;
  _allBorders(range, color: _burgundy);
}

void _section(Worksheet sheet, String address, String text) {
  final range = sheet.getRangeByName(address);
  range.merge();
  range.setText(text);
  range.cellStyle
    ..backColor = _red
    ..fontColor = _white
    ..bold = true
    ..vAlign = VAlignType.center;
  _allBorders(range, color: _red);
}

void _labelValue(
  Worksheet sheet,
  int row,
  int column,
  String label,
  String value,
) {
  final labelCell = sheet.getRangeByIndex(row, column);
  final valueCell = sheet.getRangeByIndex(row, column + 1);
  labelCell.setText(label);
  valueCell.setText(value);
  labelCell.cellStyle.bold = true;
  valueCell.cellStyle.fontColor = _muted;
  _allBorders(sheet.getRangeByIndex(row, column, row, column + 1));
}

void _kpi(
  Worksheet sheet,
  int row,
  int column,
  String label,
  int value,
  String color,
) {
  final labelCell = sheet.getRangeByIndex(row, column);
  final valueCell = sheet.getRangeByIndex(row, column + 1);
  labelCell.setText(label);
  valueCell.setNumber(value.toDouble());
  labelCell.cellStyle.bold = true;
  valueCell.cellStyle
    ..backColor = color
    ..fontColor = color == _gold ? _ink : _white
    ..fontSize = 16
    ..bold = true
    ..hAlign = HAlignType.center
    ..vAlign = VAlignType.center;
  _allBorders(sheet.getRangeByIndex(row, column, row, column + 1));
}

void _summaryTable(Worksheet sheet, int startRow, Map<String, int> values) {
  _section(sheet, 'A$startRow:B$startRow', 'INDIKATOR UTAMA');
  var row = startRow + 1;
  for (final entry in values.entries) {
    sheet.getRangeByIndex(row, 1).setText(entry.key);
    sheet.getRangeByIndex(row, 2).setNumber(entry.value.toDouble());
    sheet.getRangeByIndex(row, 1).cellStyle.bold = true;
    sheet.getRangeByIndex(row, 2).cellStyle.hAlign = HAlignType.center;
    if (row.isEven) {
      sheet.getRangeByIndex(row, 1, row, 2).cellStyle.backColor = _lightGray;
    }
    _allBorders(sheet.getRangeByIndex(row, 1, row, 2));
    row++;
  }
}

int _table(
  Worksheet sheet, {
  required int startRow,
  required int startColumn,
  required String title,
  required Map<String, int> values,
  int? limit,
}) {
  final endColumn = startColumn + 1;
  final titleRange = sheet.getRangeByIndex(
    startRow,
    startColumn,
    startRow,
    endColumn,
  );
  titleRange.merge();
  titleRange.setText(title);
  titleRange.cellStyle
    ..backColor = _red
    ..fontColor = _white
    ..bold = true;
  _allBorders(titleRange, color: _red);
  final headerRow = startRow + 1;
  sheet.getRangeByIndex(headerRow, startColumn).setText('Kategori');
  sheet.getRangeByIndex(headerRow, endColumn).setText('Jumlah');
  final header = sheet.getRangeByIndex(
    headerRow,
    startColumn,
    headerRow,
    endColumn,
  );
  header.cellStyle
    ..backColor = _pink
    ..fontColor = _burgundy
    ..bold = true
    ..hAlign = HAlignType.center;
  _allBorders(header);
  final entries = _sorted(values);
  final visible = limit == null ? entries : entries.take(limit).toList();
  var row = headerRow + 1;
  if (visible.isEmpty) {
    sheet.getRangeByIndex(row, startColumn).setText('Belum ada data');
    sheet.getRangeByIndex(row, endColumn).setNumber(0);
    sheet
            .getRangeByIndex(row, startColumn, row, endColumn)
            .cellStyle
            .fontColor =
        _muted;
    _allBorders(sheet.getRangeByIndex(row, startColumn, row, endColumn));
    return row;
  }
  for (final entry in visible) {
    sheet.getRangeByIndex(row, startColumn).setText(entry.key);
    sheet.getRangeByIndex(row, endColumn).setNumber(entry.value.toDouble());
    sheet.getRangeByIndex(row, endColumn).cellStyle.hAlign = HAlignType.center;
    if (row.isEven) {
      sheet
              .getRangeByIndex(row, startColumn, row, endColumn)
              .cellStyle
              .backColor =
          _lightGray;
    }
    _allBorders(sheet.getRangeByIndex(row, startColumn, row, endColumn));
    row++;
  }
  return row - 1;
}

void _addChart(
  Worksheet sheet, {
  required ExcelChartType type,
  required String dataRange,
  required String title,
  required int topRow,
  required int bottomRow,
  required int leftColumn,
  required int rightColumn,
  required bool showLegend,
}) {
  final charts = sheet.charts is ChartCollection
      ? sheet.charts as ChartCollection
      : ChartCollection(sheet);
  final chart = charts.add();
  chart.chartType = type;
  chart.dataRange = sheet.getRangeByName(dataRange);
  chart.isSeriesInRows = false;
  chart.chartTitle = title;
  chart.hasLegend = showLegend;
  if (showLegend) chart.legend!.position = ExcelLegendPosition.bottom;
  chart.topRow = topRow;
  chart.bottomRow = bottomRow;
  chart.leftColumn = leftColumn;
  chart.rightColumn = rightColumn;
  if (chart.series.count > 0) {
    chart.series[0].dataLabels.isValue = true;
    chart.series[0].dataLabels.isCategoryName =
        type == ExcelChartType.pie || type == ExcelChartType.doughnut;
  }
  sheet.charts = charts;
}

void _allBorders(Range range, {String color = _border}) {
  range.cellStyle.borders.all
    ..lineStyle = LineStyle.thin
    ..color = color;
}

void _emptyState(Worksheet sheet, String message) {
  final range = sheet.getRangeByName('A4:L6');
  range.merge();
  range.setText(message);
  range.cellStyle
    ..fontColor = _muted
    ..italic = true
    ..hAlign = HAlignType.center
    ..vAlign = VAlignType.center;
  _allBorders(range);
}

List<MapEntry<String, int>> _sorted(Map<String, int> values) {
  final entries = values.entries.toList();
  entries.sort((a, b) {
    final byValue = b.value.compareTo(a.value);
    return byValue != 0 ? byValue : a.key.compareTo(b.key);
  });
  return entries;
}

String _dateTime(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
}

String _managerialNote(AdminDashboardMetrics metrics, AdminReport report) {
  final skills = _sorted(metrics.profiles.bySkill);
  final topSkill = skills.isEmpty
      ? 'belum tersedia'
      : '${skills.first.key} (${skills.first.value})';
  return 'Kelengkapan profil mahasiswa mencapai ${metrics.completionPercent}%. '
      'Keahlian paling banyak adalah $topSkill. Terdapat ${metrics.collaboration.teamNeeds} kebutuhan tim dan '
      '${report.nearDeadline} lomba dengan tenggat dalam 7 hari. Gunakan sheet detail dan grafik untuk membandingkan setiap indikator.';
}

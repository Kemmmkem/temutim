import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'admin_ui.dart';

const adminChartPalette = <Color>[
  adminRed,
  Color(0xFF536586),
  Color(0xFF388A72),
  Color(0xFFD49A35),
  Color(0xFF9567A1),
  Color(0xFFE17868),
];

class AdminChartDatum {
  const AdminChartDatum({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;
}

List<AdminChartDatum> adminChartData(
  Map<String, int> values, {
  Map<String, String> labels = const {},
}) {
  final entries = values.entries.toList()
    ..sort((a, b) {
      final byValue = b.value.compareTo(a.value);
      return byValue != 0 ? byValue : a.key.compareTo(b.key);
    });
  return [
    for (var index = 0; index < entries.length; index++)
      AdminChartDatum(
        label: labels[entries[index].key] ?? entries[index].key,
        value: entries[index].value,
        color: adminChartPalette[index % adminChartPalette.length],
      ),
  ];
}

class AdminDonutChart extends StatelessWidget {
  const AdminDonutChart({
    super.key,
    required this.title,
    required this.data,
    this.centerLabel,
    this.centerValue,
    this.pie = false,
    this.caption,
  });

  final String title;
  final List<AdminChartDatum> data;
  final String? centerLabel;
  final String? centerValue;
  final bool pie;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final visible = data.where((item) => item.value > 0).toList();
    final total = visible.fold<int>(0, (sum, item) => sum + item.value);
    final summary = total == 0
        ? '$title. Belum ada data.'
        : '$title. ${visible.map((item) => '${item.label}: ${item.value}').join(', ')}.';

    return _ChartCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total == 0)
            Text('Belum ada data', style: adminText(11, 16, color: adminMuted))
          else
            Semantics(
              label: summary,
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(112),
                            painter: _DonutPainter(
                              data: visible,
                              total: total,
                              pie: pie,
                            ),
                          ),
                          if (!pie)
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (centerValue != null)
                                  Text(
                                    centerValue!,
                                    style: adminText(
                                      18,
                                      22,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                if (centerLabel != null)
                                  Text(
                                    centerLabel!,
                                    textAlign: TextAlign.center,
                                    style: adminText(9, 13, color: adminMuted),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final item in visible)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: item.color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: adminText(
                                        10,
                                        14,
                                        color: adminMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${item.value}',
                                    style: adminText(
                                      11,
                                      16,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (caption != null) ...[
            const SizedBox(height: 8),
            Text(caption!, style: adminText(10, 15, color: adminMuted)),
          ],
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.data, required this.total, required this.pie})
    : _signature = data
          .map((item) => '${item.label}:${item.value}:${item.color.toARGB32()}')
          .join('|');

  final List<AdminChartDatum> data;
  final int total;
  final bool pie;
  final String _signature;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 15.0;
    final center = size.center(Offset.zero);
    final radius = pie
        ? math.min(size.width, size.height) / 2
        : (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (!pie) {
      final track = Paint()
        ..color = adminBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawCircle(center, radius, track);
    }

    var start = -math.pi / 2;
    for (final item in data) {
      final sweep = 2 * math.pi * item.value / total;
      final paint = Paint()
        ..color = item.color
        ..style = pie ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, start, sweep, pie, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      _signature != oldDelegate._signature ||
      total != oldDelegate.total ||
      pie != oldDelegate.pie;
}

class AdminHorizontalBarChart extends StatelessWidget {
  const AdminHorizontalBarChart({
    super.key,
    required this.title,
    required this.data,
    this.maxItems = 5,
  });

  final String title;
  final List<AdminChartDatum> data;
  final int maxItems;

  @override
  Widget build(BuildContext context) {
    final sorted = data.where((item) => item.value >= 0).toList()
      ..sort((a, b) {
        final byValue = b.value.compareTo(a.value);
        return byValue != 0 ? byValue : a.label.compareTo(b.label);
      });
    if (sorted.isEmpty || !sorted.any((item) => item.value > 0)) {
      return _ChartCard(
        title: title,
        child: Text(
          'Belum ada data',
          style: adminText(11, 16, color: adminMuted),
        ),
      );
    }

    final count = maxItems.clamp(1, sorted.length).toInt();
    final shown = sorted.take(count).toList();
    final remainder = sorted
        .skip(count)
        .fold<int>(0, (sum, item) => sum + item.value);
    if (remainder > 0) {
      shown.add(
        AdminChartDatum(label: 'Lainnya', value: remainder, color: adminMuted),
      );
    }
    final maximum = shown.fold<int>(
      0,
      (largest, item) => item.value > largest ? item.value : largest,
    );
    final summary =
        '$title. ${shown.map((item) => '${item.label}: ${item.value}').join(', ')}.';

    return _ChartCard(
      title: title,
      child: Semantics(
        label: summary,
        child: ExcludeSemantics(
          child: Column(
            children: [
              for (final item in shown)
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: adminText(10, 15, color: adminMuted),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${item.value}',
                            style: adminText(11, 16, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 8,
                          child: Stack(
                            children: [
                              const Positioned.fill(
                                child: ColoredBox(color: adminSurface),
                              ),
                              FractionallySizedBox(
                                widthFactor: item.value / maximum,
                                alignment: Alignment.centerLeft,
                                child: ColoredBox(color: item.color),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminMonthlyBarChart extends StatelessWidget {
  const AdminMonthlyBarChart({
    super.key,
    required this.title,
    required this.data,
  });

  final String title;
  final List<AdminChartDatum> data;

  @override
  Widget build(BuildContext context) {
    final maximum = data.fold<int>(
      0,
      (m, item) => item.value > m ? item.value : m,
    );
    if (data.isEmpty || maximum == 0) {
      return _ChartCard(
        title: title,
        child: Text(
          'Belum ada jadwal lomba tercatat untuk periode ini.',
          style: adminText(11, 16, color: adminMuted),
        ),
      );
    }
    final summary =
        '$title. ${data.map((item) => '${item.label}: ${item.value}').join(', ')}.';
    return _ChartCard(
      title: title,
      child: Semantics(
        label: summary,
        child: ExcludeSemantics(
          child: SizedBox(
            height: 116,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final item in data)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${item.value}',
                            style: adminText(
                              8,
                              11,
                              color: adminMuted,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            height: item.value == 0
                                ? 2
                                : 8 + 50 * item.value / maximum,
                            decoration: BoxDecoration(
                              color: item.value == 0 ? adminBorder : item.color,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: adminText(7, 9, color: adminMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdminLineChart extends StatelessWidget {
  const AdminLineChart({super.key, required this.title, required this.data});

  final String title;
  final List<AdminChartDatum> data;

  @override
  Widget build(BuildContext context) {
    final maximum = data.fold<int>(
      0,
      (largest, item) => math.max(largest, item.value),
    );
    return _ChartCard(
      title: title,
      child: maximum == 0
          ? Text(
              'Belum ada kegiatan pada periode ini.',
              style: adminText(11, 16, color: adminMuted),
            )
          : Semantics(
              label:
                  '$title. ${data.map((item) => '${item.label}: ${item.value}').join(', ')}.',
              child: ExcludeSemantics(
                child: SizedBox(
                  height: 132,
                  child: Column(
                    children: [
                      Expanded(
                        child: CustomPaint(
                          key: const ValueKey('admin-line-chart-paint'),
                          size: Size.infinite,
                          painter: _LineChartPainter(
                            values: data.map((item) => item.value).toList(),
                            maximum: maximum,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final item in data)
                            Expanded(
                              child: Text(
                                item.label,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: adminText(8, 11, color: adminMuted),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  const _LineChartPainter({required this.values, required this.maximum});

  final List<int> values;
  final int maximum;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || maximum <= 0) return;
    final grid = Paint()
      ..color = adminBorder
      ..strokeWidth = 1;
    for (var row = 0; row <= 2; row++) {
      final y = size.height * row / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          values.length == 1
              ? size.width / 2
              : size.width * index / (values.length - 1),
          size.height - (size.height * values[index] / maximum),
        ),
    ];
    final area = Path()..moveTo(points.first.dx, size.height);
    for (final point in points) {
      area.lineTo(point.dx, point.dy);
    }
    area
      ..lineTo(points.last.dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55D82242), Color(0x08D82242)],
        ).createShader(Offset.zero & size),
    );

    final line = Paint()
      ..color = adminRed
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, line);
    for (final point in points) {
      canvas.drawCircle(point, 4, Paint()..color = Colors.white);
      canvas.drawCircle(point, 3, Paint()..color = adminRed);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      maximum != oldDelegate.maximum ||
      values.join(',') != oldDelegate.values.join(',');
}

class AdminSkillGapDatum {
  const AdminSkillGapDatum({
    required this.label,
    required this.demand,
    required this.ready,
  });
  final String label;
  final int demand;
  final int ready;
}

class AdminSkillDemandChart extends StatelessWidget {
  const AdminSkillDemandChart({
    super.key,
    required this.title,
    required this.data,
  });

  final String title;
  final List<AdminSkillGapDatum> data;

  @override
  Widget build(BuildContext context) {
    final rows =
        data.where((item) => item.demand > 0 || item.ready > 0).toList()
          ..sort((a, b) {
            final byGap = (b.demand - b.ready).compareTo(a.demand - a.ready);
            return byGap != 0 ? byGap : b.demand.compareTo(a.demand);
          });
    if (rows.isEmpty) {
      return _ChartCard(
        title: title,
        child: Text(
          'Belum ada data kebutuhan skill atau kesiapan mahasiswa.',
          style: adminText(11, 16, color: adminMuted),
        ),
      );
    }
    final maxValue = rows.fold<int>(
      0,
      (m, item) => math.max(m, math.max(item.demand, item.ready)),
    );
    return _ChartCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Iklan kebutuhan tim dibanding mahasiswa aktif yang mencantumkan skill. Ini indikator arah, bukan jumlah posisi yang pasti terisi.',
            style: adminText(10, 15, color: adminMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _LegendDot(color: adminRed, label: 'Kebutuhan tim'),
              const SizedBox(width: 14),
              _LegendDot(
                color: const Color(0xFF388A72),
                label: 'Mahasiswa siap',
              ),
            ],
          ),
          const SizedBox(height: 2),
          for (final item in rows.take(5))
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: adminText(10, 15, color: adminMuted),
                        ),
                      ),
                      Text(
                        '${item.demand} · ${item.ready}',
                        style: adminText(10, 15, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _pairBar(item.demand, item.ready, maxValue),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _pairBar(int demand, int ready, int maximum) => Column(
    children: [
      _singleBar(demand, maximum, adminRed),
      const SizedBox(height: 3),
      _singleBar(ready, maximum, const Color(0xFF388A72)),
    ],
  );

  Widget _singleBar(int value, int maximum, Color color) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: SizedBox(
      height: 5,
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: adminSurface)),
          FractionallySizedBox(
            widthFactor: value / maximum,
            alignment: Alignment.centerLeft,
            child: ColoredBox(color: color),
          ),
        ],
      ),
    ),
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: adminText(9, 13, color: adminMuted)),
    ],
  );
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: adminCardDecoration(large: true),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: adminText(13, 19, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

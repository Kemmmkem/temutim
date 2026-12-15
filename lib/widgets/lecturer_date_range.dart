import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/lecturer_activity.dart';
import 'lecturer_ui.dart';
import 'student_navigation.dart';

class LecturerDateRange extends StatefulWidget {
  const LecturerDateRange({
    super.key,
    required this.today,
    required this.initialMonth,
    required this.start,
    required this.end,
    required this.onSelected,
    required this.scale,
  });
  final DateTime today, initialMonth;
  final DateTime? start, end;
  final ValueChanged<DateTime> onSelected;
  final double scale;
  @override
  State<LecturerDateRange> createState() => _LecturerDateRangeState();
}

class _LecturerDateRangeState extends State<LecturerDateRange> {
  double _horizontalDrag = 0;
  late DateTime _month = DateTime.utc(
    widget.initialMonth.year,
    widget.initialMonth.month,
  );
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _green = Color(0xff108b50);
  void _shift(int direction) {
    final next = DateTime.utc(_month.year, _month.month + direction);
    final earliest = DateTime.utc(widget.today.year, widget.today.month);
    if (next.isBefore(earliest) || next.isAfter(DateTime.utc(2100, 11))) return;
    setState(() => _month = next);
  }

  Widget _legend(String text, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10 * widget.scale,
        height: 10 * widget.scale,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      SizedBox(width: 3 * widget.scale),
      Text(
        text,
        style: lecturerText(12 * widget.scale, 18 * widget.scale, color: color),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    final text = widget.start == null
        ? 'Tanggal mulai – Tanggal selesai'
        : widget.end == null
        ? '${activityDate(widget.start!)} – Tanggal selesai'
        : '${activityDate(widget.start!, year: widget.start!.year != widget.end!.year)} – ${activityDate(widget.end!)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Periode kegiatan: $text',
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16 * s, vertical: 17 * s),
            decoration: BoxDecoration(
              color: homeSurface,
              borderRadius: BorderRadius.circular(20 * s),
            ),
            child: Row(
              children: [
                lecturerIcon('calendardays', 20 * s, color: homeMuted),
                SizedBox(width: 10 * s),
                Expanded(
                  child: Text(
                    text,
                    style: lecturerText(
                      14 * s,
                      22 * s,
                      color: widget.start == null ? homeMuted : homeInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24 * s, vertical: 10 * s),
          child: Row(
            children: [
              _legend('Mulai', _green),
              SizedBox(width: 58 * s),
              _legend('Selesai', homeRed),
            ],
          ),
        ),
        _calendar(_month, true),
        SizedBox(height: 8 * s),
        _calendar(DateTime.utc(_month.year, _month.month + 1), false),
      ],
    );
  }

  // Keep navigation on both headers: the first month can be scrolled off screen.
  Widget _calendar(DateTime month, bool primary) {
    final s = widget.scale;
    final offset = month.weekday - 1;
    final days = DateTime.utc(month.year, month.month + 1, 0).day;
    final rows = ((offset + days) / 7).ceil();
    final textScale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final cellHeight = math.max(36.0, 24 * textScale) * s;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => _horizontalDrag = 0,
      onHorizontalDragUpdate: (details) => _horizontalDrag += details.delta.dx,
      onHorizontalDragEnd: (_) {
        if (_horizontalDrag.abs() >= 40) _shift(_horizontalDrag < 0 ? 1 : -1);
        _horizontalDrag = 0;
      },
      onHorizontalDragCancel: () => _horizontalDrag = 0,
      child: Container(
        key: ValueKey('need-month-${month.year}-${month.month}'),
        padding: EdgeInsets.fromLTRB(12 * s, 16 * s, 12 * s, 20 * s),
        constraints: BoxConstraints(minHeight: 300 * s),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20 * s),
          border: Border.all(color: homeBorder),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _monthArrow(-1, s, primary),
                Expanded(
                  child: Text(
                    '${_months[month.month - 1]} ${month.year}',
                    textAlign: TextAlign.center,
                    style: lecturerText(
                      14 * s,
                      22 * s,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                _monthArrow(1, s, primary),
              ],
            ),
            SizedBox(height: 12 * s),
            Row(
              children: [
                for (final day in [
                  'Sen',
                  'Sel',
                  'Rab',
                  'Kam',
                  'Jum',
                  'Sab',
                  'Min',
                ])
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: lecturerText(11 * s, 16 * s, color: homeMuted),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 10 * s),
            for (var week = 0; week < rows; week++)
              Row(
                children: [
                  for (var weekday = 0; weekday < 7; weekday++)
                    Expanded(
                      child: _day(
                        month,
                        week * 7 + weekday - offset + 1,
                        days,
                        cellHeight,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _monthArrow(int direction, double s, bool primary) {
    final candidate = DateTime.utc(_month.year, _month.month + direction);
    final enabled =
        !candidate.isBefore(
          DateTime.utc(widget.today.year, widget.today.month),
        ) &&
        !candidate.isAfter(DateTime.utc(2100, 11));
    return SizedBox(
      width: 32 * s,
      height: 28 * s,
      child: IconButton(
        key: ValueKey(
          '${direction < 0 ? 'need-month-previous' : 'need-month-next'}${primary ? '' : '-secondary'}',
        ),
        padding: EdgeInsets.zero,
        tooltip:
            '${direction < 0 ? 'Bulan sebelumnya' : 'Bulan berikutnya'}${primary ? '' : ', kalender kedua'}',
        onPressed: enabled ? () => _shift(direction) : null,
        icon: Opacity(
          opacity: enabled ? 1 : .25,
          child: Transform.rotate(
            angle: direction < 0 ? 0 : math.pi,
            child: lecturerIcon('arrowleft', 14 * s, color: homeMuted),
          ),
        ),
      ),
    );
  }

  Widget _day(DateTime month, int day, int days, double height) {
    if (day < 1 || day > days) return SizedBox(height: height);
    final s = widget.scale, date = DateTime.utc(month.year, month.month, day);
    final enabled = !date.isBefore(activityDay(widget.today));
    final start = date == widget.start, end = date == widget.end;
    final between =
        widget.start != null &&
        widget.end != null &&
        !date.isBefore(widget.start!) &&
        !date.isAfter(widget.end!);
    final color = end
        ? homeRed
        : start
        ? _green
        : null;
    final label =
        '${activityDate(date)}${start ? ', tanggal mulai' : ''}${end ? ', tanggal selesai' : ''}';
    return Semantics(
      label: label,
      excludeSemantics: true,
      onTap: enabled ? () => widget.onSelected(date) : null,
      button: true,
      enabled: enabled,
      selected: start || end,
      child: SizedBox(
        height: height,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('need-day-${date.year}-${date.month}-${date.day}'),
            onTap: enabled ? () => widget.onSelected(date) : null,
            borderRadius: BorderRadius.circular(18 * s),
            child: Center(
              child: Container(
                width: double.infinity,
                height:
                    math.max(
                      30.0,
                      22 * (MediaQuery.textScalerOf(context).scale(12) / 12),
                    ) *
                    s,
                decoration: BoxDecoration(
                  color: between ? homePink : null,
                  borderRadius: BorderRadius.horizontal(
                    left: start ? Radius.circular(18 * s) : Radius.zero,
                    right: end ? Radius.circular(18 * s) : Radius.zero,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 30 * s,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(18 * s),
                    ),
                    child: Text(
                      '$day',
                      style: lecturerText(
                        12 * s,
                        18 * s,
                        color: color != null
                            ? Colors.white
                            : enabled
                            ? homeMuted
                            : homeMuted.withValues(alpha: .35),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

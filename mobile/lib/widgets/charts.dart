import 'dart:math';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';

/// Charts are custom-painted (CustomPainter) instead of pulling
/// fl_chart: fewer dependencies, full control over the design,
/// and easy to explain in the defense ("we draw the line/bar
/// chart ourselves from the data points").

/// Smooth area line chart for the hourly demand profile (kW).
class AreaLineChart extends StatelessWidget {
  const AreaLineChart({super.key, required this.values, this.height = 150});
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _AreaLinePainter(values)),
    );
  }
}

class _AreaLinePainter extends CustomPainter {
  _AreaLinePainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = values.reduce(max) * 1.15;
    const leftPad = 28.0;
    const bottomPad = 18.0;
    final w = size.width - leftPad;
    final h = size.height - bottomPad;

    // Gridlines + y labels (0 / 20 / 40 / 60 style).
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = h - h * i / 3;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final label = (maxV * i / 3).round().toString();
      final tp = TextPainter(
        text: TextSpan(
            text: label,
            style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    Offset point(int i) => Offset(
          leftPad + w * i / (values.length - 1),
          h - (values[i] / maxV) * h,
        );

    final line = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < values.length; i++) {
      final p = point(i);
      final prev = point(i - 1);
      final midX = (prev.dx + p.dx) / 2;
      line.cubicTo(midX, prev.dy, midX, p.dy, p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(point(values.length - 1).dx, h)
      ..lineTo(point(0).dx, h)
      ..close();
    canvas.drawPath(
        area, Paint()..color = AppColors.emerald.withValues(alpha: 0.14));
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.emerald
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // X labels every 6 hours.
    for (final hour in [0, 6, 12, 18, 23]) {
      if (hour >= values.length) continue;
      final tp = TextPainter(
        text: TextSpan(
            text: '${hour.toString().padLeft(2, '0')}:00',
            style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (point(hour).dx - tp.width / 2)
          .clamp(leftPad, size.width - tp.width);
      tp.paint(canvas, Offset(x, h + 4));
    }
  }

  @override
  bool shouldRepaint(_AreaLinePainter old) => old.values != values;
}

/// Vertical bar chart for weekly / monthly consumption.
class BarChart extends StatelessWidget {
  const BarChart({super.key, required this.points, this.height = 170});
  final List<EnergyPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BarPainter(points)),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.points);
  final List<EnergyPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final maxV = points.map((p) => p.kwh).reduce(max) * 1.15;
    const bottomPad = 20.0;
    const topPad = 16.0;
    final h = size.height - bottomPad - topPad;
    final slot = size.width / points.length;
    final barWidth = min(34.0, slot * 0.55);
    final maxIndex =
        points.indexWhere((p) => p.kwh == points.map((e) => e.kwh).reduce(max));

    for (var i = 0; i < points.length; i++) {
      final barH = (points[i].kwh / maxV) * h;
      final x = slot * i + (slot - barWidth) / 2;
      final y = topPad + h - barH;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, y, barWidth, barH),
        topLeft: const Radius.circular(7),
        topRight: const Radius.circular(7),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = i == maxIndex
              ? AppColors.emerald
              : AppColors.emerald.withValues(alpha: 0.35),
      );
      final value = TextPainter(
        text: TextSpan(
            text: points[i].kwh.round().toString(),
            style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10.5,
                fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      value.paint(canvas, Offset(x + (barWidth - value.width) / 2, y - 15));

      final label = TextPainter(
        text: TextSpan(
            text: points[i].label,
            style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
          canvas,
          Offset(x + (barWidth - label.width) / 2,
              topPad + h + 5));
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.points != points;
}

/// Donut chart for the energy breakdown (AC / Lighting / Other).
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.breakdown, this.size = 150});
  final List<EnergyBreakdown> breakdown;
  final double size;

  static const colors = [
    AppColors.emerald,
    Color(0xFF37B6A2),
    Color(0xFFB9CBD8),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _DonutPainter(breakdown)),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.breakdown);
  final List<EnergyBreakdown> breakdown;

  @override
  void paint(Canvas canvas, Size size) {
    final total = breakdown.fold<int>(0, (s, b) => s + b.pct);
    if (total == 0) return;
    final rect = Offset.zero & size;
    const stroke = 26.0;
    var start = -pi / 2;
    for (var i = 0; i < breakdown.length; i++) {
      final sweep = breakdown[i].pct / total * 2 * pi;
      canvas.drawArc(
        rect.deflate(stroke / 2),
        start + 0.02,
        sweep - 0.04,
        false,
        Paint()
          ..color = DonutChart.colors[i % DonutChart.colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.breakdown != breakdown;
}

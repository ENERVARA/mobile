import 'dart:math' as math;

import 'package:flutter/material.dart';

/// One day on a weekly chart — [value] is null when nothing was logged.
class ChartPoint {
  final String label;
  final double? value;
  const ChartPoint(this.label, this.value);
}

// Recharts' un-themed defaults (the web charts don't follow dark mode either).
const _axisColor = Color(0xFF666666);
const _gridColor = Color(0xFFCCCCCC);

const double _margin = 5;
const double _yAxisWidth = 60;
const double _xAxisHeight = 30;
const double _tick = 6;

/// The first `ceil(max/step)*step` ticks of Recharts' "nice" 5-tick scale.
({List<double> ticks, double max}) _niceScale(double rawMax) {
  if (rawMax <= 0) return (ticks: const [0, 1, 2, 3, 4], max: 4);
  final rough = rawMax / 4;
  final digits = (math.log(rough) / math.ln10).floor() + 1;
  final pow = math.pow(10, digits).toDouble();
  final step = (rough / pow / 0.05).ceil() * 0.05 * pow;
  final top = (rawMax / step).ceil() * step;
  final ticks = <double>[];
  for (var v = 0.0; v <= top + step * 0.001; v += step) {
    ticks.add(v);
  }
  return (ticks: ticks, max: top);
}

String _fmtTick(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

void _text(
  Canvas canvas,
  String text,
  Offset at, {
  TextAlign align = TextAlign.left,
  Color color = _axisColor,
  double size = 12,
  FontWeight weight = FontWeight.w400,
  double? maxWidth,
}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: weight)),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout(maxWidth: maxWidth ?? double.infinity);
  final dx = switch (align) {
    TextAlign.right || TextAlign.end => at.dx - tp.width,
    TextAlign.center => at.dx - tp.width / 2,
    _ => at.dx,
  };
  tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
}

void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
  final total = (b - a).distance;
  if (total == 0) return;
  final dir = (b - a) / total;
  var d = 0.0;
  while (d < total) {
    final end = math.min(d + 3, total);
    canvas.drawLine(a + dir * d, a + dir * end, paint);
    d += 6; // `strokeDasharray="3 3"`
  }
}

Rect _plotRect(Size size) =>
    Rect.fromLTRB(_margin + _yAxisWidth, _margin, size.width - _margin, size.height - _margin - _xAxisHeight);

/// Dashed horizontal grid, then both axes with their ticks and labels.
void _paintFrame(Canvas canvas, Rect plot, List<double> ticks, double maxY, List<String> labels, List<double> xs) {
  final grid = Paint()
    ..color = _gridColor
    ..strokeWidth = 1;
  final axis = Paint()
    ..color = _axisColor
    ..strokeWidth = 1;

  for (final t in ticks) {
    final y = plot.bottom - t / maxY * plot.height;
    _dashedLine(canvas, Offset(plot.left, y), Offset(plot.right, y), grid);
    canvas.drawLine(Offset(plot.left - _tick, y), Offset(plot.left, y), axis);
    _text(canvas, _fmtTick(t), Offset(plot.left - _tick - 2, y), align: TextAlign.right);
  }
  canvas.drawLine(Offset(plot.left, plot.top), Offset(plot.left, plot.bottom), axis);
  canvas.drawLine(Offset(plot.left, plot.bottom), Offset(plot.right, plot.bottom), axis);

  for (var i = 0; i < labels.length; i++) {
    canvas.drawLine(Offset(xs[i], plot.bottom), Offset(xs[i], plot.bottom + _tick), axis);
    _text(canvas, labels[i], Offset(xs[i], plot.bottom + _tick + 2 + 7), align: TextAlign.center);
  }
}

/// Recharts' default tooltip: a white box with a grey border, the category label
/// and one `name : value` line in the series colour.
void _paintTooltip(Canvas canvas, Size size, Offset anchor, String label, String line, Color seriesColor) {
  final title = TextPainter(
    text: TextSpan(text: label, style: const TextStyle(color: Color(0xFF333333), fontSize: 14)),
    textDirection: TextDirection.ltr,
  )..layout();
  final body = TextPainter(
    text: TextSpan(text: line, style: TextStyle(color: seriesColor, fontSize: 14)),
    textDirection: TextDirection.ltr,
  )..layout();
  final w = math.max(title.width, body.width) + 20;
  final h = title.height + body.height + 8 + 20;
  var left = anchor.dx - w / 2;
  left = left.clamp(0.0, math.max(0.0, size.width - w));
  var top = anchor.dy - h - 8;
  if (top < 0) top = anchor.dy + 12;
  final rect = RRect.fromRectAndRadius(Rect.fromLTWH(left, top, w, h), const Radius.circular(2));
  canvas.drawRRect(rect, Paint()..color = Colors.white);
  canvas.drawRRect(
    rect,
    Paint()
      ..style = PaintingStyle.stroke
      ..color = _gridColor,
  );
  title.paint(canvas, Offset(left + 10, top + 10));
  body.paint(canvas, Offset(left + 10, top + 10 + title.height + 8));
}

/// `BarChart` — one rounded-top bar per day, tap a bar for its value.
class DayBarChart extends StatefulWidget {
  final List<ChartPoint> points;
  final Color color;
  final double height;
  final String seriesName;
  final String unit;
  const DayBarChart({
    super.key,
    required this.points,
    required this.color,
    required this.height,
    required this.seriesName,
    required this.unit,
  });

  @override
  State<DayBarChart> createState() => _DayBarChartState();
}

class _DayBarChartState extends State<DayBarChart> {
  int? _active;

  void _hit(Offset p, Size size) {
    final plot = _plotRect(size);
    if (p.dx < plot.left || p.dx > plot.right) return setState(() => _active = null);
    final i = ((p.dx - plot.left) / (plot.width / widget.points.length)).floor().clamp(0, widget.points.length - 1);
    setState(() => _active = widget.points[i].value == null ? null : i);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, widget.height);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _hit(d.localPosition, size),
          onPanUpdate: (d) => _hit(d.localPosition, size),
          child: CustomPaint(
            size: size,
            painter: _BarPainter(widget.points, widget.color, _active, widget.seriesName, widget.unit),
          ),
        );
      },
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<ChartPoint> points;
  final Color color;
  final int? active;
  final String seriesName;
  final String unit;
  _BarPainter(this.points, this.color, this.active, this.seriesName, this.unit);

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _plotRect(size);
    final scale = _niceScale(points.fold<double>(0, (m, p) => math.max(m, p.value ?? 0)));
    final band = plot.width / points.length;
    final xs = [for (var i = 0; i < points.length; i++) plot.left + band * (i + 0.5)];

    // The hovered band's highlight sits behind the grid, as in Recharts.
    if (active != null) {
      canvas.drawRect(
        Rect.fromLTWH(plot.left + band * active!, plot.top, band, plot.height),
        Paint()..color = const Color(0x4DCCCCCC),
      );
    }
    _paintFrame(canvas, plot, scale.ticks, scale.max, [for (final p in points) p.label], xs);

    final barW = band * 0.8;
    for (var i = 0; i < points.length; i++) {
      final v = points[i].value;
      if (v == null || v <= 0) continue;
      final h = v / scale.max * plot.height;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(xs[i] - barW / 2, plot.bottom - h, barW, h),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()..color = color,
      );
    }

    if (active != null && points[active!].value != null) {
      final v = points[active!].value!;
      final top = plot.bottom - v / scale.max * plot.height;
      _paintTooltip(canvas, size, Offset(xs[active!], top), points[active!].label, '$seriesName : ${_fmtTick(v)} $unit', color);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.points != points || old.color != color || old.active != active;
}

/// `LineChart` — a smooth (monotone) line with a dot per logged day; days with
/// nothing logged break the line rather than dropping to zero.
class DayLineChart extends StatefulWidget {
  final List<ChartPoint> points;
  final Color color;
  final double height;
  final String seriesName;
  const DayLineChart({
    super.key,
    required this.points,
    required this.color,
    required this.height,
    required this.seriesName,
  });

  @override
  State<DayLineChart> createState() => _DayLineChartState();
}

class _DayLineChartState extends State<DayLineChart> {
  int? _active;

  void _hit(Offset p, Size size) {
    final plot = _plotRect(size);
    final n = widget.points.length;
    if (n == 0 || p.dx < plot.left - 10 || p.dx > plot.right + 10) return setState(() => _active = null);
    final step = n > 1 ? plot.width / (n - 1) : 0;
    final i = n > 1 ? ((p.dx - plot.left) / step).round().clamp(0, n - 1) : 0;
    setState(() => _active = widget.points[i].value == null ? null : i);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, widget.height);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _hit(d.localPosition, size),
          onPanUpdate: (d) => _hit(d.localPosition, size),
          child: CustomPaint(size: size, painter: _LinePainter(widget.points, widget.color, _active, widget.seriesName)),
        );
      },
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<ChartPoint> points;
  final Color color;
  final int? active;
  final String seriesName;
  _LinePainter(this.points, this.color, this.active, this.seriesName);

  @override
  void paint(Canvas canvas, Size size) {
    final plot = _plotRect(size);
    final scale = _niceScale(points.fold<double>(0, (m, p) => math.max(m, p.value ?? 0)));
    final n = points.length;
    final xs = [for (var i = 0; i < n; i++) n > 1 ? plot.left + plot.width * i / (n - 1) : plot.center.dx];
    double yOf(double v) => plot.bottom - v / scale.max * plot.height;

    _paintFrame(canvas, plot, scale.ticks, scale.max, [for (final p in points) p.label], xs);

    if (active != null) {
      canvas.drawLine(
        Offset(xs[active!], plot.top),
        Offset(xs[active!], plot.bottom),
        Paint()
          ..color = _gridColor
          ..strokeWidth = 1,
      );
    }

    // Split into runs of consecutive logged days (`connectNulls={false}`).
    final runs = <List<Offset>>[];
    var cur = <Offset>[];
    for (var i = 0; i < n; i++) {
      final v = points[i].value;
      if (v == null) {
        if (cur.isNotEmpty) runs.add(cur);
        cur = <Offset>[];
      } else {
        cur.add(Offset(xs[i], yOf(v)));
      }
    }
    if (cur.isNotEmpty) runs.add(cur);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final run in runs) {
      if (run.length > 1) canvas.drawPath(_monotonePath(run), stroke);
    }
    for (final run in runs) {
      for (final p in run) {
        canvas.drawCircle(p, 3, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          3,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }

    if (active != null && points[active!].value != null) {
      final v = points[active!].value!;
      _paintTooltip(canvas, size, Offset(xs[active!], yOf(v)), points[active!].label, '$seriesName : ${_fmtTick(v)}', color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.points != points || old.color != color || old.active != active;
}

/// d3's `curveMonotoneX`, which Recharts' `type="monotone"` uses.
Path _monotonePath(List<Offset> pts) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  final n = pts.length;
  if (n == 2) return path..lineTo(pts.last.dx, pts.last.dy);

  double sign(double x) => x < 0 ? -1 : 1;
  final slopes = <double>[
    for (var i = 0; i < n - 1; i++) (pts[i + 1].dy - pts[i].dy) / (pts[i + 1].dx - pts[i].dx),
  ];
  final t = List<double>.filled(n, 0);
  for (var i = 1; i < n - 1; i++) {
    final h0 = pts[i].dx - pts[i - 1].dx;
    final h1 = pts[i + 1].dx - pts[i].dx;
    final s0 = slopes[i - 1];
    final s1 = slopes[i];
    final p = (s0 * h1 + s1 * h0) / (h0 + h1);
    final m = math.min(math.min(s0.abs(), s1.abs()), 0.5 * p.abs());
    t[i] = (sign(s0) + sign(s1)) * m;
    if (s0 == 0 || s1 == 0) t[i] = 0;
  }
  t[0] = (3 * slopes.first - t[1]) / 2;
  t[n - 1] = (3 * slopes.last - t[n - 2]) / 2;

  for (var i = 0; i < n - 1; i++) {
    final dx = (pts[i + 1].dx - pts[i].dx) / 3;
    path.cubicTo(
      pts[i].dx + dx,
      pts[i].dy + dx * t[i],
      pts[i + 1].dx - dx,
      pts[i + 1].dy - dx * t[i + 1],
      pts[i + 1].dx,
      pts[i + 1].dy,
    );
  }
  return path;
}

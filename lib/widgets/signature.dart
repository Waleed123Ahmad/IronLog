import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../logic/units.dart';
import '../models.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

/// A number with last time's value drawn as a large outlined "ghost" behind it.
class GhostNumber extends StatelessWidget {
  const GhostNumber({super.key, required this.value, this.ghost, this.logged = false, this.size = 22});
  final String value;

  /// Last time's value. Shown large behind [value] while they match; once
  /// today's number changes it slides to the corner, so the two never overlap.
  final String? ghost;
  final bool logged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final g = ghost;
    final hasGhost = g != null && g.isNotEmpty;
    final same = hasGhost && g == value;
    final now = double.tryParse(value), before = hasGhost ? double.tryParse(g) : null;
    final beating = !same && now != null && before != null && now > before;
    final stroke = logged
        ? Palette.limeGhost
        : beating
            ? Palette.mint
            : Palette.ghost;
    const dur = Duration(milliseconds: 220);
    const curve = Curves.easeOutCubic;
    return Stack(
      alignment: Alignment.center,
      children: [
        if (hasGhost)
          AnimatedScale(
            duration: dur,
            curve: curve,
            scale: same ? 1 : 0.5,
            alignment: Alignment(isRtl ? -1.9 : 1.9, -1.1),
            child: FittedBox(child: Text(g, style: ghostStyle(size * 1.75, stroke))),
          ),
        FittedBox(child: Text(value, style: display(size))),
      ],
    );
  }
}

/// Progress drawn as a barbell plate: dark rim, lime progress ring, centre hole.
class PlateRing extends StatelessWidget {
  const PlateRing({super.key, required this.progress, this.size = 112, this.label});
  final double progress;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _PlatePainter(progress.clamp(0, 1), label)),
      );
}

class _PlatePainter extends CustomPainter {
  _PlatePainter(this.progress, this.label);
  final double progress;
  final String? label;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = Palette.field);
    final ringR = r * 0.79;
    final stroke = r * 0.18;
    canvas.drawCircle(c, ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = Palette.line);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: ringR),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = Palette.lime,
      );
    }
    canvas.drawCircle(c, r * 0.5, Paint()..color = Palette.card);
    canvas.drawCircle(c, r * 0.18, Paint()..color = Palette.bg);
    if (label != null && size.shortestSide >= 80) {
      final tp = TextPainter(
        text: TextSpan(text: label, style: mono(size.shortestSide * 0.085)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - r * 0.42 - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) => old.progress != progress || old.label != label;
}

/// Lime segments, one per set (filled = logged).
class SegmentBar extends StatelessWidget {
  const SegmentBar({super.key, required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: 3,
                margin: EdgeInsetsDirectional.only(end: i == total - 1 ? 0 : 3),
                color: i < done ? Palette.lime : Palette.line,
              ),
            ),
        ],
      );
}

/// Upper-case mono label.
class MonoLabel extends StatelessWidget {
  const MonoLabel(this.text, {super.key, this.color, this.size = 10});
  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(upper(text), style: mono(size, color: color));
}

/// One point on a [TickChart].
class TickPoint {
  final DateTime date;
  final double value;
  const TickPoint(this.date, this.value);
}

/// Ruler-style chart: each session is a vertical lime tick standing on a
/// measured baseline; the latest one is mint. Tap or drag to read values.
class TickChart extends StatefulWidget {
  const TickChart({super.key, required this.points, required this.format, this.height = 200});
  final List<TickPoint> points;
  final String Function(double) format;
  final double height;

  @override
  State<TickChart> createState() => _TickChartState();
}

class _TickChartState extends State<TickChart> {
  int? _selected;

  void _pick(Offset local, double width) {
    final n = widget.points.length;
    if (n == 0) return;
    final i = ((local.dx / width) * n).floor().clamp(0, n - 1);
    setState(() => _selected = i);
  }

  @override
  Widget build(BuildContext context) {
    final pts = widget.points;
    final sel = _selected != null && _selected! < pts.length ? pts[_selected!] : (pts.isEmpty ? null : pts.last);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sel != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(widget.format(sel.value), style: display(30)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: MonoLabel(DateFormat('d MMM yy').format(sel.date)),
              ),
            ],
          ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) => GestureDetector(
            onTapDown: (d) => _pick(d.localPosition, c.maxWidth),
            onHorizontalDragUpdate: (d) => _pick(d.localPosition, c.maxWidth),
            child: SizedBox(
              width: c.maxWidth,
              height: widget.height,
              child: CustomPaint(painter: _TickPainter(pts, _selected)),
            ),
          ),
        ),
        if (pts.length >= 2)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MonoLabel(DateFormat('d MMM').format(pts.first.date)),
                MonoLabel(DateFormat('d MMM').format(pts.last.date)),
              ],
            ),
          ),
      ],
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.points, this.selected);
  final List<TickPoint> points;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    const base = 10.0;
    final h = size.height - base;
    final w = size.width;
    final n = points.length;
    final line = Paint()
      ..color = Palette.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, h + 2), Offset(w, h + 2), line);
    // Measurement ticks along the baseline (knurling).
    final minor = Paint()
      ..color = Palette.ghost
      ..strokeWidth = 1;
    for (var i = 0; i <= 40; i++) {
      final x = w * i / 40;
      canvas.drawLine(Offset(x, h + 2), Offset(x, h + (i % 5 == 0 ? 10 : 6)), minor);
    }
    if (n == 0) return;
    final values = points.map((p) => p.value);
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;
    final slot = w / n;
    final stroke = (slot * 0.45).clamp(2.0, 8.0);
    for (var i = 0; i < n; i++) {
      final x = slot * (i + 0.5);
      // Keep a visible minimum so the lowest session still shows a tick.
      final t = 0.18 + 0.82 * (points[i].value - lo) / span;
      final top = h - (h - 4) * t;
      final isSel = selected == i;
      final isLast = i == n - 1;
      canvas.drawLine(
        Offset(x, h - 2),
        Offset(x, top),
        Paint()
          ..color = isSel ? Palette.ink : (isLast ? Palette.mint : Palette.lime)
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.points != points || old.selected != selected;
}

/// Small ruler-tick sparkline for cards (no interaction, no labels).
class TickSpark extends StatelessWidget {
  const TickSpark({super.key, required this.values, this.height = 56});
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _TickPainter([for (final v in values) TickPoint(DateTime(2000), v)], null),
        ),
      );
}

/// Formats a weight for a chart axis/readout in the user's unit.
String Function(double) weightFormatter(Unit u) => (kg) => fmtWeight(kg, u);

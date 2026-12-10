// The dashboard's two charts, painted by hand: this month's money against
// last month's, and today's check-ins against a usual day. Today is the solid
// brand colour; the comparison is dashed grey, so the two differ by more than
// colour. Touching the plot reads out that day or hour.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/dashboard/dashboard_models.dart';
import 'package:logfitness_flutter/domain/format/money.dart';

class MonthMoneyChart extends StatelessWidget {
  const MonthMoneyChart({required this.data, super.key});

  final DashboardToday data;

  @override
  Widget build(BuildContext context) {
    final List<MonthDay> month = data.month;
    final bool compare = data.comparesMonth;
    return _Plot(
      labels: <String>[for (final MonthDay d in month) '${d.day}'],
      solid: <double?>[for (final MonthDay d in month) d.thisPaisa?.toDouble()],
      dashed: compare
          ? <double?>[for (final MonthDay d in month) d.lastPaisa?.toDouble()]
          : null,
      solidName: 'This month',
      dashedName: 'Last month',
      axisLabel: (double paisa) =>
          NumberFormat.compact(locale: 'en_IN').format(paisa / 100),
      readout: (int i) => <String>[
        'Day ${month[i].day}',
        if (month[i].thisPaisa != null)
          'this month ${formatMoney(month[i].thisPaisa!)}',
        if (compare && month[i].lastPaisa != null)
          'last month ${formatMoney(month[i].lastPaisa!)}',
      ].join(' · '),
    );
  }
}

class HoursChart extends StatelessWidget {
  const HoursChart({required this.data, required this.weekday, super.key});

  final DashboardToday data;
  final String weekday;

  @override
  Widget build(BuildContext context) {
    final List<HourPoint> points = data.hourPoints;
    final bool compare = data.usualDay != null;
    return _Plot(
      bars: true,
      labels: <String>[for (final HourPoint p in points) hourLabel(p.hour)],
      solid: <double?>[for (final HourPoint p in points) p.today.toDouble()],
      dashed: compare
          ? <double?>[for (final HourPoint p in points) p.usual]
          : null,
      solidName: 'Today',
      dashedName: 'Usual $weekday',
      axisLabel: (double v) => v.round().toString(),
      readout: (int i) =>
          '${hourLabel(points[i].hour)} · today ${points[i].today}'
          '${compare ? ' · usual ${points[i].usual}' : ''}',
    );
  }
}

class _Plot extends StatefulWidget {
  const _Plot({
    required this.labels,
    required this.solid,
    required this.solidName,
    required this.dashedName,
    required this.axisLabel,
    required this.readout,
    this.dashed,
    this.bars = false,
  });

  final List<String> labels;
  final List<double?> solid;
  final List<double?>? dashed;
  final String solidName;
  final String dashedName;
  final String Function(double value) axisLabel;
  final String Function(int index) readout;

  /// Draw [solid] as bars rather than a line.
  final bool bars;

  @override
  State<_Plot> createState() => _PlotState();
}

class _PlotState extends State<_Plot> {
  int? _at;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final TextStyle small = theme.textTheme.labelSmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    // The data may have shrunk under a held finger (a refresh, a branch).
    final int? at = _at != null && _at! < widget.labels.length ? _at : null;

    Widget key(String name, {required bool dashed}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CustomPaint(
          size: const Size(14, 10),
          painter: _KeyPainter(
            color: dashed ? scheme.onSurfaceVariant : scheme.primary,
            dashed: dashed,
            bar: !dashed && widget.bars,
          ),
        ),
        const SizedBox(width: Brand.spaceXs),
        Text(name, style: small),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            void touch(Offset p) {
              final double step =
                  (box.maxWidth - _PlotPainter.gutter) / widget.labels.length;
              final int i = ((p.dx - _PlotPainter.gutter) / step).floor();
              setState(() => _at = i.clamp(0, widget.labels.length - 1));
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (TapDownDetails d) => touch(d.localPosition),
              onHorizontalDragUpdate: (DragUpdateDetails d) =>
                  touch(d.localPosition),
              child: CustomPaint(
                size: Size(box.maxWidth, 120),
                painter: _PlotPainter(
                  plot: widget,
                  at: at,
                  solid: scheme.primary,
                  dashed: scheme.onSurfaceVariant,
                  grid: scheme.outlineVariant,
                  text: small,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: Brand.spaceXs),
        // One line: the key, or what is under the finger.
        if (at != null)
          Text(widget.readout(at), style: small)
        else
          Wrap(
            spacing: Brand.spaceMd,
            children: <Widget>[
              key(widget.solidName, dashed: false),
              if (widget.dashed != null) key(widget.dashedName, dashed: true),
            ],
          ),
      ],
    );
  }
}

void _dashedPath(Canvas canvas, Path path, Paint paint) {
  for (final metric in path.computeMetrics()) {
    for (double d = 0; d < metric.length; d += 9) {
      canvas.drawPath(metric.extractPath(d, d + 5), paint);
    }
  }
}

Paint _stroke(Color color) => Paint()
  ..color = color
  ..strokeWidth = 2
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round;

class _PlotPainter extends CustomPainter {
  _PlotPainter({
    required this.plot,
    required this.at,
    required this.solid,
    required this.dashed,
    required this.grid,
    required this.text,
  });

  static const double gutter = 36;

  final _Plot plot;
  final int? at;
  final Color solid;
  final Color dashed;
  final Color grid;
  final TextStyle text;

  @override
  void paint(Canvas canvas, Size size) {
    final int n = plot.labels.length;
    if (n == 0) return;
    final List<double> values = <double>[
      ...plot.solid.nonNulls,
      ...?plot.dashed?.nonNulls,
    ];
    // Zero is always on the axis; a net refund can put a total below it.
    final double low = values.fold(0, math.min);
    final double high = math.max(values.fold(0, math.max), low + 1);
    final double bottom = size.height - 16;
    const double top = 6;
    double y(double v) => bottom - (v - low) / (high - low) * (bottom - top);
    final double step = (size.width - gutter) / n;
    double x(int i) => gutter + step * (i + 0.5);

    void label(String s, Offset Function(Size size) where) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: s, style: text),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      painter.paint(canvas, where(painter.size));
      painter.dispose();
    }

    final Paint line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final double v in <double>{low, 0, high}) {
      canvas.drawLine(Offset(gutter, y(v)), Offset(size.width, y(v)), line);
      label(plot.axisLabel(v), (Size s) => Offset(0, y(v) - s.height / 2));
    }
    for (final int i in <int>{0, (n - 1) ~/ 2, n - 1}) {
      label(
        plot.labels[i],
        (Size s) => Offset(
          (x(i) - s.width / 2).clamp(gutter, size.width - s.width),
          bottom + 2,
        ),
      );
    }
    if (at != null) {
      canvas.drawLine(Offset(x(at!), top), Offset(x(at!), bottom), line);
    }

    Path path(List<double?> series) {
      final Path path = Path();
      bool drawing = false;
      for (int i = 0; i < series.length; i++) {
        final double? v = series[i];
        if (v == null) {
          drawing = false;
        } else if (drawing) {
          path.lineTo(x(i), y(v));
        } else {
          path.moveTo(x(i), y(v));
          drawing = true;
        }
      }
      return path;
    }

    final Paint fill = Paint()..color = solid;
    if (plot.bars) {
      final double width = math.max(2, math.min(18, step - 2));
      for (int i = 0; i < n; i++) {
        final double v = plot.solid[i] ?? 0;
        if (v <= 0) continue;
        canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            x(i) - width / 2,
            y(v),
            x(i) + width / 2,
            y(0),
            topLeft: const Radius.circular(4),
            topRight: const Radius.circular(4),
          ),
          fill,
        );
      }
    }
    if (plot.dashed != null) {
      _dashedPath(canvas, path(plot.dashed!), _stroke(dashed));
    }
    if (!plot.bars) {
      canvas.drawPath(path(plot.solid), _stroke(solid));
      // The last point, which on the 1st of a month is the only one.
      final int last = plot.solid.lastIndexWhere((double? v) => v != null);
      if (last >= 0) {
        canvas.drawCircle(Offset(x(last), y(plot.solid[last]!)), 4, fill);
      }
    }
  }

  @override
  bool shouldRepaint(_PlotPainter old) =>
      old.at != at || old.plot != plot || old.solid != solid;
}

class _KeyPainter extends CustomPainter {
  const _KeyPainter({
    required this.color,
    required this.dashed,
    required this.bar,
  });

  final Color color;
  final bool dashed;
  final bool bar;

  @override
  void paint(Canvas canvas, Size size) {
    if (bar) {
      canvas.drawRect(
        Rect.fromLTWH(3, 0, 8, size.height),
        Paint()..color = color,
      );
      return;
    }
    final Path path = Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, size.height / 2);
    if (dashed) {
      _dashedPath(canvas, path, _stroke(color));
    } else {
      canvas.drawPath(path, _stroke(color));
    }
  }

  @override
  bool shouldRepaint(_KeyPainter old) => old.color != color;
}

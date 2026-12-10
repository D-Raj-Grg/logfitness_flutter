// The report charts: small custom painters and bars, no chart package. Every
// chart is also readable as numbers -- a tap names one point, and "Show the
// numbers" lists them all.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:logfitness_flutter/app/brand.dart';
import 'package:logfitness_flutter/data/reports/report_models.dart';
import 'package:logfitness_flutter/features/reports/report_math.dart';

/// The two series colours, orange then blue: checked for colour-blind
/// separation and contrast on both surfaces.
List<Color> seriesColors(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const <Color>[Color(0xFFD95E17), Color(0xFF3987E5)]
    : const <Color>[Brand.seed, Color(0xFF2A78D6)];

const List<FontFeature> tabularFigures = <FontFeature>[
  FontFeature.tabularFigures(),
];

/// Rupees, short, for an axis: 1.2L, 45K.
String compactRupees(num paisa) {
  final double rupees = paisa / 100;
  final double size = rupees.abs();
  if (size >= 1e7) return '${oneDecimal(rupees / 1e7)}Cr';
  if (size >= 1e5) return '${oneDecimal(rupees / 1e5)}L';
  if (size >= 1e3) return '${oneDecimal(rupees / 1e3)}K';
  return oneDecimal(rupees);
}

typedef ChartPoint = ({String tick, String title, List<num> values});

enum ChartStyle { bars, lines }

/// One or two series over time on one axis.
class SeriesChart extends StatefulWidget {
  const SeriesChart({
    required this.points,
    required this.series,
    required this.format,
    this.axisFormat,
    this.style = ChartStyle.bars,
    this.fadeLast = false,
    super.key,
  });

  final List<ChartPoint> points;

  /// The series names, in the order of each point's values.
  final List<String> series;
  final String Function(num value) format;
  final String Function(num value)? axisFormat;
  final ChartStyle style;

  /// Draws the last point faded: it is still running.
  final bool fadeLast;

  @override
  State<SeriesChart> createState() => _SeriesChartState();
}

class _SeriesChartState extends State<SeriesChart> {
  static const double _height = 160;
  static const double _axisWidth = 40;

  int? _selected;
  bool _numbers = false;

  String _line(ChartPoint point) => <String>[
    for (int i = 0; i < widget.series.length; i++)
      widget.series.length == 1
          ? widget.format(point.values[i])
          : '${widget.series[i]} ${widget.format(point.values[i])}',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<Color> colors = seriesColors(context);
    final List<ChartPoint> points = widget.points;
    if (points.isEmpty) return const SizedBox.shrink();
    final int index = math.min(
      _selected ?? points.length - 1,
      points.length - 1,
    );
    final ChartPoint shown = points[index];
    final TextStyle muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    void select(double dx, double width) {
      final double plot = width - _axisWidth;
      if (plot <= 0) return;
      setState(
        () => _selected = ((dx - _axisWidth) / plot * points.length)
            .floor()
            .clamp(0, points.length - 1),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.series.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: Brand.spaceXs),
            child: Wrap(
              spacing: Brand.spaceMd,
              children: <Widget>[
                for (int i = 0; i < widget.series.length; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(width: 10, height: 10, color: colors[i]),
                      const SizedBox(width: Brand.spaceXs),
                      Text(widget.series[i], style: muted),
                    ],
                  ),
              ],
            ),
          ),
        Text(
          '${shown.title}: ${_line(shown)}',
          key: const ValueKey<String>('chart-readout'),
          style: theme.textTheme.labelLarge?.copyWith(
            fontFeatures: tabularFigures,
          ),
        ),
        const SizedBox(height: Brand.spaceSm),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) => Semantics(
            label: 'Chart. ${shown.title}: ${_line(shown)}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => select(d.localPosition.dx, box.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  select(d.localPosition.dx, box.maxWidth),
              child: CustomPaint(
                size: Size(box.maxWidth, _height),
                painter: _SeriesPainter(
                  points: points,
                  seriesCount: widget.series.length,
                  colors: colors,
                  style: widget.style,
                  fadeLast: widget.fadeLast,
                  selected: _selected,
                  axisFormat: widget.axisFormat ?? widget.format,
                  label: muted,
                  grid: theme.colorScheme.outlineVariant,
                  highlight: theme.colorScheme.onSurface.withValues(
                    alpha: 0.06,
                  ),
                  axisWidth: _axisWidth,
                  textScaler: MediaQuery.textScalerOf(context),
                ),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _numbers = !_numbers),
          child: Text(_numbers ? 'Hide the numbers' : 'Show the numbers'),
        ),
        if (_numbers)
          for (final ChartPoint point in points)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: Text(point.title, style: muted)),
                  const SizedBox(width: Brand.spaceSm),
                  Flexible(
                    child: Text(
                      _line(point),
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFeatures: tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _SeriesPainter extends CustomPainter {
  _SeriesPainter({
    required this.points,
    required this.seriesCount,
    required this.colors,
    required this.style,
    required this.fadeLast,
    required this.selected,
    required this.axisFormat,
    required this.label,
    required this.grid,
    required this.highlight,
    required this.axisWidth,
    required this.textScaler,
  });

  final List<ChartPoint> points;
  final int seriesCount;
  final List<Color> colors;
  final ChartStyle style;
  final bool fadeLast;
  final int? selected;
  final String Function(num value) axisFormat;
  final TextStyle label;
  final Color grid;
  final Color highlight;
  final double axisWidth;
  final TextScaler textScaler;

  TextPainter _text(String text) => TextPainter(
    text: TextSpan(text: text, style: label.copyWith(fontSize: 10)),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    num top = 0;
    num bottom = 0;
    for (final ChartPoint p in points) {
      for (final num v in p.values) {
        top = math.max(top, v);
        bottom = math.min(bottom, v);
      }
    }
    if (top == bottom) top = bottom + 1;
    final double plotHeight = size.height - 16;
    final double slot = (size.width - axisWidth) / points.length;
    double y(num v) => plotHeight - (v - bottom) / (top - bottom) * plotHeight;

    // Recessive grid: the top, the bottom and zero.
    final Paint line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final num v in <num>{top, 0, bottom}) {
      canvas.drawLine(Offset(axisWidth, y(v)), Offset(size.width, y(v)), line);
      final TextPainter text = _text(axisFormat(v));
      text.paint(
        canvas,
        Offset(0, (y(v) - text.height / 2).clamp(0, plotHeight - text.height)),
      );
    }

    if (selected case final int i when i < points.length) {
      canvas.drawRect(
        Rect.fromLTWH(axisWidth + slot * i, 0, slot, plotHeight),
        Paint()..color = highlight,
      );
    }

    if (style == ChartStyle.bars) {
      // 2 px of surface between neighbours, bars never thicker than 24.
      final double width = math.max(
        1,
        math.min(24, (slot * 0.8 - 2 * (seriesCount - 1)) / seriesCount),
      );
      final double group = width * seriesCount + 2 * (seriesCount - 1);
      for (int i = 0; i < points.length; i++) {
        final double start = axisWidth + slot * i + (slot - group) / 2;
        final bool faded = fadeLast && i == points.length - 1;
        for (int s = 0; s < seriesCount; s++) {
          final num v = points[i].values[s];
          if (v == 0) continue;
          final double x = start + s * (width + 2);
          final Radius r = Radius.circular(math.min(4, width / 2));
          final Rect rect = Rect.fromLTRB(
            x,
            math.min(y(v), y(0)),
            x + width,
            math.max(y(v), y(0)),
          );
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              rect,
              topLeft: v > 0 ? r : Radius.zero,
              topRight: v > 0 ? r : Radius.zero,
              bottomLeft: v < 0 ? r : Radius.zero,
              bottomRight: v < 0 ? r : Radius.zero,
            ),
            Paint()..color = colors[s].withValues(alpha: faded ? 0.35 : 1),
          );
        }
      }
    } else {
      for (int s = 0; s < seriesCount; s++) {
        final List<Offset> dots = <Offset>[
          for (int i = 0; i < points.length; i++)
            Offset(axisWidth + slot * (i + 0.5), y(points[i].values[s])),
        ];
        final Paint stroke = Paint()
          ..color = colors[s]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(Path()..addPolygon(dots, false), stroke);
        // A line from one point to nothing draws nothing: mark it.
        for (int i = 0; i < dots.length; i++) {
          if (dots.length == 1 || i == selected) {
            canvas.drawCircle(dots[i], 4, Paint()..color = colors[s]);
          }
        }
      }
    }

    // As many axis labels as fit, always including the last.
    final double widest = _text(points.last.tick).width + 8;
    final int every = math.max(1, (widest / slot).ceil());
    for (int i = points.length - 1; i >= 0; i -= every) {
      final TextPainter text = _text(points[i].tick);
      final double x = (axisWidth + slot * (i + 0.5) - text.width / 2).clamp(
        0,
        math.max(0, size.width - text.width),
      );
      text.paint(canvas, Offset(x, plotHeight + 4));
    }
  }

  @override
  bool shouldRepaint(_SeriesPainter old) =>
      old.points != points ||
      old.selected != selected ||
      old.colors != colors ||
      old.label != label;
}

/// Ranked horizontal bars with the value written beside each.
class BarList extends StatelessWidget {
  const BarList({
    required this.items,
    this.empty = 'Nothing to show.',
    super.key,
  });

  final List<BarItem> items;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (items.isEmpty) return Text(empty, style: muted);
    final num max = items.fold<num>(
      1,
      (num a, BarItem b) => math.max(a, b.value),
    );

    return Column(
      children: <Widget>[
        for (final BarItem item in items)
          Padding(
            padding: const EdgeInsets.only(
              bottom: Brand.spaceSm + Brand.spaceXs,
            ),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.label,
                          style: theme.textTheme.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Brand.spaceSm),
                      Text(
                        item.display,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Brand.spaceXs),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: item.value <= 0
                          ? 0
                          : math.max(item.value / max, 0.02).toDouble(),
                      minHeight: 8,
                      color: seriesColors(context).first,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                  if (item.hint != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(item.hint!, style: muted),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

const List<String> _days = <String>[
  'Sun',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
];

String hourLabel(int hour) =>
    '${hour % 12 == 0 ? 12 : hour % 12}${hour < 12 ? 'a' : 'p'}';

/// Check-ins by weekday and hour, one hue, light to dark. Hours run down the
/// side and days across, so it fits a phone without scrolling sideways. Every
/// cell carries its count.
class VisitHeatmap extends StatelessWidget {
  const VisitHeatmap({required this.cells, super.key});

  final List<HeatCell> cells;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (cells.isEmpty) {
      return Text('No check-ins in this period.', style: muted);
    }

    final Map<(int, int), int> visits = <(int, int), int>{
      for (final HeatCell c in cells) (c.dow, c.hour): c.visits,
    };
    final int first = cells.map((c) => c.hour).reduce(math.min);
    final int last = cells.map((c) => c.hour).reduce(math.max);
    HeatCell busiest = cells.first;
    for (final HeatCell c in cells) {
      if (c.visits > busiest.visits) busiest = c;
    }
    final Color hue = seriesColors(context).first;
    final Color surface = theme.colorScheme.surface;

    Widget row(String label, List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: <Widget>[
          SizedBox(width: 32, child: Text(label, style: muted)),
          for (final Widget child in children)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: child,
              ),
            ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        row('', <Widget>[
          for (final String day in _days)
            Text(day, style: muted, textAlign: TextAlign.center),
        ]),
        for (int hour = first; hour <= last; hour++)
          row(hourLabel(hour), <Widget>[
            for (int dow = 0; dow < 7; dow++)
              () {
                final int count = visits[(dow, hour)] ?? 0;
                final Color fill = count == 0
                    ? theme.colorScheme.surfaceContainerHighest
                    : Color.lerp(
                        surface,
                        hue,
                        0.2 + 0.8 * count / busiest.visits,
                      )!;
                final Color ink =
                    ThemeData.estimateBrightnessForColor(fill) ==
                        Brightness.dark
                    ? Colors.white
                    : Colors.black87;
                return Semantics(
                  label: '${_days[dow]} ${hourLabel(hour)}: $count check-ins',
                  excludeSemantics: true,
                  child: Container(
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: count == 0
                        ? null
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$count',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: ink,
                                fontFeatures: tabularFigures,
                              ),
                            ),
                          ),
                  ),
                );
              }(),
          ]),
        const SizedBox(height: Brand.spaceXs),
        Text(
          'Darker is busier. Busiest: ${_days[busiest.dow]} '
          '${hourLabel(busiest.hour)} (${busiest.visits} check-ins).',
          style: muted,
        ),
      ],
    );
  }
}

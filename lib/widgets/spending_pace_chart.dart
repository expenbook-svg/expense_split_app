import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../models/expense.dart';
import '../theme/veloce_theme.dart';
import 'glass_card.dart';

/// Interactive stock-style cumulative spending pace chart driven by real expenses.
class SpendingPaceCard extends StatefulWidget {
  const SpendingPaceCard({
    super.key,
    required this.expenses,
    required this.monthlyCap,
    required this.currencySymbol,
    this.title = 'Spending Pace',
    this.strings,
  });

  final List<Expense> expenses;
  final double monthlyCap;
  final String currencySymbol;
  final String title;
  final AppStrings? strings;

  @override
  State<SpendingPaceCard> createState() => _SpendingPaceCardState();
}

class _SpendingPaceCardState extends State<SpendingPaceCard> {
  int _windowDays = 14; // 7, 14, 30
  int? _scrubIndex;

  List<({DateTime day, double daily, double cumulative})> _buildSeries() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: _windowDays - 1));

    final dailyTotals = List<double>.filled(_windowDays, 0.0);
    for (final e in widget.expenses) {
      final d = DateTime(e.date.year, e.date.month, e.date.day);
      final idx = d.difference(start).inDays;
      if (idx >= 0 && idx < _windowDays) {
        dailyTotals[idx] += e.amount;
      }
    }

    double running = 0.0;
    return List.generate(_windowDays, (i) {
      running += dailyTotals[i];
      return (
        day: start.add(Duration(days: i)),
        daily: dailyTotals[i],
        cumulative: running,
      );
    });
  }

  String _shortDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}';
  }

  void _updateScrub(Offset localPos, double width, int count) {
    if (count <= 1 || width <= 0) return;
    final clamped = localPos.dx.clamp(0.0, width);
    final idx = ((clamped / width) * (count - 1)).round().clamp(0, count - 1);
    if (_scrubIndex != idx) {
      setState(() => _scrubIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    final sym = widget.currencySymbol;
    final series = _buildSeries();
    final activeIdx = (_scrubIndex ?? (series.length - 1)).clamp(0, series.length - 1);
    final activePoint = series[activeIdx];

    final windowBudget = widget.monthlyCap * (_windowDays / 30.0);
    final totalInWindow = series.last.cumulative;
    final isOverPace = windowBudget > 0 && totalInWindow > windowBudget;
    final lineColor = isOverPace
        ? VeloceColors.coral
        : (palette.isDark ? VeloceColors.electricMint : VeloceColors.lightPrimary);

    final pacePct = windowBudget > 0
        ? ((totalInWindow / windowBudget) * 100).round()
        : 0;

    final strings = widget.strings ?? AppStrings.of('en');
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top header: title + pace pill + timeframe selector
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.title,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: lineColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isOverPace ? strings.highPace : strings.onTrack,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: lineColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: palette.surfaceHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [7, 14, 30].map((days) {
                    final selected = _windowDays == days;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _windowDays = days;
                        _scrubIndex = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? VeloceColors.electricMint
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${days}D',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? VeloceColors.onPrimaryContainer
                                : palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatCurrency(activePoint.cumulative, symbol: sym),
                style: VeloceTheme.tabularNumber.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: palette.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _scrubIndex != null
                      ? '${_shortDate(activePoint.day)} · +${formatCurrency(activePoint.daily, symbol: sym)}'
                      : strings.ofWindowTarget(_windowDays, pacePct),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _scrubIndex != null
                        ? lineColor
                        : palette.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Interactive stock-style chart
          LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) =>
                    _updateScrub(d.localPosition, constraints.maxWidth, series.length),
                onHorizontalDragStart: (d) =>
                    _updateScrub(d.localPosition, constraints.maxWidth, series.length),
                onHorizontalDragUpdate: (d) =>
                    _updateScrub(d.localPosition, constraints.maxWidth, series.length),
                onHorizontalDragEnd: (_) => setState(() => _scrubIndex = null),
                onTapUp: (_) => setState(() => _scrubIndex = null),
                child: SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _StockPacePainter(
                      values: series.map((e) => e.cumulative).toList(),
                      targetLine: windowBudget,
                      activeIndex: activeIdx,
                      isScrubbing: _scrubIndex != null,
                      lineColor: lineColor,
                      gridColor: palette.outlineVariant.withValues(alpha: 0.3),
                      targetColor: palette.outline.withValues(alpha: 0.55),
                      surfaceColor: palette.surface,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),

          // X-axis date labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _shortDate(series.first.day),
                style: TextStyle(fontSize: 11, color: palette.onSurfaceVariant),
              ),
              Text(
                _shortDate(series[series.length ~/ 2].day),
                style: TextStyle(fontSize: 11, color: palette.onSurfaceVariant),
              ),
              Text(
                strings.todayLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StockPacePainter extends CustomPainter {
  _StockPacePainter({
    required this.values,
    required this.targetLine,
    required this.activeIndex,
    required this.isScrubbing,
    required this.lineColor,
    required this.gridColor,
    required this.targetColor,
    required this.surfaceColor,
  });

  final List<double> values;
  final double targetLine;
  final int activeIndex;
  final bool isScrubbing;
  final Color lineColor;
  final Color gridColor;
  final Color targetColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const topPad = 10.0;
    const bottomPad = 6.0;
    final chartHeight = size.height - topPad - bottomPad;
    final maxData = values.reduce(math.max);
    final maxY = math.max(maxData * 1.15, math.max(targetLine * 1.05, 10.0));

    double yFor(double v) =>
        topPad + chartHeight - ((v / maxY).clamp(0.0, 1.0) * chartHeight);

    // Subtle horizontal grid lines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + (chartHeight / 3) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Dashed target / ideal cap reference line
    if (targetLine > 0) {
      final targetY = yFor(targetLine);
      final dashPaint = Paint()
        ..color = targetColor
        ..strokeWidth = 1.2;
      const dashWidth = 5.0;
      const dashSpace = 4.0;
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, targetY),
          Offset(math.min(x + dashWidth, size.width), targetY),
          dashPaint,
        );
        x += dashWidth + dashSpace;
      }
    }

    final count = values.length;
    final stepX = count > 1 ? size.width / (count - 1) : size.width;
    final points = List<Offset>.generate(
      count,
      (i) => Offset(i * stepX, yFor(values[i])),
    );

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Area gradient fill under the curve
    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Crisp stock line
    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    // Crosshair + glowing dot on active/scrubbed point
    final activePt = points[activeIndex.clamp(0, points.length - 1)];
    if (isScrubbing) {
      final crosshairPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.45)
        ..strokeWidth = 1.2;
      canvas.drawLine(
        Offset(activePt.dx, topPad),
        Offset(activePt.dx, size.height),
        crosshairPaint,
      );
    }

    canvas.drawCircle(
      activePt,
      7.5,
      Paint()..color = lineColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      activePt,
      4.5,
      Paint()..color = lineColor,
    );
    canvas.drawCircle(
      activePt,
      2.0,
      Paint()..color = surfaceColor,
    );
  }

  @override
  bool shouldRepaint(covariant _StockPacePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.targetLine != targetLine ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.isScrubbing != isScrubbing ||
        oldDelegate.lineColor != lineColor;
  }
}

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/expense.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import 'category_budgets_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _selectedPeriod = 1; // 0: Week, 1: Month, 2: Quarter, 3: Year

  List<Expense> _expensesForPeriod(List<Expense> all) {
    final now = DateTime.now();
    final days = switch (_selectedPeriod) {
      0 => 7,
      1 => 30,
      2 => 90,
      _ => 365,
    };
    final cutoff = now.subtract(Duration(days: days));
    return all.where((e) => e.date.isAfter(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sym = widget.appState.currencySymbol;
    final strings = widget.appState.strings;
    final periods = strings.periods;
    final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;
    final filtered = _expensesForPeriod(widget.appState.expenses);
    final total = filtered.fold<double>(0.0, (sum, e) => sum + e.myShare);

    // Group by category
    final Map<ExpenseCategory, double> byCat = {};
    for (final e in filtered) {
      byCat[e.category] = (byCat[e.category] ?? 0.0) + e.myShare;
    }
    final breakdown = byCat.entries
        .map(
          (entry) => (
            strings.categoryLabel(entry.key),
            total > 0 ? (entry.value / total).clamp(0.0, 1.0) : 0.0,
            entry.key.color,
          ),
        )
        .toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.appState.strings.analyticsTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: VelocePalette.of(context).onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: VeloceColors.electricMint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${filtered.length} tx',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: VelocePalette.of(context).primaryText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Period selector tabs
        GlassCard(
          padding: const EdgeInsets.all(4),
          borderRadius: 999,
          backgroundColor: VelocePalette.of(context).surfaceLow,
          child: Row(
            children: List.generate(periods.length, (i) {
              final selected = i == _selectedPeriod;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedPeriod = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: selected
                          ? VeloceColors.electricMint
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Text(
                        periods[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? VeloceColors.onPrimaryContainer
                              : VelocePalette.of(context).onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),

        // Total Spent Circular Donut Card
        GlassCard(
          padding: const EdgeInsets.all(18),
          borderRadius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.appState.strings.totalSpentLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocePalette.of(context).onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatCurrency(total, symbol: sym),
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: VelocePalette.of(context).onSurface,
                        ),
                      ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CategoryBudgetsScreen(appState: widget.appState),
                      ),
                    ),
                    icon: const Icon(Icons.pie_chart_outline_rounded, size: 16),
                    label: Text(strings.budgetsShort),
                    style: TextButton.styleFrom(
                      foregroundColor: VelocePalette.of(context).primaryText,
                      backgroundColor: VelocePalette.of(context).surfaceHigh,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: SizedBox(
                  width: 196,
                  height: 196,
                  child: CustomPaint(
                    painter: _DonutChartPainter(
                      segments: breakdown
                          .map((e) => (value: e.$2, color: e.$3))
                          .toList(),
                      trackColor: VelocePalette.of(context).surfaceHighest,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            strings.totalSpentLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: VelocePalette.of(context).onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatCurrency(total, symbol: sym),
                            style: VeloceTheme.tabularNumber.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: VelocePalette.of(context).onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (breakdown.isEmpty)
                Center(
                  child: Text(
                    strings.addExpensesBreakdown,
                    style: TextStyle(
                      fontSize: 13,
                      color: VelocePalette.of(context).onSurfaceVariant,
                    ),
                  ),
                )
              else
                ...breakdown.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item.$1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: VelocePalette.of(context).onSurface,
                              ),
                            ),
                            Text(
                              '${(item.$2 * 100).round()}%',
                              style: VeloceTheme.tabularNumber.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: VelocePalette.of(context)
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: item.$2,
                            minHeight: 7,
                            backgroundColor:
                                VelocePalette.of(context).surfaceHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(item.$3),
                          ),
                        ),
                      ],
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

class _DonutChartPainter extends CustomPainter {
  const _DonutChartPainter({
    required this.segments,
    required this.trackColor,
  });

  final List<({double value, Color color})> segments;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 18.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (segments.isEmpty) return;

    const gapRadians = 0.06;
    var startAngle = -math.pi / 2;

    for (final segment in segments) {
      final sweep = segments.length == 1
          ? 2 * math.pi
          : (segment.value * 2 * math.pi) - gapRadians;
      if (sweep <= 0) continue;
      final paint = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += segment.value * 2 * math.pi;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.segments != segments || oldDelegate.trackColor != trackColor;
}

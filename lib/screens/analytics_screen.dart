import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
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

  static const _periods = ['Week', 'Month', 'Quarter', 'Year'];

  static const _periodTotals = [462.10, 1842.50, 5310.00, 21480.00];

  static const _breakdown = [
    ('Food', 0.38, VeloceColors.electricMint),
    ('Travel', 0.24, Color(0xFF70B5FF)),
    ('Subs', 0.16, VeloceColors.amberGold),
    ('Shopping', 0.22, VeloceColors.coral),
  ];

  static const _recurring = [
    ('Netflix 4K', 'Renews in 2 days', 22.99, Icons.movie_rounded),
    ('iCloud+ 2TB', 'Renews in 5 days', 9.99, Icons.cloud_rounded),
    ('Equinox Digital', 'Renews in 9 days', 39.99, Icons.fitness_center_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final total = _periodTotals[_selectedPeriod];
    final sym = widget.appState.currencySymbol;
    final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Analytics & Cash-Flow',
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
                '+\$1,120 net',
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
            children: List.generate(_periods.length, (i) {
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
                        _periods[i],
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

        // Total Spent & Category Breakdown Card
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
                        'Total Spent',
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
                    icon: Icon(Icons.pie_chart_outline_rounded, size: 16),
                    label: Text('Budgets'),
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
                      segments: _breakdown
                          .map((e) => (value: e.$2, color: e.$3))
                          .toList(),
                      trackColor: VelocePalette.of(context).surfaceHighest,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total Spent',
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
              ..._breakdown.map(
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
                              color: VelocePalette.of(context).onSurfaceVariant,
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
                          backgroundColor: VelocePalette.of(context).surfaceHighest,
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
        const SizedBox(height: 20),

        // Smart Insights
        Text(
          'Smart Insights',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: VelocePalette.of(context).onSurface,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 124,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _InsightCard(
                icon: Icons.trending_down_rounded,
                badge: '-18%',
                accent: VelocePalette.of(context).primaryText,
                title: 'Dining out is 18% lower than last week',
                subtitle: 'Saved ~\$46.20 so far',
              ),
              SizedBox(width: 10),
              _InsightCard(
                icon: Icons.trending_up_rounded,
                badge: '+24%',
                accent: VeloceColors.coral,
                title: 'Rideshare spend spiked on Tuesday',
                subtitle: '+\$38.00 above weekly avg',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Recurring Bills
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recurring Bills',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            Text(
              '${sym}148.90/mo',
              style: VeloceTheme.tabularNumber.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._recurring.map(
          (bill) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 16,
              backgroundColor: VelocePalette.of(context).surfaceLow,
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: VelocePalette.of(context).surfaceHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(bill.$4, color: VelocePalette.of(context).primaryText),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bill.$1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: VelocePalette.of(context).onSurface,
                          ),
                        ),
                        Text(
                          bill.$2,
                          style: TextStyle(
                            fontSize: 12,
                            color: VelocePalette.of(context).onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatCurrency(bill.$3, symbol: sym),
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: VelocePalette.of(context).onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.icon,
    required this.badge,
    required this.accent,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String badge;
  final Color accent;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      backgroundColor: VelocePalette.of(context).surfaceLow,
      child: SizedBox(
        width: 220,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: 6),
                Text(
                  badge,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: VelocePalette.of(context).onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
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

    const gapRadians = 0.06;
    var startAngle = -math.pi / 2;

    for (final segment in segments) {
      final sweep = (segment.value * 2 * math.pi) - gapRadians;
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
      oldDelegate.segments != segments;
}

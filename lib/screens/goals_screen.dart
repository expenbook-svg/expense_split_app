import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  bool _joinedWeekendChallenge = false;

  final List<_SavingsBucket> _buckets = [
    _SavingsBucket('Emergency Fund', 8500, 10000, Icons.shield_rounded, true),
    _SavingsBucket('Tokyo Trip', 2840, 4000, Icons.flight_rounded, true),
    _SavingsBucket('New Laptop', 1450, 2200, Icons.laptop_mac_rounded, false),
    _SavingsBucket('Home Studio', 620, 1500, Icons.headphones_rounded, true),
  ];

  double get _totalSaved =>
      _buckets.fold(0.0, (sum, b) => sum + b.savedAmount);

  void _topUpBucket(int index) {
    setState(() {
      final b = _buckets[index];
      _buckets[index] = _SavingsBucket(
        b.title,
        (b.savedAmount + 50).clamp(0, b.targetAmount),
        b.targetAmount,
        b.icon,
        b.autoSave,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Added \$50 to ${_buckets[index].title}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sym = widget.appState.currencySymbol;
    final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Goals & Challenges',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: VelocePalette.of(context).onSurface,
                    ),
                  ),
                  Text(
                    'Total saved: ${formatCurrency(_totalSaved, symbol: sym)}',
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 13,
                      color: VelocePalette.of(context).primaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 14-Day Streak Card
        GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: VeloceColors.amberGold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: VeloceColors.amberGold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '14-Day Under-Budget Streak',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: VelocePalette.of(context).onSurface,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '7 more days to Gold Saver',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocePalette.of(context).onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '14/21',
                style: VeloceTheme.tabularNumber.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: VeloceColors.amberGold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Savings Buckets
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Savings Buckets',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: VelocePalette.of(context).onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${_buckets.length} active · Tap +\$50',
              style: TextStyle(
                fontSize: 12,
                color: VelocePalette.of(context).onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _buckets.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, index) {
            final bucket = _buckets[index];
            final progress =
                (bucket.savedAmount / bucket.targetAmount).clamp(0.0, 1.0);
            return GlassCard(
              onTap: () => _topUpBucket(index),
              padding: const EdgeInsets.all(14),
              borderRadius: 18,
              backgroundColor: VelocePalette.of(context).surfaceLow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        bucket.icon,
                        size: 20,
                        color: VelocePalette.of(context).primaryText,
                      ),
                      Text(
                        bucket.autoSave ? 'Auto-Save' : 'Manual',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: VelocePalette.of(context).primaryText,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bucket.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: VelocePalette.of(context).onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$sym${bucket.savedAmount.toStringAsFixed(0)} / $sym${(bucket.targetAmount / 1000).toStringAsFixed(1)}k',
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 12,
                          color: VelocePalette.of(context).onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: VelocePalette.of(context).surfaceHighest,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        VeloceColors.electricMint,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 20),

        // Monthly Challenges
        Text(
          'Monthly Challenges',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: VelocePalette.of(context).onSurface,
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          backgroundColor: VelocePalette.of(context).surfaceLow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'No-Spend Weekend',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: VelocePalette.of(context).onSurface,
                    ),
                  ),
                  Text(
                    '+150 pts',
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: VeloceColors.amberGold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Starts Friday 6:00 PM · 412 members joined',
                style: TextStyle(
                  fontSize: 12,
                  color: VelocePalette.of(context).onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => setState(
                    () => _joinedWeekendChallenge = !_joinedWeekendChallenge,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _joinedWeekendChallenge
                        ? VelocePalette.of(context).surfaceHigh
                        : VeloceColors.electricMint,
                    foregroundColor: _joinedWeekendChallenge
                        ? VelocePalette.of(context).primaryText
                        : VeloceColors.onPrimaryContainer,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _joinedWeekendChallenge ? 'Joined ✓' : 'Join Challenge',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          backgroundColor: VelocePalette.of(context).surfaceLow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.coffee_rounded,
                        size: 18,
                        color: VelocePalette.of(context).primaryText,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Coffee Budget Cap',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: VelocePalette.of(context).onSurface,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '+100 pts',
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: VeloceColors.amberGold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${sym}24.50 / ${sym}40.00 used',
                style: VeloceTheme.tabularNumber.copyWith(
                  fontSize: 12,
                  color: VelocePalette.of(context).onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: 24.5 / 40.0,
                  minHeight: 6,
                  backgroundColor: VelocePalette.of(context).surfaceHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    VeloceColors.electricMint,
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

class _SavingsBucket {
  const _SavingsBucket(
    this.title,
    this.savedAmount,
    this.targetAmount,
    this.icon,
    this.autoSave,
  );

  final String title;
  final double savedAmount;
  final double targetAmount;
  final IconData icon;
  final bool autoSave;
}

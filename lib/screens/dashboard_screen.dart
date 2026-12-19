import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import 'activity_screen.dart';
import 'add_expense_sheet.dart';
import 'ai_coach_screen.dart';
import 'category_budgets_screen.dart';
import 'notifications_screen.dart';
import 'profile_settings_screen.dart';
import 'split_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.appState,
    required this.onNavigateToTab,
  });

  final AppState appState;
  final ValueChanged<int> onNavigateToTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTrendIndex = 3; // Dec 4 default

  static const _trendDays = [
    ('1', '\$210', '\$240', 0.25, 0.30),
    ('2', '\$420', '\$495', 0.45, 0.52),
    ('3', '\$690', '\$810', 0.68, 0.78),
    ('4', '\$980', '\$1,115', 0.85, 0.96),
    ('15', '\$1,380', '\$1,590', 0.72, 0.86),
    ('30', '\$1,842', '\$2,095', 0.62, 0.76),
  ];

  void _openAllTransactions(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('All Transactions')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListenableBuilder(
                  listenable: widget.appState,
                  builder: (_, _) => ActivityScreen(appState: widget.appState),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openSplitBills(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Split Bills & Groups')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListenableBuilder(
                  listenable: widget.appState,
                  builder: (_, _) => SplitScreen(appState: widget.appState),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final recent = appState.expenses.take(3).toList();
    final remaining = appState.remainingBalance;
    final spentRatio = appState.spentRatio;
    final trend = _trendDays[_selectedTrendIndex];

    final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;

    final palette = VelocePalette.of(context);
    final sym = appState.currencySymbol;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
      children: [
        // Top Header (Drawer, Avatar -> Profile & Settings, Health Score, Theme Toggle, Notifications)
        Row(
          children: [
            IconButton(
              tooltip: 'Quick Actions Drawer',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu_rounded, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: palette.surfaceHigh,
                foregroundColor: palette.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ProfileSettingsScreen(appState: appState),
                ),
              ),
              borderRadius: BorderRadius.circular(999),
              child: CircleAvatar(
                radius: 22,
                backgroundColor: palette.surfaceHigh,
                child: Text(
                  appState.userInitials,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.primaryText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good morning,',
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    appState.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: palette.surfaceHigh,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: VeloceColors.electricMint.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 14,
                    color: palette.primaryText,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '84/100',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: palette.primaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: appState.isDarkMode
                  ? 'Switch to Light Theme'
                  : 'Switch to Dark Theme',
              onPressed: appState.toggleThemeMode,
              icon: Icon(
                appState.isDarkMode
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                size: 20,
              ),
              style: IconButton.styleFrom(
                backgroundColor: palette.surfaceHigh,
                foregroundColor: palette.onSurface,
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              ),
              icon: const Badge(
                label: Text('3'),
                backgroundColor: VeloceColors.coral,
                child: Icon(Icons.notifications_outlined, size: 20),
              ),
              style: IconButton.styleFrom(
                backgroundColor: palette.surfaceHigh,
                foregroundColor: palette.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Safe-to-Spend Hero Card (exact Stitch structure)
        GlassCard(
          padding: const EdgeInsets.all(20),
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
                        'Safe-to-Spend',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        'Daily Budget',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${appState.daysLeftInMonth} days left',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatCurrency(appState.dailySafeToSpend, symbol: sym),
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: palette.primaryText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'left today',
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (1 - spentRatio).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: palette.surfaceHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    spentRatio > 0.85
                        ? VeloceColors.coral
                        : VeloceColors.electricMint,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MetricColumn(
                    label: 'Remaining Balance',
                    value: formatCurrency(remaining, symbol: sym),
                    valueColor: palette.onSurface,
                  ),
                  _MetricColumn(
                    label: 'Monthly Cap',
                    value: formatCurrency(appState.monthlyCap, symbol: sym),
                    valueColor: palette.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Spending Pace Card (Stitch Dashboard)
        GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 20,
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
                        'Spending Pace',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        '12% under last month',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const _LegendDot(color: VeloceColors.electricMint, label: 'Dec'),
                      const SizedBox(width: 10),
                      _LegendDot(
                        color: palette.outline,
                        label: 'Nov',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Dec ${trend.$1}: ${trend.$2} vs ${trend.$3}',
                style: VeloceTheme.tabularNumber.copyWith(
                  fontSize: 12,
                  color: palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(_trendDays.length, (i) {
                  final d = _trendDays[i];
                  final selected = i == _selectedTrendIndex;
                  return InkWell(
                    onTap: () => setState(() => _selectedTrendIndex = i),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                width: 8,
                                height: 42 * d.$4,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? VeloceColors.electricMint
                                      : VeloceColors.electricMint
                                          .withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 3),
                              Container(
                                width: 8,
                                height: 42 * d.$5,
                                decoration: BoxDecoration(
                                  color: palette.surfaceHighest,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            d.$1,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? palette.primaryText
                                  : palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Quick Actions Row (exact Stitch labels: Scan Receipt, Split Bill, Add Expense, AI Insights)
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.document_scanner_rounded,
                label: 'Scan Receipt',
                accent: const Color(0xFF70B5FF),
                onTap: () => showAddExpenseSheet(
                  context,
                  appState,
                  initialMode: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.group_add_rounded,
                label: 'Split Bill',
                accent: VeloceColors.amberGold,
                onTap: () => _openSplitBills(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_rounded,
                label: 'Add Expense',
                accent: VeloceColors.electricMint,
                onTap: () => showAddExpenseSheet(context, appState),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.auto_awesome_rounded,
                label: 'AI Insights',
                accent: VeloceColors.coral,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AiCoachScreen(appState: appState),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Category Budgets shortcut
        GlassCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CategoryBudgetsScreen(appState: appState),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          borderRadius: 16,
          backgroundColor: VeloceColors.surfaceLow,
          child: Row(
            children: [
              Icon(
                Icons.pie_chart_outline_rounded,
                color: palette.primaryText,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Category Budgets',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
              ),
              Text(
                'Dining 92%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.secondaryText,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Recent Activity Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
            TextButton(
              onPressed: () => _openAllTransactions(context),
              child: Text(
                'See all',
                style: TextStyle(color: palette.primaryText),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          GlassCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No expenses yet. Tap + to get started.',
                  style: TextStyle(color: palette.onSurfaceVariant),
                ),
              ),
            ),
          )
        else
          ...recent.map(
            (expense) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ExpenseTile(
                expense: expense,
                currencySymbol: sym,
                onTap: () => _openAllTransactions(context),
              ),
            ),
          ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: palette.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: VeloceTheme.tabularNumber.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      borderRadius: 16,
      backgroundColor: palette.surfaceLow,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: palette.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/managed_dialog.dart';
import '../widgets/spending_pace_chart.dart';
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
  void _openAllTransactions(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(widget.appState.strings.allTransactions)),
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
          appBar: AppBar(title: Text(widget.appState.strings.splitBillsTitle)),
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

  void _showHealthBreakdown(BuildContext context) {
    final appState = widget.appState;
    final palette = VelocePalette.of(context);
    final items = appState.healthScoreBreakdown;
    showVeloceDialog<void>(
      context: context,
      builder: (context) => VeloceDialog(
        icon: Icons.verified_rounded,
        title: 'Health Score · ${appState.healthScore}/100',
        subtitle: 'Calculated from your setup & spending habits',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: items
              .map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.done
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 18,
                        color: item.done
                            ? palette.primaryText
                            : palette.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: palette.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        '${item.points}/${item.maxPoints}',
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: item.done
                              ? palette.primaryText
                              : palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
        confirmLabel: 'Done',
        onConfirm: () => Navigator.of(context).pop(),
      ),
    );
  }

  void _showCurrencySheet(BuildContext context) {
    final appState = widget.appState;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VelocePalette.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final palette = VelocePalette.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Select Currency',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                ...AppStrings.currencies.map((c) {
                  final selected = appState.currencySymbol == c.symbol;
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: selected
                        ? VeloceColors.electricMint.withValues(alpha: 0.14)
                        : null,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: palette.surfaceHigh,
                      child: Text(
                        c.symbol,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.primaryText,
                        ),
                      ),
                    ),
                    title: Text(
                      '${c.code} (${c.symbol})',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      c.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    trailing: selected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: palette.primaryText,
                          )
                        : null,
                    onTap: () {
                      appState.updateCurrencySymbol(c.symbol);
                      Navigator.of(context).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageSheet(BuildContext context) {
    final appState = widget.appState;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VelocePalette.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final palette = VelocePalette.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Select Language',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                ...AppStrings.languages.map((l) {
                  final selected = appState.languageCode == l.code;
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: selected
                        ? VeloceColors.electricMint.withValues(alpha: 0.14)
                        : null,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: palette.surfaceHigh,
                      child: Text(
                        l.shortLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.primaryText,
                        ),
                      ),
                    ),
                    title: Text(
                      l.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                    trailing: selected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: palette.primaryText,
                          )
                        : null,
                    onTap: () {
                      appState.updateLanguageCode(l.code);
                      Navigator.of(context).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final recent = appState.expenses.take(3).toList();
    final remaining = appState.remainingBalance;
    final spentRatio = appState.spentRatio;

    final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;

    final palette = VelocePalette.of(context);
    final sym = appState.currencySymbol;
    final strings = appState.strings;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
      children: [
        // Top Header (Avatar -> Profile & Settings, Health Score, Theme Toggle, Notifications)
        Row(
          children: [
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
                child: appState.avatarUrl.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          appState.avatarUrl,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  palette.primaryText,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (_, _, _) => Text(
                            appState.userInitials,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: palette.primaryText,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        appState.userInitials,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.primaryText,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () => _showHealthBreakdown(context),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                      '${appState.healthScore}/100',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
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
                  builder: (_) => NotificationsScreen(appState: appState),
                ),
              ),
              icon: Badge.count(
                count: appState.unreadNotificationsCount,
                isLabelVisible: appState.unreadNotificationsCount > 0,
                backgroundColor: VeloceColors.coral,
                child: const Icon(Icons.notifications_outlined, size: 20),
              ),
              style: IconButton.styleFrom(
                backgroundColor: palette.surfaceHigh,
                foregroundColor: palette.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Full-width greeting & user name (never cramped by action buttons)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.greeting,
              style: TextStyle(
                fontSize: 13,
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              appState.userName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: palette.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Quick Currency & Language Switcher Bar
        Row(
          children: [
            Expanded(
              child: _LocaleChipButton(
                icon: Icons.currency_exchange_rounded,
                label: '${AppStrings.currencyCodeFor(sym)} ($sym)',
                onTap: () => _showCurrencySheet(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _LocaleChipButton(
                icon: Icons.translate_rounded,
                label:
                    'Lang: ${AppStrings.languageShortFor(appState.languageCode)}',
                onTap: () => _showLanguageSheet(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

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
                        strings.safeToSpend,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        strings.dailyBudget,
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
                      strings.daysLeft(appState.daysLeftInMonth),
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
                    strings.leftToday,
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
                    label: strings.remainingBalance,
                    value: formatCurrency(remaining, symbol: sym),
                    valueColor: palette.onSurface,
                  ),
                  _MetricColumn(
                    label: strings.monthlyCap,
                    value: formatCurrency(appState.monthlyCap, symbol: sym),
                    valueColor: palette.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Spending Pace Stock-Style Chart (driven by real expenses)
        SpendingPaceCard(
          expenses: appState.expenses,
          monthlyCap: appState.monthlyCap,
          currencySymbol: sym,
          title: strings.spendingPace,
          strings: strings,
        ),
        const SizedBox(height: 14),

        // Quick Actions Row (exact Stitch labels: Scan Receipt, Split Bill, Add Expense, AI Insights)
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.document_scanner_rounded,
                label: strings.scanReceipt,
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
                label: strings.splitBill,
                accent: VeloceColors.amberGold,
                onTap: () => _openSplitBills(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_rounded,
                label: strings.addExpense,
                accent: VeloceColors.electricMint,
                onTap: () => showAddExpenseSheet(context, appState),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.auto_awesome_rounded,
                label: strings.aiInsights,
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
          backgroundColor: palette.surfaceLow,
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
                  strings.categoryBudgets,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
              ),
              Text(
                strings.viewLimits,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.primaryText,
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
              strings.recentActivity,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
            TextButton(
              onPressed: () => _openAllTransactions(context),
              child: Text(
                strings.viewAll,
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
                  strings.noExpensesYet,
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
                categoryLabel: strings.categoryLabel(expense.category),
                onTap: () => _openAllTransactions(context),
              ),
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

class _LocaleChipButton extends StatelessWidget {
  const _LocaleChipButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderRadius: 14,
      backgroundColor: palette.surfaceLow,
      child: Row(
        children: [
          Icon(icon, size: 16, color: palette.primaryText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
          ),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: palette.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

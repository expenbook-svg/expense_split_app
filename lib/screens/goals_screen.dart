import 'package:material_ui/material_ui.dart';
import '../models/expense.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/managed_dialog.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  bool _showGuide = false;

  double get _totalSaved =>
      widget.appState.goals.fold(0.0, (sum, b) => sum + b.savedAmount);

  Future<void> _addBucketDialog() async {
    final nameController = TextEditingController();
    final targetController = TextEditingController(text: '1000');
    final result = await showVeloceDialog<({String name, double target})>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [nameController, targetController],
        builder: (context) => VeloceDialog(
          icon: Icons.savings_rounded,
          title: 'New Savings Goal',
          subtitle: 'Set a target for what you are saving toward',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Goal name (e.g. Emergency Fund, Trip)',
                  prefixIcon: Icon(Icons.flag_outlined, size: 18),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  prefixText: '${widget.appState.currencySymbol} ',
                  labelText: 'Target Amount',
                ),
              ),
            ],
          ),
          cancelLabel: 'Cancel',
          confirmLabel: 'Create',
          onConfirm: () {
            final name = nameController.text.trim();
            final target = double.tryParse(targetController.text.trim()) ?? 1000;
            Navigator.of(context).pop((name: name, target: target));
          },
        ),
      ),
    );
    if (result != null && result.name.isNotEmpty) {
      widget.appState.addGoal(result.name, result.target);
    }
  }

  Future<void> _openGoalActionDialog(SavingsGoal bucket) async {
    final sym = widget.appState.currencySymbol;
    final remainingToGoal =
        (bucket.targetAmount - bucket.savedAmount).clamp(0.0, bucket.targetAmount);
    final budgetLeft = widget.appState.remainingBalance;
    final amountController = TextEditingController(
      text: remainingToGoal > 0
          ? (remainingToGoal < 100 ? remainingToGoal.toStringAsFixed(0) : '100')
          : '50',
    );
    bool isWithdraw = false;

    final delta = await showVeloceDialog<double>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [amountController],
        builder: (context) => StatefulBuilder(
          builder: (context, setModalState) {
            final palette = VelocePalette.of(context);
            return VeloceDialog(
              icon: isWithdraw
                  ? Icons.remove_circle_outline_rounded
                  : Icons.savings_rounded,
              title: bucket.title,
              subtitle:
                  '${formatCurrency(bucket.savedAmount, symbol: sym)} saved of ${formatCurrency(bucket.targetAmount, symbol: sym)}',
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Add Savings'),
                          selected: !isWithdraw,
                          onSelected: (_) =>
                              setModalState(() => isWithdraw = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Withdraw'),
                          selected: isWithdraw,
                          onSelected: (_) =>
                              setModalState(() => isWithdraw = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      prefixText: '$sym ',
                      labelText: isWithdraw ? 'Withdraw Amount' : 'Deposit Amount',
                      helperText: isWithdraw
                          ? 'Available in goal: ${formatCurrency(bucket.savedAmount, symbol: sym)}'
                          : 'Log money set aside in your bank, cash, or UPI jar',
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final preset in [50, 100, 500, 1000])
                        ActionChip(
                          label: Text('+$sym$preset'),
                          onPressed: () {
                            amountController.text = '$preset';
                          },
                        ),
                      if (!isWithdraw && budgetLeft >= 10)
                        ActionChip(
                          avatar: Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: palette.primaryText,
                          ),
                          label: Text(
                            '10% Budget (${formatCurrency(budgetLeft * 0.1, symbol: sym)})',
                          ),
                          onPressed: () {
                            amountController.text =
                                (budgetLeft * 0.1).toStringAsFixed(0);
                          },
                        ),
                    ],
                  ),
                ],
              ),
              cancelLabel: 'Cancel',
              confirmLabel: isWithdraw ? 'Withdraw' : 'Save Deposit',
              onConfirm: () {
                final raw = double.tryParse(amountController.text.trim()) ?? 0;
                if (raw <= 0) {
                  Navigator.of(context).pop();
                  return;
                }
                Navigator.of(context).pop(isWithdraw ? -raw : raw);
              },
            );
          },
        ),
      ),
    );

    if (delta != null && delta != 0 && mounted) {
      widget.appState.topUpGoal(bucket.id, delta);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            delta > 0
                ? 'Saved ${formatCurrency(delta, symbol: sym)} to ${bucket.title}'
                : 'Withdrew ${formatCurrency(delta.abs(), symbol: sym)} from ${bucket.title}',
          ),
        ),
      );
    }
  }

  int _noSpendDaysLast7() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final spendDays = widget.appState.expenses
        .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
        .toSet();
    int count = 0;
    for (int i = 0; i < 7; i++) {
      final day = today.subtract(Duration(days: i));
      if (!spendDays.contains(day)) count++;
    }
    return count;
  }

  double _foodAndDiningSpend() {
    final now = DateTime.now();
    return widget.appState.expenses
        .where((e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            (e.category == ExpenseCategory.food ||
                e.category == ExpenseCategory.dining))
        .fold(0.0, (sum, e) => sum + e.myShare);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final palette = VelocePalette.of(context);
        final buckets = widget.appState.goals;
        final sym = widget.appState.currencySymbol;
        final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;
        final monthlyCap = widget.appState.monthlyCap;
        final totalSpent = widget.appState.totalSpent;
        final remainingBudget = widget.appState.remainingBalance;
        final noSpendDays = _noSpendDaysLast7();
        final foodSpend = _foodAndDiningSpend();
        final foodCap = monthlyCap > 0 ? monthlyCap * 0.25 : 500.0;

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
                        widget.appState.strings.goalsTitle,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        '${widget.appState.strings.totalSaved}: ${formatCurrency(_totalSaved, symbol: sym)}',
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 13,
                          color: palette.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'How saving works',
                  onPressed: () => setState(() => _showGuide = !_showGuide),
                  icon: Icon(
                    _showGuide ? Icons.info_rounded : Icons.info_outline_rounded,
                    color: palette.primaryText,
                  ),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: _addBucketDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(widget.appState.strings.newGoal),
                  style: FilledButton.styleFrom(
                    backgroundColor: VeloceColors.electricMint,
                    foregroundColor: VeloceColors.onPrimaryContainer,
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
            ),
            if (_showGuide) ...[
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                backgroundColor: palette.surfaceLow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline_rounded,
                            size: 18, color: palette.primaryText),
                        const SizedBox(width: 8),
                        Text(
                          'How Saving & Challenges Work',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '1. Create a Goal for something real (Trip, Emergency Fund, Gadget).\n'
                      '2. Whenever you set money aside in your bank, cash, or UPI jar — or stay under your monthly cap — tap a goal to log your deposit (or withdraw).\n'
                      '3. Challenges below track your real expenses and monthly cap automatically.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (remainingBudget > 0 && buckets.isNotEmpty) ...[
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                backgroundColor: palette.surfaceLow,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: palette.surfaceHigh,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 20,
                        color: palette.primaryText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${formatCurrency(remainingBudget, symbol: sym)} unspent this month',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                          Text(
                            'Tap any goal below to sweep part of your surplus into savings.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Savings Buckets
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.appState.strings.savingsBuckets,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: palette.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  buckets.isEmpty
                      ? widget.appState.strings.activeBuckets(0)
                      : '${widget.appState.strings.activeBuckets(buckets.length)} · Tap to deposit',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (buckets.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 18,
                backgroundColor: palette.surfaceLow,
                child: Column(
                  children: [
                    Icon(
                      Icons.savings_outlined,
                      size: 36,
                      color: palette.primaryText,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.appState.strings.noGoalsYet,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.appState.strings.noGoalsSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: buckets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.08,
                ),
                itemBuilder: (context, index) {
                  final bucket = buckets[index];
                  final progress =
                      (bucket.savedAmount / bucket.targetAmount).clamp(0.0, 1.0);
                  final pct = (progress * 100).round();
                  final isDone = bucket.savedAmount >= bucket.targetAmount;
                  return GlassCard(
                    onTap: () => _openGoalActionDialog(bucket),
                    padding: const EdgeInsets.all(14),
                    borderRadius: 18,
                    backgroundColor: palette.surfaceLow,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(
                              isDone
                                  ? Icons.check_circle_rounded
                                  : Icons.savings_rounded,
                              size: 20,
                              color: palette.primaryText,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: palette.surfaceHigh,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isDone ? 'Reached!' : '$pct%',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: palette.primaryText,
                                ),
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
                                color: palette.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$sym${bucket.savedAmount.toStringAsFixed(0)} / $sym${bucket.targetAmount.toStringAsFixed(0)}',
                              style: VeloceTheme.tabularNumber.copyWith(
                                fontSize: 12,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: palette.surfaceHighest,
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

            const SizedBox(height: 22),
            Text(
              'Auto-Tracked Challenges',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: palette.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Updated live from your expenses & monthly cap',
              style: TextStyle(
                fontSize: 12,
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            _ChallengeCard(
              icon: Icons.shield_outlined,
              title: 'Monthly Cap Guard',
              subtitle: totalSpent <= monthlyCap
                  ? 'On track · ${formatCurrency(remainingBudget, symbol: sym)} left under cap'
                  : 'Over cap by ${formatCurrency(totalSpent - monthlyCap, symbol: sym)}',
              progress: monthlyCap <= 0
                  ? 0
                  : (1.0 - (totalSpent / monthlyCap)).clamp(0.0, 1.0),
              badge: totalSpent <= monthlyCap ? 'On Track' : 'Over',
              completed: totalSpent <= monthlyCap && monthlyCap > 0,
            ),
            const SizedBox(height: 10),
            _ChallengeCard(
              icon: Icons.event_available_rounded,
              title: '3 No-Spend Days (This Week)',
              subtitle: '$noSpendDays of 7 days with zero expenses logged',
              progress: (noSpendDays / 3.0).clamp(0.0, 1.0),
              badge: '$noSpendDays / 3 days',
              completed: noSpendDays >= 3,
            ),
            const SizedBox(height: 10),
            _ChallengeCard(
              icon: Icons.local_cafe_outlined,
              title: 'Food & Dining Discipline',
              subtitle:
                  '${formatCurrency(foodSpend, symbol: sym)} of ${formatCurrency(foodCap, symbol: sym)} (25% cap)',
              progress: foodCap <= 0 ? 0 : (foodSpend / foodCap).clamp(0.0, 1.0),
              badge: foodSpend <= foodCap ? 'Healthy' : 'High',
              completed: foodSpend <= foodCap,
            ),
          ],
        );
      },
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.badge,
    required this.completed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double progress;
  final String badge;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      backgroundColor: palette.surfaceLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: palette.surfaceHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: palette.primaryText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.surfaceHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: completed
                        ? palette.primaryText
                        : palette.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: palette.surfaceHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                completed ? VeloceColors.electricMint : VeloceColors.amberGold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

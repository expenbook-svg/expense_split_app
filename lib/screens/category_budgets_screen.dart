import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

class CategoryBudgetsScreen extends StatefulWidget {
  const CategoryBudgetsScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<CategoryBudgetsScreen> createState() => _CategoryBudgetsScreenState();
}

class _CategoryBudgetsScreenState extends State<CategoryBudgetsScreen> {
  int _filter = 0; // 0: All, 1: Near Limit, 2: On Track

  final List<_CategoryBudgetItem> _budgets = [
    _CategoryBudgetItem('Dining Out', 460, 500, Icons.restaurant_rounded),
    _CategoryBudgetItem('Shopping', 328, 400, Icons.shopping_bag_rounded),
    _CategoryBudgetItem('Groceries', 348, 600, Icons.shopping_cart_rounded),
    _CategoryBudgetItem('Subscriptions', 149, 240, Icons.subscriptions_rounded),
  ];

  Future<void> _addBudgetDialog() async {
    final nameController = TextEditingController();
    final limitController = TextEditingController(text: '300');
    final added = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: VeloceColors.surface,
        title: Text('Add Budget Cap'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Category name'),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: limitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(prefixText: '\$ '),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: VeloceColors.electricMint,
              foregroundColor: VeloceColors.onPrimaryContainer,
            ),
            child: Text('Add'),
          ),
        ],
      ),
    );
    if (added == true && nameController.text.trim().isNotEmpty) {
      final limit = double.tryParse(limitController.text.trim()) ?? 300;
      setState(() {
        _budgets.add(
          _CategoryBudgetItem(
            nameController.text.trim(),
            0,
            limit,
            Icons.category_rounded,
          ),
        );
      });
    }
    nameController.dispose();
    limitController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _budgets.where((b) {
      final ratio = b.spent / b.limit;
      if (_filter == 1) return ratio >= 0.8;
      if (_filter == 2) return ratio < 0.8;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Category Budgets'),
        actions: [
          IconButton(
            onPressed: _addBudgetDialog,
            icon: Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(18),
                  borderRadius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Monthly Spend vs Limit',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: VelocePalette.of(context).onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '${widget.appState.daysLeftInMonth} days left',
                            style: TextStyle(
                              fontSize: 12,
                              color: VelocePalette.of(context).primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${formatCurrency(widget.appState.totalSpent, symbol: widget.appState.currencySymbol)} / ${formatCurrency(widget.appState.monthlyCap, symbol: widget.appState.currencySymbol)}',
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: VelocePalette.of(context).onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    _TabChip(
                      label: 'All',
                      selected: _filter == 0,
                      onTap: () => setState(() => _filter = 0),
                    ),
                    const SizedBox(width: 8),
                    _TabChip(
                      label: 'Near Limit',
                      selected: _filter == 1,
                      onTap: () => setState(() => _filter = 1),
                    ),
                    const SizedBox(width: 8),
                    _TabChip(
                      label: 'On Track',
                      selected: _filter == 2,
                      onTap: () => setState(() => _filter = 2),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                ...filtered.map((item) {
                  final ratio = (item.spent / item.limit).clamp(0.0, 1.0);
                  final nearLimit = ratio >= 0.8;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      borderRadius: 16,
                      backgroundColor: VelocePalette.of(context).surfaceLow,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                item.icon,
                                color: nearLimit
                                    ? VeloceColors.coral
                                    : VelocePalette.of(context).primaryText,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: VelocePalette.of(context).onSurface,
                                  ),
                                ),
                              ),
                              Text(
                                '${widget.appState.currencySymbol}${item.spent.toStringAsFixed(0)} / ${widget.appState.currencySymbol}${item.limit.toStringAsFixed(0)}',
                                style: VeloceTheme.tabularNumber.copyWith(
                                  fontSize: 13,
                                  color: VelocePalette.of(context).onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${(ratio * 100).round()}%',
                                style: VeloceTheme.tabularNumber.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: nearLimit
                                      ? VeloceColors.coral
                                      : VelocePalette.of(context).primaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              backgroundColor: VelocePalette.of(context).surfaceHighest,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                nearLimit
                                    ? VeloceColors.coral
                                    : VeloceColors.electricMint,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _addBudgetDialog,
                  icon: Icon(Icons.add_rounded),
                  label: Text('Add Budget Cap'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: VelocePalette.of(context).primaryText,
                    side: const BorderSide(color: VeloceColors.electricMint),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryBudgetItem {
  const _CategoryBudgetItem(this.name, this.spent, this.limit, this.icon);

  final String name;
  final double spent;
  final double limit;
  final IconData icon;
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      label: Text(label),
      selectedColor: VeloceColors.electricMint,
      backgroundColor: VelocePalette.of(context).surfaceHigh,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected
            ? VeloceColors.onPrimaryContainer
            : VelocePalette.of(context).onSurface,
      ),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    );
  }
}

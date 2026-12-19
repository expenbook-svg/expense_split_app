import 'package:material_ui/material_ui.dart';
import '../models/expense.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

class SmartSetupScreen extends StatefulWidget {
  const SmartSetupScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<SmartSetupScreen> createState() => _SmartSetupScreenState();
}

class _SmartSetupScreenState extends State<SmartSetupScreen> {
  final TextEditingController _budgetController =
      TextEditingController(text: '2400');

  String _currency = '\$';
  final Set<ExpenseCategory> _selectedCategories = {
    ExpenseCategory.food,
    ExpenseCategory.groceries,
    ExpenseCategory.dining,
  };

  static const _currencies = [
    ('USD \$', '\$', '2400', ['1500', '2400', '3500', '5000']),
    ('INR ₹', '₹', '45000', ['25000', '45000', '75000', '100000']),
    ('EUR €', '€', '2200', ['1500', '2200', '3000', '4500']),
  ];

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _selectCurrency(String symbol, String defaultVal) {
    setState(() {
      _currency = symbol;
      _budgetController.text = defaultVal;
    });
  }

  void _finish() {
    final cap = double.tryParse(_budgetController.text.trim()) ?? 2400.0;
    widget.appState.completeSmartSetup(
      monthlyCap: cap,
      currencySymbol: _currency,
      focusCategories: _selectedCategories,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCurr = _currencies.firstWhere(
      (c) => c.$2 == _currency,
      orElse: () => _currencies.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Smart Setup'),
        actions: [
          TextButton(
            onPressed: widget.appState.skipOnboarding,
            child: Text(
              'Skip',
              style: TextStyle(color: VelocePalette.of(context).onSurfaceVariant),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                // Step progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: 0.66,
                    minHeight: 6,
                    backgroundColor: VelocePalette.of(context).surfaceHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      VeloceColors.electricMint,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Tailor Your Budget',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Set your monthly spending cap and focus categories.',
                  style: TextStyle(
                    fontSize: 14,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),

                // Monthly Budget Card
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monthly Budget Cap',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: VelocePalette.of(context).onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: _currencies.map((curr) {
                          final selected = curr.$2 == _currency;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: selected,
                              onSelected: (_) =>
                                  _selectCurrency(curr.$2, curr.$3),
                              label: Text(curr.$1),
                              selectedColor: VeloceColors.electricMint,
                              backgroundColor: VelocePalette.of(context).surfaceHigh,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? VeloceColors.onPrimaryContainer
                                    : VelocePalette.of(context).onSurface,
                              ),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _budgetController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          prefixText: '$_currency ',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: activeCurr.$4.map((preset) {
                          return ActionChip(
                            onPressed: () =>
                                setState(() => _budgetController.text = preset),
                            label: Text('$_currency$preset'),
                            backgroundColor: VelocePalette.of(context).surfaceHigh,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Top Categories
                Text(
                  'Top Categories',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick the categories you track most often.',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ExpenseCategory.values.map((category) {
                    final selected = _selectedCategories.contains(category);
                    return FilterChip(
                      selected: selected,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedCategories.add(category);
                          } else if (_selectedCategories.length > 1) {
                            _selectedCategories.remove(category);
                          }
                        });
                      },
                      avatar: Icon(
                        category.icon,
                        size: 16,
                        color: selected
                            ? VeloceColors.onPrimaryContainer
                            : category.color,
                      ),
                      label: Text(category.label),
                      selectedColor: VeloceColors.electricMint,
                      backgroundColor: VelocePalette.of(context).surfaceHigh,
                      checkmarkColor: VeloceColors.onPrimaryContainer,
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
                  }).toList(),
                ),
                const SizedBox(height: 28),

                FilledButton.icon(
                  onPressed: _finish,
                  icon: Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text('Continue to Dashboard'),
                  iconAlignment: IconAlignment.end,
                  style: FilledButton.styleFrom(
                    backgroundColor: VeloceColors.electricMint,
                    foregroundColor: VeloceColors.onPrimaryContainer,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: const StadiumBorder(),
                    textStyle: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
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

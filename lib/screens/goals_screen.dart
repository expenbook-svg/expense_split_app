import 'package:material_ui/material_ui.dart';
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
  final List<_SavingsBucket> _buckets = [];

  double get _totalSaved =>
      _buckets.fold(0.0, (sum, b) => sum + b.savedAmount);

  Future<void> _addBucketDialog() async {
    final nameController = TextEditingController();
    final targetController = TextEditingController(text: '1000');
    final result = await showDialog<({String name, double target})>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [nameController, targetController],
        builder: (context) => AlertDialog(
          backgroundColor: VelocePalette.of(context).surface,
          title: const Text('New Savings Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration:
                    const InputDecoration(hintText: 'Goal name (e.g. Trip)'),
                autofocus: true,
              ),
              const SizedBox(height: 10),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final target =
                    double.tryParse(targetController.text.trim()) ?? 1000;
                Navigator.of(context).pop((name: name, target: target));
              },
              style: FilledButton.styleFrom(
                backgroundColor: VeloceColors.electricMint,
                foregroundColor: VeloceColors.onPrimaryContainer,
              ),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (result != null && result.name.isNotEmpty) {
      setState(() {
        _buckets.add(
          _SavingsBucket(
            result.name,
            0,
            result.target > 0 ? result.target : 1000,
            Icons.savings_rounded,
            false,
          ),
        );
      });
    }
  }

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
      SnackBar(
        content: Text(
          'Added ${widget.appState.currencySymbol}50 to ${_buckets[index].title}',
        ),
      ),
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
            FilledButton.icon(
              onPressed: _addBucketDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New Goal'),
              style: FilledButton.styleFrom(
                backgroundColor: VeloceColors.electricMint,
                foregroundColor: VeloceColors.onPrimaryContainer,
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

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
              _buckets.isEmpty
                  ? '0 active'
                  : '${_buckets.length} active · Tap +${sym}50',
              style: TextStyle(
                fontSize: 12,
                color: VelocePalette.of(context).onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_buckets.isEmpty)
          GlassCard(
            padding: const EdgeInsets.all(20),
            borderRadius: 18,
            backgroundColor: VelocePalette.of(context).surfaceLow,
            child: Column(
              children: [
                Icon(
                  Icons.savings_outlined,
                  size: 36,
                  color: VelocePalette.of(context).primaryText,
                ),
                const SizedBox(height: 8),
                Text(
                  'No savings goals yet',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tap New Goal to start tracking a savings target.',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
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
                          'Tap +${sym}50',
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
                          '$sym${bucket.savedAmount.toStringAsFixed(0)} / $sym${bucket.targetAmount.toStringAsFixed(0)}',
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
                        backgroundColor:
                            VelocePalette.of(context).surfaceHighest,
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

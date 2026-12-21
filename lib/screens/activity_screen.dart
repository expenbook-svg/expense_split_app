import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../models/expense.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/veloce_loader.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _query = '';
  ExpenseCategory? _selectedCategory;
  bool _splitOnly = false;

  List<Expense> get _filteredExpenses {
    return widget.appState.expenses.where((expense) {
      if (_splitOnly && !expense.isSplit) return false;
      if (_selectedCategory != null && expense.category != _selectedCategory) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final matchesTitle = expense.title.toLowerCase().contains(q);
        final matchesCategory = expense.category.label.toLowerCase().contains(q);
        if (!matchesTitle && !matchesCategory) return false;
      }
      return true;
    }).toList();
  }

  void _deleteWithUndo(Expense expense) {
    widget.appState.deleteExpense(expense.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${expense.title}"'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          textColor: VeloceColors.electricMint,
          onPressed: () => widget.appState.restoreExpense(expense),
        ),
      ),
    );
  }

  void _showExpenseDetail(BuildContext context, Expense expense) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: VelocePalette.of(context).surfaceLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: expense.category.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      expense.category.icon,
                      color: expense.category.color,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: VelocePalette.of(context).onSurface,
                          ),
                        ),
                        Text(
                          '${expense.category.label} · ${formatRelativeDate(expense.date)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: VelocePalette.of(context).onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatCurrency(
                      expense.amount,
                      symbol: widget.appState.currencySymbol,
                    ),
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: VelocePalette.of(context).onSurface,
                    ),
                  ),
                ],
              ),
              if (expense.isSplit) ...[
                const SizedBox(height: 16),
                GlassCard(
                  backgroundColor: VelocePalette.of(context).surface,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          expense.groupName.isNotEmpty
                              ? '${expense.groupName} · Split ${expense.totalParticipants} ways'
                              : 'Split ${expense.totalParticipants} ways',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: VelocePalette.of(context).primaryText,
                          ),
                        ),
                      ),
                      Text(
                        'Your share: ${formatCurrency(expense.myShare, symbol: widget.appState.currencySymbol)}',
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontWeight: FontWeight.w600,
                          color: VelocePalette.of(context).onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (expense.note.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  expense.note,
                  style: TextStyle(color: VelocePalette.of(context).onSurfaceVariant),
                ),
              ],
              if (expense.receiptUrl.isNotEmpty) ...[
                const SizedBox(height: 14),
                _ReceiptPreviewCard(
                  receiptUrl: expense.receiptUrl,
                  localFallbackPath:
                      widget.appState.localPathForReceipt(expense.receiptUrl),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _deleteWithUndo(expense);
                  },
                  icon: Icon(Icons.delete_outline_rounded),
                  label: Text('Delete Expense'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: VeloceColors.coral,
                    side: const BorderSide(color: VeloceColors.coral),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredExpenses;
    final strings = widget.appState.strings;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.allTransactions,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: VelocePalette.of(context).onSurface,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: strings.searchExpensesHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterPill(
                      label: strings.filterAll,
                      selected: _selectedCategory == null && !_splitOnly,
                      onTap: () => setState(() {
                        _selectedCategory = null;
                        _splitOnly = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: strings.splitBillsFilter,
                      selected: _splitOnly,
                      onTap: () => setState(() {
                        _splitOnly = !_splitOnly;
                      }),
                    ),
                    const SizedBox(width: 8),
                    ...ExpenseCategory.values.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _FilterPill(
                          label: strings.categoryLabel(cat),
                          selected: _selectedCategory == cat,
                          onTap: () => setState(() {
                            _selectedCategory =
                                _selectedCategory == cat ? null : cat;
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    strings.noMatchingExpenses,
                    style: TextStyle(color: VelocePalette.of(context).onSurfaceVariant),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final expense = items[index];
                    return Dismissible(
                      key: ValueKey(expense.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: VeloceColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                        ),
                      ),
                      onDismissed: (_) => _deleteWithUndo(expense),
                      child: ExpenseTile(
                        expense: expense,
                        currencySymbol: widget.appState.currencySymbol,
                        categoryLabel: strings.categoryLabel(expense.category),
                        onTap: () => _showExpenseDetail(context, expense),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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

class _ReceiptPreviewCard extends StatelessWidget {
  const _ReceiptPreviewCard({
    required this.receiptUrl,
    this.localFallbackPath = '',
  });

  final String receiptUrl;
  final String localFallbackPath;

  String _resolveRemoteUrl(String url) {
    const legacyMarker = '/storage/v1/object/authenticated/receipts/';
    final idx = url.indexOf(legacyMarker);
    if (idx != -1) {
      final path = url.substring(idx + legacyMarker.length);
      return 'https://expense-split-backend-3h5w.onrender.com/api/storage/receipt?path=${Uri.encodeComponent(path)}';
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final hasLocalFile = !kIsWeb &&
        localFallbackPath.isNotEmpty &&
        !localFallbackPath.startsWith('http') &&
        File(localFallbackPath).existsSync();
    final resolvedUrl = _resolveRemoteUrl(receiptUrl);
    final isRemote = !hasLocalFile && resolvedUrl.startsWith('http');

    final imageWidget = hasLocalFile
        ? Image.file(
            File(localFallbackPath),
            height: 170,
            width: double.infinity,
            fit: BoxFit.cover,
          )
        : (isRemote
            ? Image.network(
                resolvedUrl,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const VeloceShimmerLoader(
                    height: 170,
                    label: 'Loading receipt...',
                  );
                },
                errorBuilder: (_, _, _) => Container(
                  height: 90,
                  padding: const EdgeInsets.all(14),
                  color: VelocePalette.of(context).surfaceHigh,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 20,
                        color: VelocePalette.of(context).onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Receipt saved online — connect to view',
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocePalette.of(context).onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink());

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: const Text('Attached Receipt'),
            ),
            body: Center(
              child: InteractiveViewer(
                child: hasLocalFile
                    ? Image.file(File(localFallbackPath))
                    : Image.network(
                        resolvedUrl,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const VeloceShimmerLoader(
                            height: 220,
                            width: 220,
                            label: 'Loading receipt...',
                          );
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: imageWidget,
      ),
    );
  }
}

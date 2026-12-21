import 'package:material_ui/material_ui.dart';
import '../models/expense.dart';
import '../theme/veloce_theme.dart';

/// Formats a currency value with 2 decimal places, currency symbol, and optional sign.
String formatCurrency(
  double value, {
  bool showPlus = false,
  String symbol = '\$',
}) {
  final absVal = value.abs().toStringAsFixed(2);
  if (value < 0) return '-$symbol$absVal';
  if (showPlus && value > 0) return '+$symbol$absVal';
  return '$symbol$absVal';
}

/// Formats a relative date label (Today, Yesterday, or Month Day).
String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;

  if (diff == 0) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final min = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $period';
  }
  if (diff == 1) return 'Yesterday';

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}';
}

/// Subtle translucent card matching Veloce Finance surface tokens.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    Color resolvedBg = backgroundColor ?? palette.surface;
    if (!palette.isDark) {
      if (resolvedBg == VeloceColors.surfaceLow) {
        resolvedBg = palette.surfaceLow;
      } else if (resolvedBg == VeloceColors.surface) {
        resolvedBg = palette.surface;
      } else if (resolvedBg == VeloceColors.surfaceHigh) {
        resolvedBg = palette.surfaceHigh;
      }
    }

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      side: BorderSide(
        color: borderColor ?? palette.outlineVariant.withValues(alpha: 0.45),
      ),
    );

    return Material(
      color: resolvedBg,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Shared expense list row used on Dashboard and Activity screens.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    this.currencySymbol = '\$',
    this.categoryLabel,
    this.onTap,
  });

  final Expense expense;
  final String currencySymbol;
  final String? categoryLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 16,
      backgroundColor: palette.surfaceLow,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: expense.category.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              expense.category.icon,
              color: expense.category.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        expense.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                    if (expense.isSplit) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: VeloceColors.electricMint.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Split ${expense.totalParticipants}x',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: palette.primaryText,
                          ),
                        ),
                      ),
                    ],
                    if (expense.receiptUrl.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: VeloceColors.electricMint.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Icon(
                          Icons.attach_file_rounded,
                          size: 12,
                          color: palette.primaryText,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    categoryLabel ?? expense.category.label,
                    if (expense.groupName.isNotEmpty) expense.groupName,
                    formatRelativeDate(expense.date),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '-${formatCurrency(expense.myShare, symbol: currencySymbol)}',
                style: VeloceTheme.tabularNumber.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: palette.onSurface,
                ),
              ),
              if (expense.isSplit)
                Text(
                  'of ${formatCurrency(expense.amount, symbol: currencySymbol)}',
                  style: VeloceTheme.tabularNumber.copyWith(
                    fontSize: 11,
                    color: palette.outline,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

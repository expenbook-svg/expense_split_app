import 'package:material_ui/material_ui.dart';
import '../theme/veloce_theme.dart';

/// Supported expense categories with consistent icons and accent colors.
enum ExpenseCategory {
  food('Food & Drink', Icons.local_cafe_rounded, VeloceColors.amberGold),
  groceries('Groceries', Icons.shopping_bag_rounded, VeloceColors.electricMint),
  dining('Dining', Icons.restaurant_rounded, VeloceColors.coral),
  travel('Travel', Icons.directions_car_rounded, Color(0xFF70B5FF)),
  utilities('Utilities', Icons.bolt_rounded, Color(0xFFB388FF)),
  other('Other', Icons.receipt_long_rounded, VeloceColors.onSurfaceVariant);

  const ExpenseCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

/// A single personal or split expense entry.
class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.note = '',
    this.splitFriendIds = const [],
    this.paidByMe = true,
    this.receiptUrl = '',
    this.groupId = '',
    this.groupName = '',
  });

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
  final String note;
  final List<String> splitFriendIds;
  final bool paidByMe;
  final String receiptUrl;
  final String groupId;
  final String groupName;

  bool get isSplit => splitFriendIds.isNotEmpty;

  /// Number of people sharing the bill (friends + current user).
  int get totalParticipants => isSplit ? splitFriendIds.length + 1 : 1;

  /// Equal per-person share of this expense.
  double get perPersonShare => amount / totalParticipants;

  /// Your personal cost for this expense after splitting.
  double get myShare => isSplit ? perPersonShare : amount;
}

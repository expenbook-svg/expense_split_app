import 'package:material_ui/material_ui.dart';

/// Represents a friend and the net balance between you and them.
///
/// Positive [netBalance] means they owe you; negative means you owe them.
class FriendBalance {
  const FriendBalance({
    required this.id,
    required this.name,
    required this.initials,
    required this.netBalance,
    this.avatarUrl = '',
  });

  final String id;
  final String name;
  final String initials;
  final double netBalance;
  final String avatarUrl;

  FriendBalance copyWith({
    String? id,
    String? name,
    String? initials,
    double? netBalance,
    String? avatarUrl,
  }) {
    return FriendBalance(
      id: id ?? this.id,
      name: name ?? this.name,
      initials: initials ?? this.initials,
      netBalance: netBalance ?? this.netBalance,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}

/// Represents a shared expense group (e.g., trip or household).
class SplitGroup {
  const SplitGroup({
    required this.id,
    required this.name,
    required this.icon,
    required this.memberCount,
    required this.settledCount,
    required this.netBalance,
    this.memberIds = const [],
    this.adminName = 'You',
    this.avatarUrl = '',
  });

  final String id;
  final String name;
  final IconData icon;
  final int memberCount;
  final int settledCount;
  final double netBalance;
  final List<String> memberIds;
  final String adminName;
  final String avatarUrl;

  SplitGroup copyWith({
    String? id,
    String? name,
    IconData? icon,
    int? memberCount,
    int? settledCount,
    double? netBalance,
    List<String>? memberIds,
    String? adminName,
    String? avatarUrl,
  }) {
    return SplitGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      memberCount: memberCount ?? this.memberCount,
      settledCount: settledCount ?? this.settledCount,
      netBalance: netBalance ?? this.netBalance,
      memberIds: memberIds ?? this.memberIds,
      adminName: adminName ?? this.adminName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}

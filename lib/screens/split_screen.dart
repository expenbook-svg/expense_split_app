import 'package:material_ui/material_ui.dart';
import '../models/split_models.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/managed_dialog.dart';
import 'add_expense_sheet.dart';

class SplitScreen extends StatelessWidget {
  const SplitScreen({super.key, required this.appState});

  final AppState appState;

  Future<void> _showAddFriendDialog(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => AlertDialog(
          backgroundColor: VelocePalette.of(context).surface,
          title: const Text('Add Friend'),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Friend name'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              style: FilledButton.styleFrom(
                backgroundColor: VeloceColors.electricMint,
                foregroundColor: VeloceColors.onPrimaryContainer,
              ),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      appState.addFriend(name);
    }
  }

  Future<void> _showAddGroupDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final membersController = TextEditingController(text: '3');
    final result = await showDialog<({String name, int members})>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [nameController, membersController],
        builder: (context) => AlertDialog(
          backgroundColor: VelocePalette.of(context).surface,
          title: const Text('New Split Group'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Group name'),
                autofocus: true,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: membersController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Number of members',
                  labelText: 'Members',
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
                final count =
                    int.tryParse(membersController.text.trim()) ?? 3;
                Navigator.of(context).pop((name: name, members: count));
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
      appState.addGroup(result.name, result.members);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sym = appState.currencySymbol;
    final friends = appState.friends;
    final groups = appState.groups;
    final owedCount = friends.where((f) => f.netBalance > 0).length;
    final oweCount = friends.where((f) => f.netBalance < 0).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Split Bills & Groups',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: VelocePalette.of(context).onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => showAddExpenseSheet(
                context,
                appState,
                startWithSplit: true,
              ),
              icon: Icon(Icons.group_add_rounded, size: 18),
              label: Text('New Split'),
              style: FilledButton.styleFrom(
                backgroundColor: VeloceColors.electricMint,
                foregroundColor: VeloceColors.onPrimaryContainer,
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Dual-Metric Summary Card
        GlassCard(
          padding: const EdgeInsets.all(20),
          borderRadius: 24,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You Are Owed',
                      style: TextStyle(
                        fontSize: 12,
                        color: VelocePalette.of(context).onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatCurrency(
                        appState.totalOwedToYou,
                        showPlus: true,
                        symbol: sym,
                      ),
                      style: VeloceTheme.tabularNumber.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: VelocePalette.of(context).primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'From $owedCount ${owedCount == 1 ? 'friend' : 'friends'}',
                      style: TextStyle(
                        fontSize: 11,
                        color: VelocePalette.of(context).onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 54,
                color: VelocePalette.of(context).outlineVariant.withValues(alpha: 0.4),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'You Owe',
                        style: TextStyle(
                          fontSize: 12,
                          color: VelocePalette.of(context).onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '-${formatCurrency(appState.totalYouOwe, symbol: sym)}',
                        style: VeloceTheme.tabularNumber.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: VelocePalette.of(context).secondaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$oweCount pending settle',
                        style: TextStyle(
                          fontSize: 11,
                          color: VelocePalette.of(context).onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Friends section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Friends',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddFriendDialog(context),
              icon: Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: Text('Add Friend'),
              style: TextButton.styleFrom(
                foregroundColor: VelocePalette.of(context).primaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 162,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: friends.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) => _FriendCard(
              friend: friends[index],
              currencySymbol: sym,
              onRemind: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Reminder sent to ${friends[index].name}'),
                  ),
                );
              },
              onSettle: () {
                appState.settleFriend(friends[index].id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Settled balance with ${friends[index].name}',
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Shared Groups section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Shared Groups',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddGroupDialog(context),
              icon: Icon(Icons.add_rounded, size: 16),
              label: Text('New Group'),
              style: TextButton.styleFrom(
                foregroundColor: VelocePalette.of(context).primaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...groups.map(
          (group) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _GroupTile(
              group: group,
              currencySymbol: sym,
              onTap: () => showAddExpenseSheet(
                context,
                appState,
                startWithSplit: true,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FriendCard extends StatelessWidget {
  const _FriendCard({
    required this.friend,
    required this.currencySymbol,
    required this.onRemind,
    required this.onSettle,
  });

  final FriendBalance friend;
  final String currencySymbol;
  final VoidCallback onRemind;
  final VoidCallback onSettle;

  @override
  Widget build(BuildContext context) {
    final isSettled = friend.netBalance.abs() < 0.01;
    final owesYou = friend.netBalance > 0;

    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      backgroundColor: VelocePalette.of(context).surfaceLow,
      child: SizedBox(
        width: 102,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: VelocePalette.of(context).surfaceHigh,
              child: Text(
                friend.initials,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: VelocePalette.of(context).primaryText,
                ),
              ),
            ),
            Text(
              friend.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            Text(
              isSettled
                  ? 'Settled'
                  : formatCurrency(
                      friend.netBalance,
                      showPlus: true,
                      symbol: currencySymbol,
                    ),
              style: VeloceTheme.tabularNumber.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isSettled
                    ? VelocePalette.of(context).onSurfaceVariant
                    : (owesYou
                        ? VelocePalette.of(context).primaryText
                        : VelocePalette.of(context).secondaryText),
              ),
            ),
            SizedBox(
              height: 28,
              width: double.infinity,
              child: TextButton(
                onPressed: isSettled ? null : (owesYou ? onRemind : onSettle),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: isSettled
                      ? VelocePalette.of(context).surfaceHigh.withValues(alpha: 0.4)
                      : (owesYou
                          ? VelocePalette.of(context).surfaceHigh
                          : VeloceColors.electricMint),
                  foregroundColor: isSettled
                      ? VelocePalette.of(context).outline
                      : (owesYou
                          ? VelocePalette.of(context).onSurface
                          : VeloceColors.onPrimaryContainer),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  isSettled ? 'Done' : (owesYou ? 'Remind' : 'Settle'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.currencySymbol,
    required this.onTap,
  });

  final SplitGroup group;
  final String currencySymbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPositive = group.netBalance >= 0;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      backgroundColor: VelocePalette.of(context).surfaceLow,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: VelocePalette.of(context).surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(group.icon, color: VelocePalette.of(context).primaryText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${group.memberCount} members · ${group.settledCount} of ${group.memberCount} settled',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            group.netBalance == 0
                ? '${currencySymbol}0.00'
                : formatCurrency(
                    group.netBalance,
                    showPlus: true,
                    symbol: currencySymbol,
                  ),
            style: VeloceTheme.tabularNumber.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: group.netBalance == 0
                  ? VelocePalette.of(context).onSurfaceVariant
                  : (isPositive
                      ? VelocePalette.of(context).primaryText
                      : VelocePalette.of(context).secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}

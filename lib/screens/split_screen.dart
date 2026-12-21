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
    List<({String name, String username, String email})> matches = const [];
    bool searching = false;

    final result = await showVeloceDialog<({String name, bool sendInvite})>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => StatefulBuilder(
          builder: (context, setModalState) {
            final palette = VelocePalette.of(context);
            return VeloceDialog(
              icon: Icons.person_add_rounded,
              title: 'Add Friend',
              subtitle: 'Search @username on app or add & invite',
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: 'Name or @username',
                      prefixIcon:
                          const Icon(Icons.person_search_rounded, size: 18),
                      suffixIcon: searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : null,
                    ),
                    autofocus: true,
                    onChanged: (val) async {
                      final q = val.trim();
                      if (q.length < 2) {
                        setModalState(() => matches = const []);
                        return;
                      }
                      setModalState(() => searching = true);
                      final found = await appState.apiClient.searchUsers(q);
                      if (!context.mounted) return;
                      setModalState(() {
                        matches = found;
                        searching = false;
                      });
                    },
                  ),
                  if (matches.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ...matches.take(3).map(
                          (u) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Material(
                              color: palette.surfaceLow,
                              borderRadius: BorderRadius.circular(14),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                dense: true,
                                leading: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: palette.surfaceHigh,
                                  child: Text(
                                    u.name.isNotEmpty
                                        ? u.name[0].toUpperCase()
                                        : 'U',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: palette.primaryText,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  u.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: palette.onSurface,
                                  ),
                                ),
                                subtitle: Text(
                                  '@${u.username}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.primaryText,
                                  ),
                                ),
                                trailing: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  size: 18,
                                ),
                                onTap: () => Navigator.of(context).pop(
                                  (name: u.name, sendInvite: false),
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ],
              ),
              cancelLabel: 'Add & Invite',
              confirmLabel: 'Add',
              onCancel: () {
                final text = controller.text.trim();
                if (text.isEmpty) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).pop((name: text, sendInvite: true));
                }
              },
              onConfirm: () => Navigator.of(context).pop(
                (name: controller.text, sendInvite: false),
              ),
            );
          },
        ),
      ),
    );
    if (result != null && result.name.trim().isNotEmpty) {
      appState.addFriend(result.name);
      if (result.sendInvite) {
        await appState.shareInvite(result.name);
      }
    }
  }

  Future<void> _showAddGroupDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final membersController = TextEditingController(text: '3');
    final result = await showVeloceDialog<({String name, int members})>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [nameController, membersController],
        builder: (context) => VeloceDialog(
          icon: Icons.group_add_rounded,
          title: 'New Split Group',
          subtitle: 'Share trips, rent, or dinners',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Group name',
                  prefixIcon: Icon(Icons.groups_outlined, size: 18),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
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
          cancelLabel: 'Cancel',
          confirmLabel: 'Create',
          onConfirm: () {
            final name = nameController.text.trim();
            final count = int.tryParse(membersController.text.trim()) ?? 3;
            Navigator.of(context).pop((name: name, members: count));
          },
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
                appState.strings.splitBillsTitle,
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
              label: Text(appState.strings.newSplit),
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
                      appState.strings.youAreOwed,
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
                        appState.strings.youOwe,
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
              appState.strings.friendsLabel,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddFriendDialog(context),
              icon: Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: Text(appState.strings.addFriend),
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
              onInvite: () => appState.shareInvite(friends[index].name),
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
              appState.strings.sharedGroups,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddGroupDialog(context),
              icon: Icon(Icons.add_rounded, size: 16),
              label: Text(appState.strings.newGroup),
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
    required this.onInvite,
    required this.onRemind,
    required this.onSettle,
  });

  final FriendBalance friend;
  final String currencySymbol;
  final VoidCallback onInvite;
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 18,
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
                IconButton(
                  tooltip: 'Invite friend',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  icon: Icon(
                    Icons.share_rounded,
                    size: 16,
                    color: VelocePalette.of(context).primaryText,
                  ),
                  onPressed: onInvite,
                ),
              ],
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

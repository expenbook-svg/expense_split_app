import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/split_models.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/managed_dialog.dart';
import 'add_expense_sheet.dart';

Widget _buildNetworkOrFileImage(
  String url,
  double size,
  Widget fallback,
) {
  if (url.isEmpty) return fallback;
  if (url.startsWith('http')) {
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
  if (!kIsWeb && File(url).existsSync()) {
    return Image.file(
      File(url),
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
  }
  return fallback;
}

class SplitScreen extends StatefulWidget {
  const SplitScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen> {
  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    widget.appState.refreshFriendAvatars();
  }

  Future<void> _showAddFriendDialog(BuildContext context) async {
    final controller = TextEditingController();
    List<({String name, String username, String email, String avatarUrl})>
        matches = const [];
    bool searching = false;

    final result = await showVeloceDialog<
        ({String name, String avatarUrl, bool sendInvite})>(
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
                                  child: u.avatarUrl.isNotEmpty
                                      ? ClipOval(
                                          child: Image.network(
                                            u.avatarUrl,
                                            width: 32,
                                            height: 32,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => Text(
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
                                        )
                                      : Text(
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
                                onTap: () => Navigator.of(context).pop((
                                  name: u.name,
                                  avatarUrl: u.avatarUrl,
                                  sendInvite: false,
                                )),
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
                  Navigator.of(context).pop(
                    (name: text, avatarUrl: '', sendInvite: true),
                  );
                }
              },
              onConfirm: () => Navigator.of(context).pop(
                (name: controller.text, avatarUrl: '', sendInvite: false),
              ),
            );
          },
        ),
      ),
    );
    if (result != null && result.name.trim().isNotEmpty) {
      appState.addFriend(result.name, avatarUrl: result.avatarUrl);
      if (result.sendInvite) {
        await appState.shareInvite(result.name);
      }
    }
  }

  Future<void> _showAddGroupDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final selectedMemberIds = <String>{};
    final friends = appState.friends;

    final result =
        await showVeloceDialog<({String name, List<String> memberIds})>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [nameController],
        builder: (context) => StatefulBuilder(
          builder: (context, setModalState) {
            final palette = VelocePalette.of(context);
            return VeloceDialog(
              icon: Icons.group_add_rounded,
              title: 'New Split Group',
              subtitle: 'Admin: ${appState.userName} (You)',
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Group name (e.g. Goa Trip)',
                      prefixIcon: Icon(Icons.groups_outlined, size: 18),
                    ),
                    autofocus: true,
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Select Members (${selectedMemberIds.length + 1} total)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              VeloceColors.electricMint.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'You · Admin',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: palette.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (friends.isEmpty)
                    Text(
                      'Add at least 1 friend in Split Bills first to create a group.',
                      style: TextStyle(
                        fontSize: 12,
                        color: VeloceColors.coral,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else ...[
                    if (selectedMemberIds.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Select at least 1 friend *',
                          style: TextStyle(
                            fontSize: 11,
                            color: palette.secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: friends.map((friend) {
                        final isSelected =
                            selectedMemberIds.contains(friend.id);
                        return FilterChip(
                          selected: isSelected,
                          label: Text(friend.name),
                          selectedColor: VeloceColors.electricMint,
                          backgroundColor: palette.surfaceHigh,
                          checkmarkColor: VeloceColors.onPrimaryContainer,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? VeloceColors.onPrimaryContainer
                                : palette.onSurface,
                          ),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (selected) {
                            setModalState(() {
                              if (selected) {
                                selectedMemberIds.add(friend.id);
                              } else {
                                selectedMemberIds.remove(friend.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
              cancelLabel: 'Cancel',
              confirmLabel: 'Create Group',
              onConfirm: (nameController.text.trim().isNotEmpty &&
                      selectedMemberIds.isNotEmpty)
                  ? () {
                      final name = nameController.text.trim();
                      Navigator.of(context).pop((
                        name: name,
                        memberIds: selectedMemberIds.toList(),
                      ));
                    }
                  : null,
            );
          },
        ),
      ),
    );

    if (result != null && result.name.isNotEmpty) {
      appState.addGroup(
        result.name,
        result.memberIds.length + 1,
        memberIds: result.memberIds,
        adminName: appState.userName,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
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
              netBalance: appState.groupNetBalance(group),
              settledCount: appState.groupSettledCount(group),
              currencySymbol: sym,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _GroupDetailScreen(
                    appState: appState,
                    group: group,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
      },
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

  Widget _buildAvatar(BuildContext context) {
    final palette = VelocePalette.of(context);
    final fallback = Text(
      friend.initials,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: palette.primaryText,
      ),
    );
    return ClipOval(
      child: _buildNetworkOrFileImage(friend.avatarUrl, 36, fallback),
    );
  }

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
                  child: _buildAvatar(context),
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
    required this.netBalance,
    required this.settledCount,
    required this.currencySymbol,
    required this.onTap,
  });

  final SplitGroup group;
  final double netBalance;
  final int settledCount;
  final String currencySymbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPositive = netBalance >= 0;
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
            clipBehavior: Clip.antiAlias,
            child: _buildNetworkOrFileImage(
              group.avatarUrl,
              44,
              Icon(group.icon, color: VelocePalette.of(context).primaryText),
            ),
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
                  '${group.memberCount} members · $settledCount of ${group.memberCount} settled',
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            netBalance == 0
                ? '${currencySymbol}0.00'
                : formatCurrency(
                    netBalance,
                    showPlus: true,
                    symbol: currencySymbol,
                  ),
            style: VeloceTheme.tabularNumber.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: netBalance == 0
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

class _GroupDetailScreen extends StatefulWidget {
  const _GroupDetailScreen({
    required this.appState,
    required this.group,
  });

  final AppState appState;
  final SplitGroup group;

  @override
  State<_GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<_GroupDetailScreen> {
  final TextEditingController _msgController = TextEditingController();

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  void _sendMessage(String groupId) {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    _msgController.clear();
    widget.appState.sendGroupMessage(groupId, text);
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final group = widget.group;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final palette = VelocePalette.of(context);
        final sym = appState.currencySymbol;
        final currentGroup = appState.groups.firstWhere(
          (g) => g.id == group.id,
          orElse: () => group,
        );
        final members = appState.friends
            .where((f) => currentGroup.memberIds.contains(f.id))
            .toList();
        final groupExpenses = appState.expenses.where((e) {
          if (e.groupId.isNotEmpty) return e.groupId == currentGroup.id;
          if (!e.isSplit) return false;
          if (currentGroup.memberIds.isEmpty) return false;
          return e.splitFriendIds.every(currentGroup.memberIds.contains);
        }).toList();
        final groupMessages = appState.messagesForGroup(currentGroup.id);
        final timeline = <({DateTime at, dynamic item})>[
          ...groupExpenses.map((e) => (at: e.date, item: e)),
          ...groupMessages.map((m) => (at: m.createdAt, item: m)),
        ]..sort((a, b) => a.at.compareTo(b.at));

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final picked = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 600,
                      imageQuality: 85,
                    );
                    if (picked != null) {
                      await appState.setGroupAvatar(
                          currentGroup.id, picked.path);
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: palette.surfaceHigh,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _buildNetworkOrFileImage(
                          currentGroup.avatarUrl,
                          34,
                          Icon(currentGroup.icon,
                              size: 18, color: palette.primaryText),
                        ),
                      ),
                      Positioned(
                        right: -3,
                        bottom: -3,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: palette.primaryText,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 10,
                            color: palette.surface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentGroup.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${currentGroup.memberCount} members · Admin: ${currentGroup.adminName}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Invite to group',
                onPressed: () => appState.shareInvite(currentGroup.name),
                icon: const Icon(Icons.share_rounded),
              ),
              IconButton(
                tooltip: 'Delete group',
                onPressed: () async {
                  final unsettled = members
                      .where((m) => m.netBalance.abs() >= 0.01)
                      .toList();
                  if (unsettled.isNotEmpty ||
                      appState.groupNetBalance(currentGroup).abs() >= 0.01) {
                    await showVeloceDialog<void>(
                      context: context,
                      builder: (ctx) => VeloceDialog(
                        icon: Icons.warning_amber_rounded,
                        accentColor: VeloceColors.amberGold,
                        title: 'Settle Balances First',
                        subtitle:
                            'Unsettled group cannot be deleted yet',
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Settle all member balances before deleting ${currentGroup.name}:',
                              style: TextStyle(
                                fontSize: 13,
                                color: VelocePalette.of(ctx).onSurfaceVariant,
                              ),
                            ),
                            if (unsettled.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ...unsettled.map(
                                (m) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '• ${m.name}: ${formatCurrency(m.netBalance, showPlus: true, symbol: sym)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: VelocePalette.of(ctx).onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        confirmLabel: 'Got It',
                        onConfirm: () => Navigator.of(ctx).pop(),
                      ),
                    );
                    return;
                  }
                  final confirmed = await showVeloceDialog<bool>(
                    context: context,
                    builder: (ctx) => VeloceDialog(
                      icon: Icons.delete_outline_rounded,
                      accentColor: VeloceColors.coral,
                      title: 'Delete ${currentGroup.name}?',
                      subtitle: 'All balances are settled',
                      content: Text(
                        'Removes this group and its chat history from Split Bills.',
                        style: TextStyle(
                          fontSize: 13,
                          color: VelocePalette.of(ctx).onSurfaceVariant,
                        ),
                      ),
                      cancelLabel: 'Cancel',
                      confirmLabel: 'Delete',
                      onConfirm: () => Navigator.of(ctx).pop(true),
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    appState.deleteGroup(currentGroup.id);
                    Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    // Members strip (like WhatsApp group participants)
                    SizedBox(
                      height: 44,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Chip(
                              avatar: Icon(
                                Icons.verified_user_rounded,
                                size: 15,
                                color: palette.primaryText,
                              ),
                              label: Text('${group.adminName} (Admin)'),
                              backgroundColor: VeloceColors.electricMint
                                  .withValues(alpha: 0.14),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                            ),
                          ),
                          ...members.map(
                            (m) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Chip(
                                avatar: CircleAvatar(
                                  backgroundColor: palette.surfaceHigh,
                                  child: Text(
                                    m.initials,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: palette.primaryText,
                                    ),
                                  ),
                                ),
                                label: Text(m.name),
                                deleteIcon: const Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                ),
                                onDeleted: () {
                                  if (members.length <= 1) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Group needs at least 1 friend — delete the group instead',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  appState.removeMemberFromGroup(
                                    currentGroup.id,
                                    m.id,
                                  );
                                },
                                backgroundColor: palette.surfaceLow,
                                side: BorderSide.none,
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                          if (appState.friends
                              .any((f) => !currentGroup.memberIds.contains(f.id)))
                            ActionChip(
                              avatar: Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 15,
                                color: palette.primaryText,
                              ),
                              label: const Text('Add'),
                              backgroundColor: palette.surfaceHigh,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onPressed: () {
                                final available = appState.friends
                                    .where((f) =>
                                        !currentGroup.memberIds.contains(f.id))
                                    .toList();
                                showVeloceDialog<void>(
                                  context: context,
                                  builder: (ctx) => VeloceDialog(
                                    icon: Icons.person_add_rounded,
                                    title: 'Add to ${currentGroup.name}',
                                    subtitle: 'Select a friend to include',
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: available.map((f) {
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Material(
                                            color: VelocePalette.of(ctx)
                                                .surfaceLow,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            clipBehavior: Clip.antiAlias,
                                            child: ListTile(
                                              title: Text(f.name),
                                              trailing: Icon(
                                                Icons.add_rounded,
                                                color: VelocePalette.of(ctx)
                                                    .primaryText,
                                              ),
                                              onTap: () {
                                                appState.addMemberToGroup(
                                                  currentGroup.id,
                                                  f.id,
                                                );
                                                Navigator.of(ctx).pop();
                                              },
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    cancelLabel: 'Close',
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Group chat + split ledger feed
                    Expanded(
                      child: timeline.isEmpty
                          ? Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 28),
                                child: Text(
                                  'No messages or splits yet. Send a message or tap + to add a group split in ${currentGroup.name}.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: palette.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 8, 16, 12),
                              itemCount: timeline.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final entry = timeline[index].item;
                                if (entry is GroupChatMessage) {
                                  final isMe =
                                      entry.senderName == appState.userName;
                                  return Align(
                                    alignment: isMe
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 300),
                                      child: GlassCard(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        borderRadius: 18,
                                        backgroundColor: isMe
                                            ? palette.surfaceHigh
                                            : palette.surfaceLow,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.text,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: palette.onSurface,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '${entry.senderName} · ${formatRelativeDate(entry.createdAt)}',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: palette.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final e = entry;
                                return Align(
                                  alignment: e.paidByMe
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 320),
                                    child: GlassCard(
                                      padding: const EdgeInsets.all(14),
                                      borderRadius: 18,
                                      backgroundColor: e.paidByMe
                                          ? VeloceColors.electricMint
                                              .withValues(alpha: 0.14)
                                          : palette.surfaceLow,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  e.title,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: palette.onSurface,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                formatCurrency(
                                                  e.amount,
                                                  symbol: sym,
                                                ),
                                                style: VeloceTheme.tabularNumber
                                                    .copyWith(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: palette.primaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Split ${e.totalParticipants} ways · ${formatCurrency(e.perPersonShare, symbol: sym)} each · ${formatRelativeDate(e.date)}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: palette.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                      child: Row(
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'Add Group Expense',
                            onPressed: () => showAddExpenseSheet(
                              context,
                              appState,
                              startWithSplit: true,
                              initialSplitFriendIds: currentGroup.memberIds,
                              initialGroupId: currentGroup.id,
                              initialGroupName: currentGroup.name,
                            ),
                            icon: const Icon(Icons.add_rounded),
                            style: IconButton.styleFrom(
                              backgroundColor: palette.surfaceHigh,
                              foregroundColor: palette.primaryText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _msgController,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) =>
                                  _sendMessage(currentGroup.id),
                              decoration: InputDecoration(
                                hintText: 'Message ${currentGroup.name}...',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            tooltip: 'Send message',
                            onPressed: () => _sendMessage(currentGroup.id),
                            icon: const Icon(Icons.send_rounded, size: 18),
                            style: IconButton.styleFrom(
                              backgroundColor: VeloceColors.electricMint,
                              foregroundColor: VeloceColors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

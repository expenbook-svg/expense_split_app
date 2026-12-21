import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.appState});

  final AppState? appState;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedFilter = 'All';

  static const _filters = ['All', 'Alerts', 'Bills', 'Streaks'];

  IconData _iconFor(String category) => switch (category) {
        'Alerts' => Icons.warning_amber_rounded,
        'Bills' => Icons.group_rounded,
        'Streaks' => Icons.emoji_events_rounded,
        _ => Icons.notifications_rounded,
      };

  Color _colorFor(String category) => switch (category) {
        'Alerts' => VeloceColors.coral,
        'Bills' => VeloceColors.electricMint,
        'Streaks' => VeloceColors.amberGold,
        _ => const Color(0xFF70B5FF),
      };

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    if (state == null) {
      return _buildBody(context, const []);
    }
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => _buildBody(context, state.notifications),
    );
  }

  Widget _buildBody(BuildContext context, List<AppNotificationItem> allItems) {
    final visible = allItems
        .where((i) => _selectedFilter == 'All' || i.category == _selectedFilter)
        .toList();
    final hasUnread = allItems.any((n) => !n.read);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (allItems.isNotEmpty)
            TextButton(
              onPressed: widget.appState?.markAllNotificationsRead,
              child: Text(
                hasUnread ? 'Mark all read' : 'All read',
                style: TextStyle(color: VelocePalette.of(context).primaryText),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final f = _filters[index];
                      final selected = f == _selectedFilter;
                      return ChoiceChip(
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedFilter = f),
                        label: Text(f),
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
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: visible.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Text(
                              "You're all caught up — alerts appear automatically when you split bills, reach savings goals, or cross 80% of your monthly cap.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color:
                                    VelocePalette.of(context).onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = visible[index];
                            final accent = _colorFor(item.category);
                            return GlassCard(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 16,
                              backgroundColor:
                                  VelocePalette.of(context).surfaceLow,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      _iconFor(item.category),
                                      color: accent,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      VelocePalette.of(context)
                                                          .onSurface,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              formatRelativeDate(
                                                  item.createdAt),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color:
                                                    VelocePalette.of(context)
                                                        .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.body,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: VelocePalette.of(context)
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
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

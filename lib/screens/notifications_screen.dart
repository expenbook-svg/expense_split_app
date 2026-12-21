import 'package:material_ui/material_ui.dart';
import '../services/push_notification_service.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedFilter = 'All';
  bool _allRead = false;

  static const _filters = ['All', 'Alerts', 'Bills', 'Streaks'];

  static const List<(String, String, String, String, IconData, Color)> _items =
      [];

  @override
  Widget build(BuildContext context) {
    final visible = _items
        .where((i) => _selectedFilter == 'All' || i.$1 == _selectedFilter)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _allRead = true),
            child: Text(
              _allRead ? 'All read' : 'Mark all read',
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
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "You're all caught up — no alerts yet.",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: VelocePalette.of(context)
                                      .onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: () =>
                                    PushNotificationService.showSystemNotification(),
                                icon: const Icon(
                                  Icons.notifications_active_rounded,
                                  size: 18,
                                ),
                                label: const Text('Send Test Notification'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: VeloceColors.electricMint,
                                  foregroundColor:
                                      VeloceColors.onPrimaryContainer,
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = visible[index];
                      return GlassCard(
                        padding: const EdgeInsets.all(14),
                        borderRadius: 16,
                        backgroundColor: VelocePalette.of(context).surfaceLow,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: item.$6.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(item.$5, color: item.$6, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.$2,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: VelocePalette.of(context).onSurface,
                                          ),
                                        ),
                                      ),
                                      if (!_allRead && index < 2)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: VeloceColors.electricMint,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.$3,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: VelocePalette.of(context).onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.$4,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: VelocePalette.of(context).outline,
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

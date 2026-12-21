import 'package:material_ui/material_ui.dart';
import '../services/upi_capture_service.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/managed_dialog.dart';
import 'add_expense_sheet.dart';
import 'ai_coach_screen.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'goals_screen.dart';
import 'notifications_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final UpiCaptureService _upiCapture = UpiCaptureService();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _upiCapture.startListening((event) {
      if (!mounted) return;
      if (event.shortcutAction != null) {
        _handleShortcutAction(event.shortcutAction!);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Captured from ${event.sourceLabel}')),
      );
      showAddExpenseSheet(
        context,
        widget.appState,
        initialMode: event.receiptImagePath != null ? 1 : 0,
        initialAmount: event.amount,
        initialTitle: event.merchant,
        initialCategory: event.category,
        initialReceiptPath: event.receiptImagePath,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybePromptUpiAccess();
      if (!widget.appState.backendConnected &&
          widget.appState.backendUrl.isNotEmpty) {
        widget.appState.connectBackend(widget.appState.backendUrl);
      }
      widget.appState.pushNotifications.initialize(
        onForegroundMessage: (title, body) {
          if (!mounted) return;
          widget.appState.addNotification(
            category: 'Alerts',
            title: title,
            body: body,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title: $body')),
          );
        },
        onNotificationTap: () {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NotificationsScreen(appState: widget.appState),
            ),
          );
        },
      );
    });
  }

  void _handleShortcutAction(String action) {
    switch (action) {
      case 'add_expense':
        showAddExpenseSheet(context, widget.appState);
      case 'split_bill':
        showAddExpenseSheet(
          context,
          widget.appState,
          startWithSplit: true,
        );
      case 'scan_receipt':
        showAddExpenseSheet(
          context,
          widget.appState,
          initialMode: 1,
        );
      case 'ai_coach':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AiCoachScreen(appState: widget.appState),
          ),
        );
    }
  }

  Future<void> _maybePromptUpiAccess() async {
    if (!mounted || widget.appState.promptedUpiAccess) return;
    final enabled = await _upiCapture.checkNotificationAccessStatus();
    if (!mounted || enabled != false) return;

    widget.appState.markUpiAccessPrompted();
    await showVeloceDialog<void>(
      context: context,
      builder: (context) => VeloceDialog(
        icon: Icons.bolt_rounded,
        title: 'Enable Auto-Capture UPI?',
        subtitle: 'Hands-free expense logging',
        content: Text(
          'Grant Notification Access once so Expense & Split can automatically capture payments from PhonePe, GPay, and Paytm.',
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: VelocePalette.of(context).onSurfaceVariant,
          ),
        ),
        cancelLabel: 'Not Now',
        confirmLabel: 'Enable',
        onConfirm: () {
          Navigator.of(context).pop();
          _upiCapture.openNotificationAccessSettings();
        },
      ),
    );
  }

  @override
  void dispose() {
    _upiCapture.dispose();
    widget.appState.pushNotifications.dispose();
    super.dispose();
  }

  void _setTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final palette = VelocePalette.of(context);
        final screens = [
          DashboardScreen(
            appState: widget.appState,
            onNavigateToTab: _setTab,
          ),
          AnalyticsScreen(appState: widget.appState),
          GoalsScreen(appState: widget.appState),
        ];

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: IndexedStack(
                  index: _currentIndex,
                  children: screens,
                ),
              ),
            ),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          floatingActionButton: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 428),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: palette.surfaceHigh.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: palette.outlineVariant.withValues(alpha: 0.45),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: palette.isDark ? 0.45 : 0.12,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _NavPillItem(
                              icon: Icons.home_rounded,
                              label: widget.appState.strings.navHome,
                              selected: _currentIndex == 0,
                              onTap: () => _setTab(0),
                            ),
                          ),
                          Expanded(
                            child: _NavPillItem(
                              icon: Icons.bar_chart_rounded,
                              label: widget.appState.strings.navAnalytics,
                              selected: _currentIndex == 1,
                              onTap: () => _setTab(1),
                            ),
                          ),
                          Expanded(
                            child: _NavPillItem(
                              icon: Icons.savings_rounded,
                              label: widget.appState.strings.navGoals,
                              selected: _currentIndex == 2,
                              onTap: () => _setTab(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: VeloceColors.electricMint.withValues(
                            alpha: palette.isDark ? 0.30 : 0.25,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: IconButton.filled(
                      tooltip: 'Add Expense',
                      onPressed: () =>
                          showAddExpenseSheet(context, widget.appState),
                      icon: const Icon(Icons.add_rounded, size: 26),
                      style: IconButton.styleFrom(
                        backgroundColor: VeloceColors.electricMint,
                        foregroundColor: VeloceColors.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected
              ? VeloceColors.electricMint.withValues(
                  alpha: palette.isDark ? 0.18 : 0.22,
                )
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? palette.primaryText : palette.onSurfaceVariant,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? palette.primaryText : palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

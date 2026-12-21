import 'package:material_ui/material_ui.dart';
import '../services/upi_capture_service.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title: $body')),
          );
        },
        onNotificationTap: () {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const NotificationsScreen(),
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
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: VeloceColors.surface,
        title: const Text('Enable Auto-Capture UPI?'),
        content: const Text(
          'Grant Notification Access once so Expense & Split can automatically capture payments from PhonePe, GPay, and Paytm.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              _upiCapture.openNotificationAccessSettings();
            },
            style: FilledButton.styleFrom(
              backgroundColor: VeloceColors.electricMint,
              foregroundColor: VeloceColors.onPrimaryContainer,
            ),
            child: const Text('Enable'),
          ),
        ],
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
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 432),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.surfaceHigh.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.outlineVariant.withValues(alpha: 0.45),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: palette.isDark ? 0.45 : 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _NavPillItem(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      selected: _currentIndex == 0,
                      onTap: () => _setTab(0),
                    ),
                    _NavPillItem(
                      icon: Icons.bar_chart_rounded,
                      label: 'Analytics',
                      selected: _currentIndex == 1,
                      onTap: () => _setTab(1),
                    ),
                    _NavPillItem(
                      icon: Icons.savings_rounded,
                      label: 'Goals',
                      selected: _currentIndex == 2,
                      onTap: () => _setTab(2),
                    ),
                    IconButton.filled(
                      tooltip: 'Add Expense',
                      onPressed: () =>
                          showAddExpenseSheet(context, widget.appState),
                      icon: const Icon(Icons.add_rounded, size: 22),
                      style: IconButton.styleFrom(
                        backgroundColor: VeloceColors.electricMint,
                        foregroundColor: VeloceColors.onPrimaryContainer,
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
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? VeloceColors.electricMint.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected
                  ? palette.primaryText
                  : palette.onSurfaceVariant,
            ),
            if (selected) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.primaryText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../services/api_client.dart';
import '../services/upi_capture_service.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/managed_dialog.dart';

class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key, required this.appState});

  final AppState appState;

  Future<void> _pickAndUploadAvatar(BuildContext context) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 512,
    );
    if (image == null || !context.mounted) return;
    final ok = await appState.uploadProfileAvatar(image.path);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Profile photo uploaded to Supabase avatars bucket'
              : 'Upload failed — check Render SUPABASE_SERVICE_ROLE_KEY',
        ),
      ),
    );
  }

  Future<void> _editBudgetCap(BuildContext context) async {
    final controller = TextEditingController(
      text: appState.monthlyCap.toStringAsFixed(0),
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => AlertDialog(
          backgroundColor: VelocePalette.of(context).surface,
          title: const Text('Monthly Budget Cap'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration:
                InputDecoration(prefixText: '${appState.currencySymbol} '),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(double.tryParse(controller.text)),
              style: FilledButton.styleFrom(
                backgroundColor: VeloceColors.electricMint,
                foregroundColor: VeloceColors.onPrimaryContainer,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (updated != null && updated > 0) {
      appState.updateMonthlyCap(updated);
    }
  }

  Future<void> _selectCurrency(BuildContext context) async {
    const options = [
      ('USD (\$)', '\$'),
      ('INR (₹)', '₹'),
      ('EUR (€)', '€'),
    ];
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: VelocePalette.of(context).surface,
        title: const Text('Primary Currency'),
        children: options
            .map(
              (opt) => SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(opt.$2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(opt.$1),
                    if (appState.currencySymbol == opt.$2)
                      Icon(
                        Icons.check_rounded,
                        color: VelocePalette.of(context).primaryText,
                        size: 18,
                      ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (chosen != null) {
      appState.updateCurrencySymbol(chosen);
    }
  }

  Future<void> _configureBackendUrl(BuildContext context) async {
    final controller = TextEditingController(
      text: appState.backendUrl.isEmpty
          ? ApiClient.defaultBaseUrl
          : appState.backendUrl,
    );
    final url = await showDialog<String>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => AlertDialog(
          backgroundColor: VelocePalette.of(context).surface,
          title: const Text('Render Backend URL'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              hintText: 'https://your-app.onrender.com',
            ),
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
              child: const Text('Connect'),
            ),
          ],
        ),
      ),
    );
    if (url != null && url.trim().isNotEmpty && context.mounted) {
      final ok = await appState.connectBackend(url);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Connected & synced with Render backend'
                : 'Could not reach backend at $url',
          ),
        ),
      );
    }
  }

  void _showSummary(BuildContext context) {
    final sym = appState.currencySymbol;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: VelocePalette.of(context).surface,
        title: const Text('Monthly Summary'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Spent: ${formatCurrency(appState.totalSpent, symbol: sym)}'),
            const SizedBox(height: 6),
            Text('Remaining: ${formatCurrency(appState.remainingBalance, symbol: sym)}'),
            const SizedBox(height: 6),
            Text(
              'Owed to you: ${formatCurrency(appState.totalOwedToYou, showPlus: true, symbol: sym)}',
            ),
            const SizedBox(height: 6),
            Text('You owe: -${formatCurrency(appState.totalYouOwe, symbol: sym)}'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: VeloceColors.electricMint,
              foregroundColor: VeloceColors.onPrimaryContainer,
            ),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final palette = VelocePalette.of(context);
        return Scaffold(
          appBar: AppBar(title: const Text('Profile & Settings')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    // Profile Header Card
                    GlassCard(
                      padding: const EdgeInsets.all(20),
                      borderRadius: 24,
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () => _pickAndUploadAvatar(context),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                CircleAvatar(
                                  radius: 34,
                                  backgroundColor: palette.surfaceHigh,
                                  backgroundImage: appState.avatarUrl.isNotEmpty
                                      ? NetworkImage(appState.avatarUrl)
                                      : null,
                                  child: appState.avatarUrl.isNotEmpty
                                      ? null
                                      : Text(
                                          appState.userInitials,
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: palette.primaryText,
                                          ),
                                        ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: VeloceColors.electricMint,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: palette.surface,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 13,
                                      color: VeloceColors.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            appState.userName,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            appState.userEmail,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: VeloceColors.electricMint
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: palette.primaryText,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Health Score 84/100',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    Text(
                      'Preferences',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassCard(
                      padding: EdgeInsets.zero,
                      borderRadius: 20,
                      backgroundColor: palette.surfaceLow,
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            secondary: Icon(
                              appState.isDarkMode
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: palette.primaryText,
                            ),
                            title: const Text('Dark Mode'),
                            subtitle: Text(
                              appState.isDarkMode
                                  ? 'Veloce Dark'
                                  : 'Veloce Light',
                              style: const TextStyle(fontSize: 12),
                            ),
                            value: appState.isDarkMode,
                            activeTrackColor: VeloceColors.electricMint,
                            onChanged: appState.setDarkMode,
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.account_balance_wallet_outlined,
                              color: palette.primaryText,
                            ),
                            title: const Text('Monthly Budget Cap'),
                            trailing: Text(
                              '${appState.currencySymbol}${appState.monthlyCap.toStringAsFixed(2)}',
                              style: VeloceTheme.tabularNumber.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => _editBudgetCap(context),
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.currency_exchange_rounded,
                              color: palette.tertiaryText,
                            ),
                            title: const Text('Primary Currency'),
                            trailing: Text(
                              appState.currencySymbol,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => _selectCurrency(context),
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          SwitchListTile.adaptive(
                            secondary: Icon(
                              Icons.notifications_active_outlined,
                              color: palette.secondaryText,
                            ),
                            title: const Text('Smart Bill Alerts'),
                            value: appState.alertsEnabled,
                            activeTrackColor: VeloceColors.electricMint,
                            onChanged: appState.setAlertsEnabled,
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          SwitchListTile.adaptive(
                            secondary: const Icon(
                              Icons.fingerprint_rounded,
                              color: Color(0xFF3A82F6),
                            ),
                            title: const Text('Biometric Lock'),
                            value: appState.biometricLock,
                            activeTrackColor: VeloceColors.electricMint,
                            onChanged: appState.setBiometricLock,
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          FutureBuilder<bool>(
                            future: UpiCaptureService()
                                .isNotificationAccessEnabled(),
                            builder: (context, snapshot) {
                              final enabled = snapshot.data ?? false;
                              return ListTile(
                                leading: Icon(
                                  Icons.bolt_rounded,
                                  color: palette.primaryText,
                                ),
                                title: const Text('Auto-Capture UPI'),
                                subtitle: const Text(
                                  'PhonePe, GPay, Paytm notifications',
                                  style: TextStyle(fontSize: 12),
                                ),
                                trailing: Text(
                                  enabled ? 'Enabled' : 'Enable',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: enabled
                                        ? palette.primaryText
                                        : palette.tertiaryText,
                                  ),
                                ),
                                onTap: () => UpiCaptureService()
                                    .openNotificationAccessSettings(),
                              );
                            },
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          StatefulBuilder(
                            builder: (context, setLocalState) {
                              return FutureBuilder<bool>(
                                future: UpiCaptureService()
                                    .isFloatingBubbleRunning(),
                                builder: (context, snapshot) {
                                  final active = snapshot.data ?? false;
                                  return SwitchListTile.adaptive(
                                    secondary: Icon(
                                      Icons.dock_rounded,
                                      color: palette.primaryText,
                                    ),
                                    title: const Text('Side Floating Shortcut'),
                                    subtitle: const Text(
                                      '4-option popup over other apps',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    value: active,
                                    activeTrackColor: VeloceColors.electricMint,
                                    onChanged: (val) async {
                                      await UpiCaptureService()
                                          .setFloatingBubbleEnabled(val);
                                      setLocalState(() {});
                                    },
                                  );
                                },
                              );
                            },
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.cloud_done_outlined,
                              color: appState.backendConnected
                                  ? palette.primaryText
                                  : palette.onSurfaceVariant,
                            ),
                            title: const Text('Render Backend Sync'),
                            subtitle: Text(
                              appState.backendUrl.isEmpty
                                  ? 'Tap to set Render / Node.js URL'
                                  : appState.backendUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Text(
                              appState.backendConnected ? 'Synced' : 'Connect',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: appState.backendConnected
                                    ? palette.primaryText
                                    : VeloceColors.amberGold,
                              ),
                            ),
                            onTap: () => _configureBackendUrl(context),
                          ),
                          Divider(
                            height: 1,
                            color: palette.outlineVariant
                                .withValues(alpha: 0.3),
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.notifications_active_rounded,
                              color: appState.pushNotifications.isFirebaseReady
                                  ? palette.primaryText
                                  : palette.onSurfaceVariant,
                            ),
                            title: const Text('Firebase Push (FCM)'),
                            subtitle: Text(
                              appState.pushNotifications.fcmToken ??
                                  'Tap to view device push status',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Text(
                              appState.pushNotifications.fcmToken != null
                                  ? 'Active'
                                  : 'Check',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: appState.pushNotifications.fcmToken != null
                                    ? palette.primaryText
                                    : VeloceColors.amberGold,
                              ),
                            ),
                            onTap: () {
                              final token = appState.pushNotifications.fcmToken;
                              showDialog<void>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: palette.surface,
                                  title: const Text('Firebase Push Token'),
                                  content: SelectableText(
                                    token ??
                                        'FCM token unavailable (run on Android/iOS with Google Play Services).',
                                  ),
                                  actions: [
                                    FilledButton(
                                      onPressed: () => Navigator.of(context).pop(),
                                      child: const Text('Done'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    FilledButton.tonalIcon(
                      onPressed: () => _showSummary(context),
                      icon: const Icon(Icons.summarize_outlined),
                      label: const Text('View Monthly Summary'),
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.surfaceHigh,
                        foregroundColor: palette.onSurface,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: const StadiumBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        appState.signOut();
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign Out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: VeloceColors.coral,
                        side: const BorderSide(color: VeloceColors.coral),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: const StadiumBorder(),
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

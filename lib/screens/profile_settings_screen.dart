import 'dart:async';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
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

  Future<void> _editUsername(BuildContext context) async {
    final controller = TextEditingController(text: appState.username);
    Timer? debounce;
    bool checking = false;
    bool? available = appState.username.length >= 3 ? true : null;

    String sanitize(String raw) => raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'^@+'), '')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');

    final desired = await showVeloceDialog<String>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => StatefulBuilder(
          builder: (context, setModalState) {
            final palette = VelocePalette.of(context);
            final clean = sanitize(controller.text);
            final canSave = clean.length >= 3 && !checking && available != false;

            return VeloceDialog(
              icon: Icons.alternate_email_rounded,
              title: 'Your @username',
              subtitle: 'Friends can search this handle to split bills with you',
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      prefixText: '@',
                      hintText: 'karthik_99',
                      suffixIcon: checking
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : (clean.length >= 3 && available != null
                              ? Icon(
                                  available!
                                      ? Icons.check_circle_rounded
                                      : Icons.cancel_rounded,
                                  size: 18,
                                  color: available!
                                      ? palette.primaryText
                                      : VeloceColors.coral,
                                )
                              : null),
                    ),
                    autofocus: true,
                    onChanged: (val) {
                      debounce?.cancel();
                      final nextClean = sanitize(val);
                      if (nextClean.length < 3) {
                        setModalState(() {
                          checking = false;
                          available = null;
                        });
                        return;
                      }
                      setModalState(() {
                        checking = true;
                        available = null;
                      });
                      debounce = Timer(const Duration(milliseconds: 280), () async {
                        final ok = await appState.apiClient
                            .checkUsernameAvailable(
                          nextClean,
                          email: appState.userEmail,
                        );
                        if (!context.mounted) return;
                        setModalState(() {
                          checking = false;
                          available = ok ?? true;
                        });
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    clean.length < 3
                        ? 'Enter at least 3 letters, numbers, or _'
                        : checking
                            ? 'Checking @$clean...'
                            : (available == false
                                ? '@$clean is already taken'
                                : '@$clean is available'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: clean.length < 3
                          ? palette.onSurfaceVariant
                          : (available == false
                              ? VeloceColors.coral
                              : palette.primaryText),
                    ),
                  ),
                ],
              ),
              cancelLabel: 'Cancel',
              confirmLabel: 'Save Handle',
              onConfirm:
                  canSave ? () => Navigator.of(context).pop(clean) : null,
            );
          },
        ),
      ),
    );
    debounce?.cancel();
    if (desired == null || desired.trim().isEmpty || !context.mounted) return;
    final ok = await appState.updateUsername(desired);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Username updated to @${appState.username}'
              : 'Username taken or invalid (min 3 letters/numbers)',
        ),
      ),
    );
  }

  Future<void> _editBudgetCap(BuildContext context) async {
    final controller = TextEditingController(
      text: appState.monthlyCap.toStringAsFixed(0),
    );
    final updated = await showVeloceDialog<double>(
      context: context,
      builder: (context) => ManagedDialog(
        controllers: [controller],
        builder: (context) => VeloceDialog(
          icon: Icons.account_balance_wallet_rounded,
          title: 'Monthly Budget Cap',
          subtitle: 'Used to calculate your daily Safe-to-Spend',
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration:
                InputDecoration(prefixText: '${appState.currencySymbol} '),
            autofocus: true,
          ),
          cancelLabel: 'Cancel',
          confirmLabel: 'Save',
          onConfirm: () =>
              Navigator.of(context).pop(double.tryParse(controller.text)),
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
      ('GBP (£)', '£'),
    ];
    final chosen = await showVeloceDialog<String>(
      context: context,
      builder: (context) {
        final palette = VelocePalette.of(context);
        return VeloceDialog(
          icon: Icons.currency_exchange_rounded,
          title: 'Primary Currency',
          subtitle: 'Applies across all balances & charts',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((opt) {
              final selected = appState.currencySymbol == opt.$2;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: selected
                      ? VeloceColors.electricMint.withValues(alpha: 0.14)
                      : palette.surfaceLow,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    title: Text(
                      opt.$1,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                    trailing: selected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: palette.primaryText,
                            size: 20,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(opt.$2),
                  ),
                ),
              );
            }).toList(),
          ),
          cancelLabel: 'Close',
        );
      },
    );
    if (chosen != null) {
      appState.updateCurrencySymbol(chosen);
    }
  }

  void _showSummary(BuildContext context) {
    final sym = appState.currencySymbol;
    final palette = VelocePalette.of(context);
    showVeloceDialog<void>(
      context: context,
      builder: (context) => VeloceDialog(
        icon: Icons.summarize_rounded,
        title: 'Monthly Summary',
        subtitle: 'Live snapshot of your spending & splits',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SummaryRow(
              label: 'Total Spent',
              value: formatCurrency(appState.totalSpent, symbol: sym),
              valueColor: palette.onSurface,
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Remaining',
              value: formatCurrency(appState.remainingBalance, symbol: sym),
              valueColor: palette.primaryText,
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'Owed to you',
              value: formatCurrency(
                appState.totalOwedToYou,
                showPlus: true,
                symbol: sym,
              ),
              valueColor: palette.primaryText,
            ),
            const SizedBox(height: 8),
            _SummaryRow(
              label: 'You owe',
              value: '-${formatCurrency(appState.totalYouOwe, symbol: sym)}',
              valueColor: palette.secondaryText,
            ),
          ],
        ),
        confirmLabel: 'Done',
        onConfirm: () => Navigator.of(context).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final palette = VelocePalette.of(context);
        final strings = appState.strings;
        return Scaffold(
          appBar: AppBar(title: Text(strings.profileSettings)),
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
                                  child: appState.avatarUrl.isNotEmpty
                                      ? ClipOval(
                                          child: Image.network(
                                            appState.avatarUrl,
                                            width: 68,
                                            height: 68,
                                            fit: BoxFit.cover,
                                            loadingBuilder:
                                                (context, child, progress) {
                                              if (progress == null) return child;
                                              return SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(
                                                    palette.primaryText,
                                                  ),
                                                ),
                                              );
                                            },
                                            errorBuilder: (_, _, _) => Text(
                                              appState.userInitials,
                                              style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w700,
                                                color: palette.primaryText,
                                              ),
                                            ),
                                          ),
                                        )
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
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: () => _editUsername(context),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surfaceHigh,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '@${appState.username.isEmpty ? 'claim_username' : appState.username}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: palette.primaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 13,
                                    color: palette.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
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
                                  '${strings.healthScoreLabel} ${appState.healthScore}/100',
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
                      strings.preferences,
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
                            title: Text(strings.darkMode),
                            subtitle: Text(
                              appState.isDarkMode
                                  ? strings.veloceDark
                                  : strings.veloceLight,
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
                            title: Text(strings.monthlyBudgetCap),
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
                            title: Text(strings.primaryCurrency),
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
                            title: Text(strings.smartBillAlerts),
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
                            title: Text(strings.biometricLock),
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
                                title: Text(strings.autoCaptureUpi),
                                subtitle: const Text(
                                  'PhonePe, GPay, Paytm notifications',
                                  style: TextStyle(fontSize: 12),
                                ),
                                trailing: Text(
                                  enabled
                                      ? strings.enabledLabel
                                      : strings.enableLabel,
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
                                    title: Text(strings.sideFloatingShortcut),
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    FilledButton.tonalIcon(
                      onPressed: () => _showSummary(context),
                      icon: const Icon(Icons.summarize_outlined),
                      label: Text(strings.viewMonthlySummary),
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
                      label: Text(strings.signOut),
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = VelocePalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surfaceLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: palette.onSurfaceVariant),
          ),
          Text(
            value,
            style: VeloceTheme.tabularNumber.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

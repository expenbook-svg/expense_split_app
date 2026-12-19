import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';

class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  bool _cardFrozen = false;
  bool _contactless = true;
  bool _autoLock = true;

  @override
  Widget build(BuildContext context) {
    final sym = widget.appState.currencySymbol;
    final bottomClearance = MediaQuery.viewPaddingOf(context).bottom + 132;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomClearance),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cards & Wallets',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: VelocePalette.of(context).onSurface,
              ),
            ),
            SizedBox(height: 2),
            Text(
              '2 active cards, 1 wallet',
              style: TextStyle(
                fontSize: 13,
                color: VelocePalette.of(context).onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Veloce Black Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _cardFrozen
                  ? [VelocePalette.of(context).surfaceHigh, VelocePalette.of(context).surfaceLow]
                  : [const Color(0xFF1F2B28), const Color(0xFF13181D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _cardFrozen
                  ? VeloceColors.coral.withValues(alpha: 0.5)
                  : VeloceColors.electricMint.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Veloce Black',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: VelocePalette.of(context).onSurface,
                    ),
                  ),
                  Text(
                    '•••• 4821',
                    style: VeloceTheme.tabularNumber.copyWith(
                      fontSize: 13,
                      color: VelocePalette.of(context).onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Monthly Spend',
                style: TextStyle(
                  fontSize: 12,
                  color: VelocePalette.of(context).onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${sym}1,580.00',
                style: VeloceTheme.tabularNumber.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: _cardFrozen
                      ? VelocePalette.of(context).onSurfaceVariant
                      : VelocePalette.of(context).onSurface,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Limit ${sym}4,000',
                    style: TextStyle(
                      fontSize: 12,
                      color: VelocePalette.of(context).onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _cardFrozen = !_cardFrozen),
                    style: TextButton.styleFrom(
                      backgroundColor: VelocePalette.of(context).surfaceHigh,
                      foregroundColor: _cardFrozen
                          ? VelocePalette.of(context).primaryText
                          : VelocePalette.of(context).secondaryText,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(_cardFrozen ? 'Unfreeze Card' : 'Freeze Card'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        Text(
          'Accounts',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: VelocePalette.of(context).onSurface,
          ),
        ),
        const SizedBox(height: 10),
        _AccountTile(
          icon: Icons.account_balance_rounded,
          title: 'Chase Checking',
          subtitle: '••9014',
          amount: '${sym}4,820.50',
        ),
        const SizedBox(height: 10),
        _AccountTile(
          icon: Icons.account_balance_wallet_rounded,
          title: 'Digital Wallet',
          subtitle: 'Instant UPI',
          amount: '${sym}310.00',
        ),
        const SizedBox(height: 22),

        Text(
          'Controls',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: VelocePalette.of(context).onSurface,
          ),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: EdgeInsets.zero,
          borderRadius: 18,
          backgroundColor: VelocePalette.of(context).surfaceLow,
          child: Column(
            children: [
              SwitchListTile.adaptive(
                title: Text('Contactless Payments'),
                value: _contactless,
                activeTrackColor: VeloceColors.electricMint,
                onChanged: (v) => setState(() => _contactless = v),
              ),
              Divider(
                height: 1,
                color: VelocePalette.of(context).outlineVariant.withValues(alpha: 0.3),
              ),
              SwitchListTile.adaptive(
                title: Text('Auto-Lock at Monthly Cap'),
                value: _autoLock,
                activeTrackColor: VeloceColors.electricMint,
                onChanged: (v) => setState(() => _autoLock = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      backgroundColor: VelocePalette.of(context).surfaceLow,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: VelocePalette.of(context).surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: VelocePalette.of(context).primaryText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: VeloceTheme.tabularNumber.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: VelocePalette.of(context).onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

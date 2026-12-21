import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/veloce_theme.dart';
import '../widgets/glass_card.dart';
import 'auth_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.appState});

  final AppState appState;

  void _openAuth(BuildContext context, {required bool isSignUp}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthScreen(
          appState: appState,
          initialSignUp: isSignUp,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                      TextButton(
                        onPressed: appState.skipOnboarding,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            color: VelocePalette.of(context).onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Hero preview card inspired by Stitch Onboarding
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    borderRadius: 24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Safe-to-Spend',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: VelocePalette.of(context).onSurfaceVariant,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: VeloceColors.electricMint
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '68% left',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: VelocePalette.of(context).primaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '\$68.40',
                          style: VeloceTheme.tabularNumber.copyWith(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: VelocePalette.of(context).primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Daily limit on track',
                          style: TextStyle(
                            fontSize: 13,
                            color: VelocePalette.of(context).onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _PreviewBadge(
                                icon: Icons.notifications_active_rounded,
                                color: VeloceColors.coral,
                                title: 'Smart Alert',
                                subtitle: 'Dining -18%',
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: _PreviewBadge(
                                icon: Icons.local_fire_department_rounded,
                                color: VeloceColors.amberGold,
                                title: '14-Day Streak',
                                subtitle: 'Under budget',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  Text(
                    'Know What You Can Safely Spend Every Day',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: VelocePalette.of(context).onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Real-time daily limits, effortless bill splitting, and clear expense tracking built for everyday clarity.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: VelocePalette.of(context).onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),

                  FilledButton.icon(
                    onPressed: () => _openAuth(context, isSignUp: true),
                    icon: Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text('Get Started'),
                    iconAlignment: IconAlignment.end,
                    style: FilledButton.styleFrom(
                      backgroundColor: VeloceColors.electricMint,
                      foregroundColor: VeloceColors.onPrimaryContainer,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: const StadiumBorder(),
                      textStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _openAuth(context, isSignUp: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: VelocePalette.of(context).onSurface,
                      side: BorderSide(
                        color: VelocePalette.of(context).outlineVariant
                            .withValues(alpha: 0.7),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: const StadiumBorder(),
                      textStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text('I already have an account · Sign In'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  const _PreviewBadge({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: VelocePalette.of(context).surfaceLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: VelocePalette.of(context).outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: VelocePalette.of(context).onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: VelocePalette.of(context).onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/smart_setup_screen.dart';
import 'services/push_notification_service.dart';
import 'state/app_state.dart';
import 'theme/veloce_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState();
  await appState.loadPreferences();
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    appState.restoreAuthSession();
  } catch (_) {
    // Allows running on platforms/tests without Firebase native config.
  }
  runApp(ExpenseSplitApp(appState: appState));
}

class ExpenseSplitApp extends StatelessWidget {
  ExpenseSplitApp({
    super.key,
    AppState? appState,
    bool startAuthenticated = false,
  }) : appState = appState ?? AppState() {
    if (startAuthenticated) {
      this.appState.skipOnboarding();
    }
  }

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'Expense & Split',
          debugShowCheckedModeBanner: false,
          theme: VeloceTheme.light,
          darkTheme: VeloceTheme.dark,
          themeMode: appState.themeMode,
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    if (!appState.isAuthenticated) {
      return OnboardingScreen(
        key: const ValueKey('onboarding'),
        appState: appState,
      );
    }
    if (appState.needsSmartSetup) {
      return SmartSetupScreen(
        key: const ValueKey('smart_setup'),
        appState: appState,
      );
    }
    return HomeShell(
      key: const ValueKey('home_shell'),
      appState: appState,
    );
  }
}

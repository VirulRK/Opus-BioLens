import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/navigation/app_router.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_responsive.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/features/auth/screens/login_screen.dart';
import 'package:biolens/features/auth/screens/onboarding_screen.dart';
import 'package:biolens/shell/main_shell.dart';

void main() {
  runApp(const BioLensApp());
}

class BioLensApp extends StatefulWidget {
  const BioLensApp({super.key});

  @override
  State<BioLensApp> createState() => _BioLensAppState();
}

class _BioLensAppState extends State<BioLensApp> {
  final BioLensAppState _appState = BioLensAppState();
  bool _hasCompletedOnboarding = false;

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BioLens',
      debugShowCheckedModeBanner: false,
      theme: BioLensTheme.lightTheme,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: BioLensResponsive.clampedTextScaler(context),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      onGenerateRoute: (settings) =>
          AppRouter.onGenerateRoute(settings, _appState),
      home: _hasCompletedOnboarding
          ? LoginScreen(
              authState: _appState.auth,
              sessionState: _appState.session,
              onLoginSuccess: (ctx) {
                Navigator.pushReplacement(
                  ctx,
                  MaterialPageRoute<void>(
                    builder: (_) => MainShell(appState: _appState),
                  ),
                );
              },
            )
          : OnboardingScreen(
              onContinue: () {
                setState(() {
                  _hasCompletedOnboarding = true;
                });
              },
            ),
    );
  }
}

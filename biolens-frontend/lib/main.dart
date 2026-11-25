import 'package:flutter/material.dart';

import 'state/app_state.dart';
import 'theme/biolens_theme.dart';
import 'screens/onboarding_screen.dart';
// Note: You may not need to import main_shell.dart here anymore if LoginScreen handles the navigation
import 'screens/main_shell.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const BioLensApp());
}

class BioLensApp extends StatefulWidget {
  const BioLensApp({super.key});

  @override
  State<BioLensApp> createState() => _BioLensAppState();
}

class _BioLensAppState extends State<BioLensApp> {
  // If you are managing state globally here, you will need to pass this to LoginScreen
  final BioLensAppState _appState = BioLensAppState();
  bool _hasCompletedOnboarding = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BioLens',
      debugShowCheckedModeBanner: false,
      theme: BioLensTheme.lightTheme,
      home: _hasCompletedOnboarding
          // 1. Route to LoginScreen after onboarding finishes
          ? LoginScreen(appState: _appState)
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

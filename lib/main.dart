import 'package:flutter/material.dart';
import 'state/app_state.dart';
import 'theme/biolens_theme.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_shell.dart';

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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BioLens',
      debugShowCheckedModeBanner: false,
      theme: BioLensTheme.lightTheme,
      home: _hasCompletedOnboarding
          ? MainShell(appState: _appState)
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

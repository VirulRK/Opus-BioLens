import 'package:material_ui/material_ui.dart';

class OnboardingScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const OnboardingScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('BIOLENS'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onContinue,
              child: const Text('Go to my dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}

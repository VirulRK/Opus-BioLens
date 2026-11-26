import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/session_state.dart';

import '../state/auth_state.dart';

class LoginScreen extends StatelessWidget {
  final AuthState authState;
  final SessionState sessionState;
  final void Function(BuildContext context) onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.authState,
    required this.sessionState,
    required this.onLoginSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Welcome to BioLens'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => onLoginSuccess(context),
              child: const Text('Log In'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class AuthBrandHeader extends StatelessWidget {
  final bool isLogin;

  const AuthBrandHeader({super.key, required this.isLogin});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: BioLensColors.forest,
            borderRadius: BorderRadius.circular(BioLensRadii.xl),
            boxShadow: [
              BoxShadow(
                color: BioLensColors.forest.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(Icons.monitor_heart, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 24),
        Text(
          isLogin ? 'Welcome to BioLens' : 'Create Account',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: BioLensColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isLogin
              ? 'Your personal longitudinal health timeline.'
              : 'Join to start tracking your biomarkers.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            color: BioLensColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

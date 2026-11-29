import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class ChatStarterChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const ChatStarterChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(BioLensRadii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: BioLensShapes.superellipse(
            radius: BioLensRadii.md,
            side: const BorderSide(color: BioLensColors.border, width: 1.2),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_awesome,
              size: 14,
              color: BioLensColors.forest,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: BioLensColors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

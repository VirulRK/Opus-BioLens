import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class FamilyEmptySectionCard extends StatelessWidget {
  final String message;

  const FamilyEmptySectionCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 18,
          side: const BorderSide(color: BioLensColors.border, width: 1.1),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: BioLensColors.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: BioLensColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

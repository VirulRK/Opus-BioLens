import 'package:material_ui/material_ui.dart';

import '../theme/biolens_theme.dart';

/// Shared bottom-sheet drag handle and header row for consistent modal styling.
class BioLensModalHeader extends StatelessWidget {
  final String title;
  final IconData? icon;
  final VoidCallback onClose;
  final Widget? trailing;

  const BioLensModalHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: BioLensColors.border,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        const SizedBox(height: BioLensSpacing.lg),
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: BioLensColors.forest, size: 22),
              const SizedBox(width: BioLensSpacing.sm),
            ],
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ?trailing,
            IconButton(
              icon: const Icon(
                Icons.close_rounded,
                size: 22,
                color: BioLensColors.textMuted,
              ),
              onPressed: onClose,
            ),
          ],
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../theme/biolens_theme.dart';

/// Shared status pill badge for AI Analyzed, Failed, Optimal, and Review states.
class BioLensStatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  const BioLensStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  factory BioLensStatusBadge.aiAnalyzed() => const BioLensStatusBadge(
    label: 'AI Analyzed',
    backgroundColor: BioLensColors.mint,
    foregroundColor: BioLensColors.forest,
    icon: Icons.check_rounded,
  );

  factory BioLensStatusBadge.failed() => const BioLensStatusBadge(
    label: 'Failed',
    backgroundColor: BioLensColors.dangerLight,
    foregroundColor: BioLensColors.danger,
    icon: Icons.close_rounded,
  );

  factory BioLensStatusBadge.reviewCount(int count) => BioLensStatusBadge(
    label: count > 0 ? '$count Review' : 'Optimal',
    backgroundColor: count > 0
        ? BioLensColors.attentionLight
        : BioLensColors.mint,
    foregroundColor: count > 0 ? BioLensColors.attention : BioLensColors.forest,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(BioLensRadii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

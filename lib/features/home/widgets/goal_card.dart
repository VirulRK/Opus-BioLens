import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/health_goal_model.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class HealthGoalCard extends StatelessWidget {
  final HealthGoalModel goal;

  const HealthGoalCard({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BioLensColors.border, width: 1.2),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  goal.biomarkerName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 12),
                ),
                child: Text(
                  '${goal.progressPercent}% achieved',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: goal.progressFraction,
              minHeight: 8,
              backgroundColor: BioLensColors.mint,
              valueColor: const AlwaysStoppedAnimation<Color>(
                BioLensColors.forest,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Current: ${goal.currentValue.toInt()} ${goal.unit}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: BioLensColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Target: ${goal.targetValue.toInt()} ${goal.unit} (${goal.targetDate})',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.forest,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

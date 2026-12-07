import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/lab_report_model.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class SelectedReportTile extends StatelessWidget {
  final LabReportModel report;
  final VoidCallback onRemove;

  const SelectedReportTile({
    super.key,
    required this.report,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: BioLensRadii.lg,
          side: BorderSide(
            color: BioLensColors.forest.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
        shadows: BioLensShapes.subtleGreenHalo,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: ShapeDecoration(
                color: BioLensColors.mint,
                shape: BioLensShapes.superellipse(radius: 14),
              ),
              child: const Icon(
                Icons.description_rounded,
                color: BioLensColors.forest,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${report.date} • ${report.labName}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: BioLensColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(BioLensRadii.md),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: BioLensColors.scaffoldBackground,
                  shape: BoxShape.circle,
                  border: Border.all(color: BioLensColors.border),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: BioLensColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

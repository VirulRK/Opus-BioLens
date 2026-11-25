import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/home_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/biomarker_range_bar.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';

class AllBiomarkersModal extends StatefulWidget {
  final HomeState homeState;
  final ReportsStore reportsStore;

  const AllBiomarkersModal({
    super.key,
    required this.homeState,
    required this.reportsStore,
  });

  static void show(
    BuildContext context,
    HomeState homeState,
    ReportsStore reportsStore,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllBiomarkersModal(
          homeState: homeState,
          reportsStore: reportsStore,
        ),
      ),
    );
  }

  @override
  State<AllBiomarkersModal> createState() => _AllBiomarkersModalState();
}

class _AllBiomarkersModalState extends State<AllBiomarkersModal> {
  @override
  Widget build(BuildContext context) {
    final state = widget.homeState;
    final reportsWithBiomarkers = widget.reportsStore.reports
        .where((r) => r.biomarkers.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(22),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: BioLensColors.border),
                              boxShadow: BioLensShapes.subtleGreenHalo,
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "All Biomarkers",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: BioLensColors.forest,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              "Grouped by laboratory report",
                              style: TextStyle(
                                fontSize: 12.5,
                                color: BioLensColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 12),
                      ),
                      child: Text(
                        "${state.homePinnedBiomarkers.length} on Home",
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: BioLensColors.border, height: 1),

              // Scrollable 2-Column List Grouped by Report Name
              Expanded(
                child: reportsWithBiomarkers.isEmpty
                    ? const Center(
                        child: Text(
                          "No extracted biomarkers found in reports.",
                          style: TextStyle(
                            fontSize: 15,
                            color: BioLensColors.textMuted,
                          ),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
                        itemCount: reportsWithBiomarkers.length,
                        itemBuilder: (context, index) {
                          final report = reportsWithBiomarkers[index];
                          return _buildReportBiomarkerSection(
                            context,
                            state,
                            report,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportBiomarkerSection(
    BuildContext context,
    HomeState state,
    LabReportModel report,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BioLensColors.border, width: 1.2),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title: Report Name & Date
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${report.labName} • ${report.date}",
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: BioLensColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: ShapeDecoration(
                  color: BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 10),
                ),
                child: Text(
                  "${report.biomarkers.length} markers",
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2 Horizontally Grid of Biomarkers
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: report.biomarkers.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.88,
            ),
            itemBuilder: (context, idx) {
              final biomarker = report.biomarkers[idx];
              final isPinned = state.isHomeBiomarkerPinned(biomarker.name);

              return _buildInteractiveBiomarkerTile(state, biomarker, isPinned);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveBiomarkerTile(
    HomeState state,
    BiomarkerData biomarker,
    bool isPinned,
  ) {
    final bool isHigh = biomarker.isHigh;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPinned ? BioLensColors.forest : BioLensColors.border,
          width: isPinned ? 1.6 : 1.0,
        ),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top row: Name & Pin / Remove toggle
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  biomarker.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    state.toggleHomeBiomarkerPinned(biomarker.name);
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isPinned
                        ? BioLensColors.forest
                        : BioLensColors.scaffoldBackground,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPinned ? Icons.check_rounded : Icons.add_rounded,
                    size: 14,
                    color: isPinned ? Colors.white : BioLensColors.textMuted,
                  ),
                ),
              ),
            ],
          ),

          // Value and unit
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    biomarker.value.toString(),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: isHigh
                          ? BioLensColors.danger
                          : BioLensColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    biomarker.unit,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: BioLensColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                "Ref: ${biomarker.refIntervalText}",
                style: const TextStyle(
                  fontSize: 11,
                  color: BioLensColors.textMuted,
                ),
              ),
            ],
          ),

          // Range Bar
          BiomarkerRangeBar(
            currentValue: biomarker.value,
            refMin: biomarker.refMin,
            refMax: biomarker.refMax,
            isHigh: biomarker.isHigh,
            isLow: biomarker.isLow,
            trackHeight: 5,
            dotDiameter: 11,
          ),

          // Bottom Action: Pinned status indicator
          InkWell(
            onTap: () {
              setState(() {
                state.toggleHomeBiomarkerPinned(biomarker.name);
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: isPinned
                    ? BioLensColors.mint
                    : BioLensColors.borderLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  isPinned ? "✓ Showing on Home" : "+ Add to Home",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isPinned
                        ? BioLensColors.forest
                        : BioLensColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

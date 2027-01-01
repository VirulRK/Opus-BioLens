import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/navigation/app_router.dart';
import 'package:biolens/core/navigation/route_args.dart';
import 'package:biolens/core/state/reports_store.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/biomarker_range_bar.dart';
import 'package:biolens/core/widgets/trend_line_chart.dart';

import '../state/home_state.dart';
import '../widgets/all_biomarkers_modal.dart';
import '../widgets/goal_modal.dart';

class HomeTab extends StatefulWidget {
  final HomeState homeState;
  final ReportsStore reportsStore;

  const HomeTab({
    super.key,
    required this.homeState,
    required this.reportsStore,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  int _currentAiSummaryIndex = 0;
  late final PageController _aiSummaryController;

  @override
  void initState() {
    super.initState();
    _aiSummaryController = PageController();
  }

  @override
  void dispose() {
    _aiSummaryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.homeState, widget.reportsStore]),
      builder: (context, _) {
        final state = widget.homeState;
        final reports = widget.reportsStore.reports;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Horizontally Swipeable AI Health Summary Cards with bottom dot indicators
              _buildAiSummaryCarousel(context, reports),
              const SizedBox(height: 26),

              // 2. Key Biomarkers Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      "Key Biomarkers",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () => AllBiomarkersModal.show(
                      context,
                      state,
                      widget.reportsStore,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text(
                        "See All",
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Biomarker Widgets with Red Non-Healthy Zones, Needle Dot & Direct Removal
              _buildBiomarkersGrid(state, reports),
              const SizedBox(height: 28),

              // 3. Health Goals Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      "Health Goals",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => GoalSettingModal.show(
                      context,
                      state,
                      widget.reportsStore,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 14),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: BioLensColors.forest,
                          ),
                          SizedBox(width: 4),
                          Text(
                            "Set Goal",
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.forest,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Render all active goals
              ...state.goals.map(
                (g) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildGoalCard(g),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Longitudinal Biomarker Trajectory
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      "Biomarker Trajectory",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () =>
                        _showTrajectoryManagementModal(context, state, reports),
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text(
                        "See All",
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Biomarker Selector Chips (Placed outside the card, dynamically from state)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: state.trajectoryBiomarkers.map((name) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _buildBiomarkerChip(name, state),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // Trajectory Graph Card with Soft Palette Gradient & Halo
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      BioLensColors.surfaceSoft,
                      BioLensColors.surfaceTinted,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: BioLensColors.border, width: 1.2),
                  boxShadow: BioLensShapes.subtleGreenHalo,
                ),
                child: TrendLineChartWidget(
                  biomarkerName: state.selectedPinnedBiomarker,
                  reports: reports,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- 1. Horizontally Swipeable AI Health Summary Cards with bottom dot indicators ---
  Widget _buildAiSummaryCarousel(
    BuildContext context,
    List<LabReportModel> reports,
  ) {
    if (reports.isEmpty) return const SizedBox.shrink();

    final List<_AiSummaryCardItem> cards = [
      if (reports.isNotEmpty)
        _AiSummaryCardItem(
          categoryTag: "METABOLIC & LIPID SUMMARY",
          headline: "Your metabolic markers show an upward trend in Fasting Glucose since your last lab visit.",
          keyInsight: "Fasting Blood Glucose (115 mg/dL) & LDL (142 mg/dL) are moderately above standard interval.",
          dietTip: "Replace white rice with red nadu rice and reduce thick coconut milk.",
          report: reports[0],
        ),
      if (reports.length > 1)
        _AiSummaryCardItem(
          categoryTag: "GLYCEMIC & BLOOD COUNT",
          headline: "Fasting glucose measured at 108 mg/dL; red blood cell & hemoglobin vitality are strong.",
          keyInsight: "Platelet & red cell indices are optimal; glucose is moving closer to target normal range.",
          dietTip: "Incorporate cinnamon tea and 15-minute walks after morning meals.",
          report: reports[1],
        ),
      if (reports.length > 2)
        _AiSummaryCardItem(
          categoryTag: "CARDIOVASCULAR HEALTH",
          headline: "hs-CRP level is 1.1 mg/L, indicating low systemic inflammation and strong cardiac protection.",
          keyInsight: "High-sensitivity CRP falls comfortably within the low-risk threshold (< 3.0 mg/L).",
          dietTip: "Maintain dietary omega-3s with roasted flaxseeds and fresh leafy greens.",
          report: reports[2],
        ),
      if (reports.length > 3)
        _AiSummaryCardItem(
          categoryTag: "THYROID & HEPATIC PANEL",
          headline: "Thyroid-stimulating hormone (2.1 uIU/mL) and liver enzyme clearance are in perfect balance.",
          keyInsight: "Optimal endocrine stability and liver filtration biomarkers across all 5 clinical parameters.",
          dietTip: "Ensure adequate dietary iodine from seafood and maintain hydration.",
          report: reports[3],
        ),
    ];

    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.35);

    return Column(
      children: [
        SizedBox(
          height: (295 * textScale).clamp(295.0, 380.0),
          child: PageView.builder(
            controller: _aiSummaryController,
            itemCount: cards.length,
            onPageChanged: (index) {
              setState(() {
                _currentAiSummaryIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final card = cards[index];
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
                decoration: ShapeDecoration(
                  color: BioLensColors.forest,
                  shape: BioLensShapes.superellipse(radius: 28),
                  shadows: [
                    BoxShadow(
                      color: BioLensColors.forest.withValues(alpha: 0.32),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Tag Badge & Top-Right Action Arrow (Navigates to specific report detail page)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  card.categoryTag,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              AppRoutes.reportDetail,
                              arguments: ReportDetailArgs(report: card.report),
                            );
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Main Headline
                    Text(
                      card.headline,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18.5,
                        fontWeight: FontWeight.w900,
                        height: 1.32,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Real-World Action Plan / Tip (Shortened technical details, fully visible on card)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: ShapeDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BioLensShapes.superellipse(radius: 14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.tips_and_updates_outlined,
                            color: Colors.white,
                            size: 17,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Action Plan: ${card.dietTip}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Small Dot Structure at bottom of the card to identify which card user is viewing
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(cards.length, (dotIdx) {
                        final isSel = dotIdx == _currentAiSummaryIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isSel ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSel
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // --- 2. Key Biomarkers Widgets (2-Column Grid with Direct Removal & Palette Tint) ---
  Widget _buildBiomarkersGrid(HomeState state, List<LabReportModel> reports) {
    final Map<String, BiomarkerData> allAvailableBiomarkers = {};
    for (final report in reports) {
      for (final b in report.biomarkers) {
        allAvailableBiomarkers.putIfAbsent(b.name, () => b);
      }
    }

    // Default fallback readings if report data is empty
    allAvailableBiomarkers.putIfAbsent(
      "Glucose",
      () => BiomarkerData(
        name: "Glucose",
        value: 115,
        unit: "mg/dL",
        refMin: 70,
        refMax: 99,
        refIntervalText: "70–99",
        isHigh: true,
      ),
    );
    allAvailableBiomarkers.putIfAbsent(
      "25-OH Vitamin D",
      () => BiomarkerData(
        name: "25-OH Vitamin D",
        value: 34,
        unit: "ng/mL",
        refMin: 30,
        refMax: 100,
        refIntervalText: "30–100",
      ),
    );
    allAvailableBiomarkers.putIfAbsent(
      "LDL Cholesterol",
      () => BiomarkerData(
        name: "LDL Cholesterol",
        value: 142,
        unit: "mg/dL",
        refMin: 0,
        refMax: 129,
        refIntervalText: "0–129",
        isHigh: true,
      ),
    );
    allAvailableBiomarkers.putIfAbsent(
      "Hemoglobin (Hb)",
      () => BiomarkerData(
        name: "Hemoglobin (Hb)",
        value: 14.8,
        unit: "g/dL",
        refMin: 13.5,
        refMax: 17.5,
        refIntervalText: "13.5–17.5",
      ),
    );

    // Filter to pinned biomarkers
    final List<BiomarkerData> pinnedData = [];
    for (final name in state.homePinnedBiomarkers) {
      final match = allAvailableBiomarkers.entries.firstWhere(
        (e) =>
            e.key.toLowerCase().contains(name.toLowerCase()) ||
            name.toLowerCase().contains(e.key.toLowerCase()),
        orElse: () => MapEntry(
          name,
          BiomarkerData(
            name: name,
            value: 115,
            unit: "mg/dL",
            refMin: 70,
            refMax: 99,
            refIntervalText: "70–99",
          ),
        ),
      );
      pinnedData.add(match.value);
    }

    final textScale = MediaQuery.textScalerOf(context)
        .scale(1.0)
        .clamp(1.0, 1.35);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pinnedData.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: (164 * textScale).clamp(164.0, 218.0),
      ),
      itemBuilder: (context, index) {
        final b = pinnedData[index];
        return _buildBiomarkerCard(
          name: b.name,
          value: b.value,
          valueText: b.value % 1 == 0
              ? b.value.toInt().toString()
              : b.value.toString(),
          unit: b.unit,
          refMin: b.refMin,
          refMax: b.refMax,
          refText: b.refIntervalText,
          statusColor: b.isHigh ? BioLensColors.danger : BioLensColors.forest,
          statusLabel: b.isHigh ? "High" : "Optimal",
          isHigh: b.isHigh,
        );
      },
    );
  }

  Widget _buildBiomarkerCard({
    required String name,
    required double value,
    required String valueText,
    required String unit,
    required double refMin,
    required double refMax,
    required String refText,
    required Color statusColor,
    required String statusLabel,
    required bool isHigh,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isHigh
              ? [BioLensColors.dangerSurface, BioLensColors.dangerSurface]
              : [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isHigh
              ? BioLensColors.danger.withValues(alpha: 0.35)
              : BioLensColors.border,
          width: isHigh ? 1.4 : 1.2,
        ),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Row: Square color dot + Name + Status Label (Without direct removal crosshair)
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: ShapeDecoration(
                  color: isHigh
                      ? BioLensColors.dangerLight
                      : BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 8),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isHigh ? BioLensColors.danger : BioLensColors.forest,
                  ),
                ),
              ),
            ],
          ),

          // Big value number & unit
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      valueText,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: isHigh
                            ? BioLensColors.danger
                            : BioLensColors.textPrimary,
                        letterSpacing: -0.6,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      unit,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: BioLensColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Text(
                "Ref: $refText",
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: BioLensColors.textMuted,
                ),
              ),
            ],
          ),

          // Biomarker Range Bar with Red Non-Healthy Zones & Current Amount Dot
          BiomarkerRangeBar(
            currentValue: value,
            refMin: refMin,
            refMax: refMax,
            isHigh: isHigh,
            trackHeight: 6,
            dotDiameter: 12,
          ),
        ],
      ),
    );
  }

  // --- 3. Health Goal Card with Palette Tint & Halo ---
  Widget _buildGoalCard(HealthGoalModel goal) {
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
                  "${goal.progressPercent}% achieved",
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

          // Progress indicator with superellipse ends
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
                  "Current: ${goal.currentValue.toInt()} ${goal.unit}",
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
                  "Target: ${goal.targetValue.toInt()} ${goal.unit} (${goal.targetDate})",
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

  Widget _buildBiomarkerChip(String name, HomeState state) {
    final isSelected = state.selectedPinnedBiomarker == name;
    return InkWell(
      onTap: () => state.setPinnedBiomarker(name),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(
          color: isSelected
              ? BioLensColors.forest
              : BioLensColors.scaffoldBackground,
          shape: BioLensShapes.superellipse(
            radius: 16,
            side: BorderSide(
              color: isSelected ? BioLensColors.forest : BioLensColors.border,
              width: 1.2,
            ),
          ),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : BioLensColors.textPrimary,
          ),
        ),
      ),
    );
  }

  void _showTrajectoryManagementModal(
    BuildContext context,
    HomeState state,
    List<LabReportModel> reports,
  ) {
    final Set<String> availableBiomarkers = {};
    for (final report in reports) {
      for (final b in report.biomarkers) {
        availableBiomarkers.add(b.name);
      }
    }
    availableBiomarkers.addAll([
      "Fasting Blood Glucose",
      "LDL Cholesterol",
      "HDL Cholesterol",
      "Triglycerides",
      "Hemoglobin",
      "25-OH Vitamin D",
      "HbA1c",
      "TSH",
      "ALT (SGPT)",
      "Platelets",
    ]);

    final Map<String, List<String>> clinicalCategories = {
      "Lipid Profile": ["LDL Cholesterol", "HDL Cholesterol", "Triglycerides"],
      "Metabolic Panel": ["Fasting Blood Glucose", "HbA1c"],
      "Full Blood Count": ["Hemoglobin", "Platelets"],
      "Thyroid & Liver": ["TSH", "ALT (SGPT)"],
      "Vitamins & Minerals": ["25-OH Vitamin D"],
    };
    String selectedCategory = "Lipid Profile";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final mediaQuery = MediaQuery.of(ctx);
          final currentReports = state.getTrajectoryReportsFor(
            state.selectedPinnedBiomarker,
            reports,
          );

          return Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.90,
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                mediaQuery.viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: BioLensColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            "Biomarker Trajectory",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: BioLensColors.textMuted,
                          ),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 1. Active Trajectory Graphs (with Remove functionality)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Active Graphs",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        Text(
                          "${state.trajectoryBiomarkers.length} tracked",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: BioLensColors.forest,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: state.trajectoryBiomarkers.map((name) {
                        final isSel = state.selectedPinnedBiomarker == name;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: ShapeDecoration(
                            color: isSel
                                ? BioLensColors.forest
                                : BioLensColors.scaffoldBackground,
                            shape: BioLensShapes.superellipse(
                              radius: 14,
                              side: BorderSide(
                                color: isSel
                                    ? BioLensColors.forest
                                    : BioLensColors.border,
                                width: 1.2,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () {
                                  state.setPinnedBiomarker(name);
                                  setModalState(() {});
                                },
                                child: Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSel
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSel
                                        ? Colors.white
                                        : BioLensColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (state.trajectoryBiomarkers.length > 1) ...[
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () {
                                    state.removeTrajectoryBiomarker(name);
                                    setModalState(() {});
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: isSel
                                        ? Colors.white.withValues(alpha: 0.8)
                                        : BioLensColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),

                    // 2. Suggested Clinical Categories (Consolidated with all suggested biomarkers)
                    const Text(
                      "Suggested Clinical Categories",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: clinicalCategories.keys.map((catKey) {
                          final isCatActive = selectedCategory == catKey;
                          final IconData icon = catKey == "Metabolic Panel"
                              ? Icons.water_drop_outlined
                              : (catKey == "Lipid Profile"
                                    ? Icons.favorite_border_rounded
                                    : (catKey == "Full Blood Count"
                                          ? Icons.bloodtype_outlined
                                          : (catKey == "Thyroid & Liver"
                                                ? Icons
                                                      .medical_services_outlined
                                                : Icons.spa_outlined)));
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () {
                                setModalState(() {
                                  selectedCategory = catKey;
                                });
                                final bList = clinicalCategories[catKey] ?? [];
                                for (final b in bList) {
                                  state.addTrajectoryBiomarker(b);
                                }
                                if (bList.isNotEmpty) {
                                  state.setPinnedBiomarker(bList.first);
                                  final matchedReports = reports
                                      .where(
                                        (r) =>
                                            r.title.toLowerCase().contains(
                                              catKey
                                                  .toLowerCase()
                                                  .split(' ')
                                                  .first,
                                            ) ||
                                            r.title.toLowerCase().contains(
                                              bList.first
                                                  .toLowerCase()
                                                  .split(' ')
                                                  .first,
                                            ),
                                      )
                                      .map((r) => r.id)
                                      .toList();
                                  state.setTrajectoryReportsFor(
                                    bList.first,
                                    matchedReports.isNotEmpty
                                        ? matchedReports
                                        : reports.map((r) => r.id).toList(),
                                  );
                                }
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: ShapeDecoration(
                                  color: isCatActive
                                      ? BioLensColors.forest
                                      : BioLensColors.surfaceTinted,
                                  shape: BioLensShapes.superellipse(
                                    radius: 16,
                                    side: BorderSide(
                                      color: isCatActive
                                          ? BioLensColors.forest
                                          : BioLensColors.forest.withValues(
                                              alpha: 0.2,
                                            ),
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      icon,
                                      size: 16,
                                      color: isCatActive
                                          ? Colors.white
                                          : BioLensColors.forest,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      catKey,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: isCatActive
                                            ? FontWeight.w800
                                            : FontWeight.w700,
                                        color: isCatActive
                                            ? Colors.white
                                            : BioLensColors.forest,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Biomarkers of the selected clinical category
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: ShapeDecoration(
                        color: BioLensColors.surfaceSoft,
                        shape: BioLensShapes.superellipse(
                          radius: 16,
                          side: const BorderSide(color: BioLensColors.border),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  "$selectedCategory Biomarkers",
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: BioLensColors.textSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Tap to add / pin",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: BioLensColors.forest.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                (clinicalCategories[selectedCategory] ?? [])
                                    .map((bName) {
                                      final isTracked = state
                                          .trajectoryBiomarkers
                                          .contains(bName);
                                      final isPinned =
                                          state.selectedPinnedBiomarker ==
                                          bName;
                                      return InkWell(
                                        onTap: () {
                                          if (!isTracked) {
                                            state.addTrajectoryBiomarker(bName);
                                          }
                                          state.setPinnedBiomarker(bName);
                                          setModalState(() {});
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: ShapeDecoration(
                                            color: isPinned
                                                ? BioLensColors.forest
                                                : (isTracked
                                                      ? BioLensColors.mint
                                                      : Colors.white),
                                            shape: BioLensShapes.superellipse(
                                              radius: 12,
                                              side: BorderSide(
                                                color: isPinned
                                                    ? BioLensColors.forest
                                                    : (isTracked
                                                          ? BioLensColors.forest
                                                                .withValues(
                                                                  alpha: 0.4,
                                                                )
                                                          : BioLensColors
                                                                .border),
                                                width: 1.1,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isPinned
                                                    ? Icons.check_circle_rounded
                                                    : (isTracked
                                                          ? Icons.check_rounded
                                                          : Icons.add_rounded),
                                                size: 13,
                                                color: isPinned
                                                    ? Colors.white
                                                    : (isTracked
                                                          ? BioLensColors.forest
                                                          : BioLensColors
                                                                .textMuted),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                bName,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight:
                                                      isPinned || isTracked
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                  color: isPinned
                                                      ? Colors.white
                                                      : (isTracked
                                                            ? BioLensColors
                                                                  .forest
                                                            : BioLensColors
                                                                  .textPrimary),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    })
                                    .toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 3. Select Relevant Reports for Active Graph
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            "Reports for ${state.selectedPinnedBiomarker}",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          "${currentReports.length} of ${reports.length} reports",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: BioLensColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...reports.map((report) {
                      final isSelected = currentReports.contains(report.id);
                      return InkWell(
                        onTap: () {
                          final updated = List<String>.from(currentReports);
                          if (isSelected) {
                            if (updated.length > 1) {
                              updated.remove(report.id);
                            }
                          } else {
                            updated.add(report.id);
                          }
                          state.setTrajectoryReportsFor(
                            state.selectedPinnedBiomarker,
                            updated,
                          );
                          setModalState(() {});
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: ShapeDecoration(
                            color: isSelected
                                ? BioLensColors.surfaceTinted
                                : Colors.white,
                            shape: BioLensShapes.superellipse(
                              radius: 16,
                              side: BorderSide(
                                color: isSelected
                                    ? BioLensColors.forest
                                    : BioLensColors.border,
                                width: isSelected ? 1.3 : 1.0,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: isSelected
                                    ? BioLensColors.forest
                                    : BioLensColors.textMuted,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      report.title,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? BioLensColors.forest
                                            : BioLensColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      "${report.date} • ${report.labName}",
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: BioLensColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AiSummaryCardItem {
  final String categoryTag;
  final String headline;
  final String keyInsight;
  final String dietTip;
  final LabReportModel report;

  const _AiSummaryCardItem({
    required this.categoryTag,
    required this.headline,
    required this.keyInsight,
    required this.dietTip,
    required this.report,
  });
}

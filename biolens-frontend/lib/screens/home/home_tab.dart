import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';
import '../../widgets/trend_line_chart.dart';
import 'goal_modal.dart';
import '../reports/report_detail_screen.dart';

class HomeTab extends StatefulWidget {
  final BioLensAppState appState;

  const HomeTab({super.key, required this.appState});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  bool _mealTipsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final goal = state.goal;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Quick Health Summary Row (3 Cards)
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  title: "REPORTS",
                  titleIcon: Icons.description_outlined,
                  mainText: "12 Stored",
                  subText: "Last: 14 Oct 2026",
                  iconColor: BioLensColors.primary,
                  badgeBg: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  title: "NORMAL",
                  titleIcon: Icons.check_circle_outline,
                  mainText: "18 Markers",
                  subText: "Within Range",
                  iconColor: BioLensColors.success,
                  badgeBg: Colors.white,
                  textColor: BioLensColors.primaryDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  title: "ATTENTION",
                  titleIcon: Icons.warning_amber_rounded,
                  mainText: "2 Above",
                  subText: "Glucose, LDL",
                  iconColor: BioLensColors.warning,
                  badgeBg: BioLensColors.attentionLight,
                  textColor: BioLensColors.attention,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Longitudinal AI Insight Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BioLensColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Badge
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 14,
                      color: BioLensColors.warning,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      "Longitudinal AI Insight (Last 3 Reports)",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: BioLensColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Main Insight Headline
                const Text(
                  "Upward Trend Detected in Fasting Glucose",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                // Action Buttons Row: Meal Tips Dropdown & Open Report
                Row(
                  children: [
                    InkWell(
                      onTap: () {
                        setState(() {
                          _mealTipsExpanded = !_mealTipsExpanded;
                        });
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: BioLensColors.mintBackground,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: Row(
                          children: [
                            const Text("🥗", style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            const Text(
                              "Meal Tips & Why",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: BioLensColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              _mealTipsExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 16,
                              color: BioLensColors.textPrimary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ReportDetailScreen(
                              report: state.reports.first,
                              appState: state,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BioLensColors.primaryDark,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Text(
                            "Open Report",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 14),
                        ],
                      ),
                    ),
                  ],
                ),

                // Collapsible Meal Tips Details
                if (_mealTipsExpanded) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BioLensColors.mintBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: BioLensColors.border),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "• Sri Lankan Meal Swap: Replace polished white rice with red nadu rice or kurakkan pittu.",
                          style: TextStyle(
                            fontSize: 12,
                            color: BioLensColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "• Healthy Fats: Reduce coconut milk in curries; opt for tempered spices and more gotukola mallum.",
                          style: TextStyle(
                            fontSize: 12,
                            color: BioLensColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "• Clinical Advice: Discuss an HbA1c test with your doctor during your next scheduled consult.",
                          style: TextStyle(
                            fontSize: 12,
                            color: BioLensColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Goals & Pinned Biomarker Trend Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BioLensColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card Header & Set Goal Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.adjust_rounded,
                              size: 16,
                              color: BioLensColors.primary,
                            ),
                            SizedBox(width: 6),
                            Text(
                              "Goals & Pinned Biomarker Trend",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: BioLensColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Auto-updates via OCR when new reports arrive",
                          style: TextStyle(
                            fontSize: 11,
                            color: BioLensColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: () => GoalSettingModal.show(context, state),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: BioLensColors.mintBackground,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: BioLensColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              "+ Set Goal",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: BioLensColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Pinned Biomarker Selector Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildBiomarkerChip("Fasting Blood Glucose", state),
                      const SizedBox(width: 8),
                      _buildBiomarkerChip("LDL Cholesterol", state),
                      const SizedBox(width: 8),
                      _buildBiomarkerChip("Hemoglobin", state),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Reusable Trend Line Chart
                const TrendLineChartWidget(),
                const SizedBox(height: 14),

                // Health Goal Progress Bar
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: BioLensColors.mintBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Goal: ${goal.biomarkerName} ≤ ${goal.targetValue.toInt()} ${goal.unit}",
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                          Text(
                            "${goal.progressPercent}% to goal",
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: goal.progressFraction,
                          minHeight: 10,
                          backgroundColor: const Color(0xFFCDE8DC),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            BioLensColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Start: ${goal.startValue.toInt()}",
                            style: const TextStyle(
                              fontSize: 11,
                              color: BioLensColors.textMuted,
                            ),
                          ),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 11,
                                color: BioLensColors.textMuted,
                              ),
                              children: [
                                const TextSpan(text: "Current: "),
                                TextSpan(
                                  text:
                                      "${goal.currentValue.toInt()} ${goal.unit}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: BioLensColors.warning,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            "Target: ≤ ${goal.targetValue.toInt()} (${goal.targetDate})",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: BioLensColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required IconData titleIcon,
    required String mainText,
    required String subText,
    required Color iconColor,
    required Color badgeBg,
    Color? textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.textMuted,
                  letterSpacing: 0.5,
                ),
              ),
              Icon(titleIcon, size: 14, color: iconColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            mainText,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: textColor ?? BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subText,
            style: const TextStyle(
              fontSize: 10,
              color: BioLensColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBiomarkerChip(String name, BioLensAppState state) {
    final bool isSelected = state.selectedPinnedBiomarker == name;
    return InkWell(
      onTap: () => state.setPinnedBiomarker(name),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? BioLensColors.primaryDark
              : BioLensColors.mintBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? BioLensColors.primaryDark
                : BioLensColors.border,
          ),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : BioLensColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

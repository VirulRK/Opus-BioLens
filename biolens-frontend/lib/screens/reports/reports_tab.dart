import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';
import 'upload_report_modal.dart';
import 'report_detail_screen.dart';

class ReportsTab extends StatefulWidget {
  final BioLensAppState appState;

  const ReportsTab({super.key, required this.appState});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  String _selectedFilter = "All Reports";
  String _searchQuery = "";
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    // Filter reports based on query & chips
    final filteredReports = state.reports.where((report) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matches =
            report.title.toLowerCase().contains(q) ||
            report.labName.toLowerCase().contains(q) ||
            report.biomarkers.any((b) => b.name.toLowerCase().contains(q));
        if (!matches) return false;
      }

      if (_selectedFilter == "Needs Attention") {
        return report.abnormalCount > 0;
      } else if (_selectedFilter == "Lab Delivered") {
        return report.source == "Lab Delivered";
      }
      return true;
    }).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Title & + Upload Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Reports Timeline",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "Chronological laboratory records & AI insights",
                    style: TextStyle(
                      fontSize: 11,
                      color: BioLensColors.textMuted,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () {
                  if (state.isViewOnlyMode) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "🔒 Upload is restricted in View-Only caregiver mode.",
                        ),
                        backgroundColor: BioLensColors.warning,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  } else {
                    UploadReportModal.show(context, state);
                  }
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text(
                  "Upload",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.primaryDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: BioLensColors.border),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: const InputDecoration(
                hintText: "Search by test, biomarker (Glucose), or lab...",
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: BioLensColors.textMuted,
                ),
                prefixIcon: Icon(
                  Icons.search,
                  size: 18,
                  color: BioLensColors.textMuted,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Filter Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip("All Reports"),
                const SizedBox(width: 8),
                _buildFilterChip(
                  "Needs Attention",
                  icon: Icons.warning_amber_rounded,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  "Lab Delivered",
                  icon: Icons.local_hospital_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Timeline Feed with Vertical Timeline Connector Line
          Stack(
            children: [
              // Continuous Vertical Timeline Line
              Positioned(
                left: 14,
                top: 20,
                bottom: 20,
                child: Container(width: 2, color: const Color(0xFFC7EDE0)),
              ),

              // Timeline Items
              Column(
                children: filteredReports
                    .map((report) => _buildTimelineCard(context, report))
                    .toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(BuildContext context, LabReportModel report) {
    final bool isAbnormal = report.abnormalCount > 0;
    final dotColor = isAbnormal ? BioLensColors.warning : BioLensColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline Node Dot
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(top: 24, right: 12),
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),

          // Report Card
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: BioLensColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date & Source Badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        report.date,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: BioLensColors.mintBackground,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: Row(
                          children: [
                            Text(
                              report.source == "Lab Delivered" ? "🏥 " : "📤 ",
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              report.source,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: BioLensColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Title & Lab
                  Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    report.labName,
                    style: const TextStyle(
                      fontSize: 11,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Highlights & Action Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isAbnormal
                              ? BioLensColors.attentionLight
                              : BioLensColors.successLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isAbnormal
                                ? BioLensColors.warning.withValues(alpha: 0.4)
                                : BioLensColors.success.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          isAbnormal
                              ? "⚠️ ${report.abnormalCount} Above Reference Range"
                              : "✅ All ${report.totalBiomarkers} Normal",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isAbnormal
                                ? BioLensColors.attention
                                : BioLensColors.success,
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ReportDetailScreen(
                                report: report,
                                appState: widget.appState,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BioLensColors.primaryDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              "Open",
                              style: TextStyle(
                                fontSize: 12,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, {IconData? icon}) {
    final bool isSelected = _selectedFilter == label;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = label;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? BioLensColors.primaryDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? BioLensColors.primaryDark
                : BioLensColors.border,
          ),
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : BioLensColors.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : BioLensColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/reports_filter_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/swipe_reveal_remove.dart';
import 'package:biolens/core/widgets/trend_line_chart.dart';

import 'upload_report_modal.dart';
import 'report_detail_screen.dart';

class ReportsTab extends StatefulWidget {
  final ReportsStore reportsStore;
  final ReportsFilterState filterState;
  final bool isViewOnly;
  final VoidCallback onShareWithDoctor;
  final ValueChanged<String> onAskAiWithContext;

  const ReportsTab({
    super.key,
    required this.reportsStore,
    required this.filterState,
    this.isViewOnly = false,
    required this.onShareWithDoctor,
    required this.onAskAiWithContext,
  });

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  bool _showAllReports = false;
  late final TextEditingController _searchController;
  final _searchFocusNode = FocusNode();

  String get _selectedFilter => widget.filterState.selectedFilter;
  String get _searchQuery => widget.filterState.searchQuery;

  // Categorized suggestions for the vertical + horizontal menu
  final List<Map<String, dynamic>> _biomarkerSuggestions = [
    {"label": "Fasting Glucose", "icon": Icons.water_drop_outlined},
    {"label": "HbA1c", "icon": Icons.bloodtype_outlined},
    {"label": "Lipid Panel", "icon": Icons.favorite_outline_rounded},
    {"label": "Cholesterol", "icon": Icons.monitor_heart_outlined},
    {"label": "Vitamin D", "icon": Icons.wb_sunny_outlined},
    {"label": "Thyroid TSH", "icon": Icons.healing_outlined},
    {"label": "Hemoglobin", "icon": Icons.opacity_rounded},
  ];

  final List<Map<String, dynamic>> _labSuggestions = [
    {"label": "Asiri Health", "icon": Icons.local_hospital_outlined},
    {"label": "Nawaloka", "icon": Icons.business_outlined},
    {"label": "Lanka Hospitals", "icon": Icons.medical_services_outlined},
    {"label": "Durdans Hospital", "icon": Icons.domain_rounded},
  ];

  final List<Map<String, dynamic>> _statusSuggestions = [
    {"label": "All Reports", "icon": Icons.list_alt_rounded},
    {"label": "Needs Attention", "icon": Icons.warning_amber_rounded},
    {"label": "Lab Delivered", "icon": Icons.verified_outlined},
    {"label": "AI Analyzed", "icon": Icons.auto_awesome_rounded},
  ];

  void _onExternalStateChanged() {
    if (!mounted) return;
    if (_searchController.text != widget.filterState.searchQuery) {
      _searchController.text = widget.filterState.searchQuery;
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.filterState.searchQuery,
    );
    widget.filterState.addListener(_onExternalStateChanged);
    widget.reportsStore.addListener(_onExternalStateChanged);
    _searchFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant ReportsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterState != widget.filterState) {
      oldWidget.filterState.removeListener(_onExternalStateChanged);
      widget.filterState.addListener(_onExternalStateChanged);
    }
    if (oldWidget.reportsStore != widget.reportsStore) {
      oldWidget.reportsStore.removeListener(_onExternalStateChanged);
      widget.reportsStore.addListener(_onExternalStateChanged);
    }
  }

  @override
  void dispose() {
    widget.filterState.removeListener(_onExternalStateChanged);
    widget.reportsStore.removeListener(_onExternalStateChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool _isWithinLast7Days(LabReportModel report) {
    final d = parseBioLensDate(report.date);
    if (d == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    return diff >= 0 && diff <= 7;
  }

  String _getChronologicalGroup(LabReportModel report) {
    final d = parseBioLensDate(report.date);
    if (d == null) return "Older Archives";
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff >= 0 && diff <= 7) {
      return "Last 7 days";
    } else if (diff > 7 && diff <= 30) {
      return "Last 30 days";
    } else {
      const monthNames = [
        "",
        "January",
        "February",
        "March",
        "April",
        "May",
        "June",
        "July",
        "August",
        "September",
        "October",
        "November",
        "December",
      ];
      return "${monthNames[d.month]} ${d.year}";
    }
  }

  void _onSelectSuggestion(String suggestion) {
    if (_selectedFilter == suggestion) {
      widget.filterState.setFilter("All Reports");
      widget.filterState.clearSearch();
      _searchController.clear();
    } else {
      widget.filterState.setFilter(suggestion);
      // Do not force search query text if it's a category/status filter
      if (_statusSuggestions.any((s) => s["label"] == suggestion)) {
        widget.filterState.clearSearch();
        _searchController.clear();
      } else {
        widget.filterState.setSearchQuery(suggestion);
        _searchController.text = suggestion;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.reportsStore;
    final bool isSearchActive =
        _searchFocusNode.hasFocus || _searchQuery.isNotEmpty;

    // Filter reports based on query & selected filter
    final allFilteredReports = state.reports.where((report) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matches =
            report.title.toLowerCase().contains(q) ||
            report.labName.toLowerCase().contains(q) ||
            report.source.toLowerCase().contains(q) ||
            report.biomarkers.any((b) => b.name.toLowerCase().contains(q));
        if (!matches) return false;
      }

      if (_selectedFilter == "Needs Attention") {
        if (report.abnormalCount <= 0) return false;
      } else if (_selectedFilter == "Lab Delivered") {
        if (report.source != "Lab Delivered") return false;
      } else if (_selectedFilter == "AI Analyzed") {
        if (!report.isAiAnalyzed) return false;
      } else if (_selectedFilter != "All Reports") {
        final f = _selectedFilter.toLowerCase();
        final matches =
            report.title.toLowerCase().contains(f) ||
            report.labName.toLowerCase().contains(f) ||
            report.biomarkers.any((b) => b.name.toLowerCase().contains(f));
        if (!matches) return false;
      }
      return true;
    }).toList();

    // Default view: Reports in last 7 days, falling back to recent reports when none fall in last 7 days
    final reportsInLast7Days = allFilteredReports
        .where(_isWithinLast7Days)
        .toList();
    final bool hasRecent7Days = reportsInLast7Days.isNotEmpty;
    final recentFallback = hasRecent7Days
        ? reportsInLast7Days
        : allFilteredReports.take(3).toList();
    final bool displayAllGrouped =
        _showAllReports ||
        _searchQuery.isNotEmpty ||
        _selectedFilter != "All Reports";
    final displayedReports = displayAllGrouped
        ? allFilteredReports
        : recentFallback;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Prominent Screen Title with Thick Typography
          const Text(
            "Medical Reports",
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: BioLensColors.forest,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "Access, filter, and track verified clinical documents and AI analyses.",
            style: TextStyle(
              fontSize: 14.5,
              color: BioLensColors.textSecondary,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),

          // 2. Upload Hero Card (Entire Card is Clickable, No inner Select Files button)
          _buildUploadHeroCard(context, state),
          const SizedBox(height: 22),

          // 3. Search Bar (Fixed height & border to eliminate click jump visual error)
          Container(
            height: 54,
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: BioLensShapes.superellipse(
                radius: 20,
                side: BorderSide(
                  color: isSearchActive
                      ? BioLensColors.forest
                      : BioLensColors.border,
                  width: 1.4,
                ),
              ),
              shadows: BioLensShapes.subtleGreenHalo,
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: (val) {
                widget.filterState.setSearchQuery(val);
                if (val.isEmpty &&
                    _selectedFilter != "Needs Attention" &&
                    _selectedFilter != "Lab Delivered" &&
                    _selectedFilter != "AI Analyzed") {
                  widget.filterState.setFilter("All Reports");
                }
              },
              style: const TextStyle(
                fontSize: 15,
                color: BioLensColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                filled: false,
                fillColor: Colors.transparent,
                hintText: "Search records, biomarkers or labs...",
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: BioLensColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchQuery.isNotEmpty)
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: BioLensColors.textMuted,
                        ),
                        onPressed: () {
                          widget.filterState.clearSearch();
                          _searchController.clear();
                          widget.filterState.setFilter("All Reports");
                        },
                      ),
                    Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Icon(
                        Icons.search_rounded,
                        size: 22,
                        color: isSearchActive
                            ? BioLensColors.forest
                            : BioLensColors.textMuted,
                      ),
                    ),
                  ],
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. Vertical + Horizontal Suggestions Menu
          _buildVerticalHorizontalSuggestionsMenu(isSearchActive),
          const SizedBox(height: 24),

          // 5. Section Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  displayAllGrouped
                      ? "All Reports (${displayedReports.length})"
                      : hasRecent7Days
                      ? "Reports in last 7 days (${displayedReports.length})"
                      : "Recent Reports (${displayedReports.length})",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    _showAllReports = !_showAllReports;
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    _showAllReports ? "Show Recent" : "View All",
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.forest,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 6. Report Documents List (Grouped chronologically when View All is active)
          if (displayedReports.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: ShapeDecoration(
                color: Colors.white,
                shape: BioLensShapes.superellipse(
                  radius: 22,
                  side: const BorderSide(
                    color: BioLensColors.border,
                    width: 1.2,
                  ),
                ),
              ),
              child: const Center(
                child: Text(
                  "No medical reports found for this filter or time range.",
                  style: TextStyle(
                    fontSize: 14.5,
                    color: BioLensColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else if (displayAllGrouped)
            // Grouped chronologically: 7 days ago, 1 month ago, Month Year
            ..._buildChronologicalReportGroups(context, displayedReports)
          else
            // Recent last 7 days list
            Column(
              children: displayedReports
                  .map((report) => _buildSwipeableReportCard(context, report))
                  .toList(),
            ),
        ],
      ),
    );
  }

  // --- Upload Hero Card: Entire card is clickable, no select files button ---
  Widget _buildUploadHeroCard(BuildContext context, ReportsStore state) {
    return Container(
      width: double.infinity,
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
      child: Material(
        color: Colors.transparent,
        shape: BioLensShapes.superellipse(radius: 28),
        child: InkWell(
          customBorder: BioLensShapes.superellipse(radius: 28),
          onTap: () {
            if (widget.isViewOnly) {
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
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 22),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: ShapeDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BioLensShapes.superellipse(radius: 20),
                  ),
                  child: const Icon(
                    Icons.cloud_upload_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Upload New Report",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Camera Scan, PDF Document or Image Gallery",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Vertical + Horizontal Suggestions Menu ---
  Widget _buildVerticalHorizontalSuggestionsMenu(bool isSearchActive) {
    if (!isSearchActive) {
      // Compact horizontal chip bar when search bar is idle
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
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
      );
    }

    // Expanded Vertical + Horizontal menu when search is active/clicked
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: BioLensShapes.superellipse(
            radius: 20,
            side: BorderSide(
              color: BioLensColors.forest.withValues(alpha: 0.2),
              width: 1.2,
            ),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Biomarkers
            _buildSuggestionCategoryRow(
              title: "Biomarkers",
              icon: Icons.science_outlined,
              items: _biomarkerSuggestions,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: BioLensColors.border, height: 1),
            ),

            // Row 2: Diagnostic Labs
            _buildSuggestionCategoryRow(
              title: "Diagnostic Labs",
              icon: Icons.business_outlined,
              items: _labSuggestions,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: BioLensColors.border, height: 1),
            ),

            // Row 3: Status / Filter
            _buildSuggestionCategoryRow(
              title: "Quick Filter",
              icon: Icons.filter_list_rounded,
              items: _statusSuggestions,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCategoryRow({
    required String title,
    required IconData icon,
    required List<Map<String, dynamic>> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: BioLensColors.forest),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: BioLensColors.textSecondary,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _buildSuggestionChip(
                  label: item['label'] as String,
                  icon: item['icon'] as IconData,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // --- Chronological Groups for View All (7 days ago, 1 month ago, Month Year) ---
  List<Widget> _buildChronologicalReportGroups(
    BuildContext context,
    List<LabReportModel> reports,
  ) {
    // Group reports while preserving order
    final Map<String, List<LabReportModel>> groups = {};

    for (final report in reports) {
      final groupKey = _getChronologicalGroup(report);
      groups.putIfAbsent(groupKey, () => []).add(report);
    }

    final List<Widget> widgets = [];
    groups.forEach((groupTitle, groupReports) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 12, bottom: 8),
          child: Text(
            groupTitle,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: BioLensColors.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
        ),
      );

      for (final report in groupReports) {
        widgets.add(_buildSwipeableReportCard(context, report));
      }
    });

    return widgets;
  }

  Widget _buildSwipeableReportCard(
    BuildContext context,
    LabReportModel report,
  ) {
    return SwipeRevealRemoveWidget(
      key: ValueKey(report.id),
      confirmTitle: "Delete Medical Report",
      confirmMessage:
          "Are you sure you want to remove '${report.title}' from your records?",
      onRemove: () => widget.reportsStore.removeReport(report.id),
      child: _buildReportDocumentCard(context, report),
    );
  }

  // --- Report Document Card with Superellipse, Palette Background & AI Indicators ---
  Widget _buildReportDocumentCard(BuildContext context, LabReportModel report) {
    final bool isAbnormal = report.abnormalCount > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isAbnormal
              ? [BioLensColors.dangerSurface, BioLensColors.dangerSurface]
              : [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isAbnormal
              ? BioLensColors.danger.withValues(alpha: 0.35)
              : BioLensColors.border,
          width: isAbnormal ? 1.4 : 1.2,
        ),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ReportDetailScreen(
                  report: report,
                  allReports: widget.reportsStore.reports,
                  onShareWithDoctor: widget.onShareWithDoctor,
                  onAskAiWithContext: widget.onAskAiWithContext,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Report Leading Icon with Loading Circle for Processing
                Container(
                  width: 48,
                  height: 48,
                  decoration: ShapeDecoration(
                    color: BioLensColors.mint,
                    shape: BioLensShapes.superellipse(radius: 16),
                  ),
                  child: report.isProcessing
                      ? const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: BioLensColors.forest,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.description_rounded,
                          color: BioLensColors.forest,
                          size: 24,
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
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),

                      // Line 1: Diagnostic Laboratory
                      Text(
                        report.labName,
                        style: const TextStyle(
                          fontSize: 13,
                          color: BioLensColors.forest,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),

                      // Line 2: Date & Source ("Uploaded by you")
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            report.date,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: BioLensColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (report.source == "Manual Upload" ||
                              report.source.contains("Upload") ||
                              report.source.contains("Scan"))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: ShapeDecoration(
                                color: BioLensColors.mint,
                                shape: BioLensShapes.superellipse(radius: 6),
                              ),
                              child: const Text(
                                "Uploaded by you",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: BioLensColors.forest,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 7),

                      // Status Row: AI Analysis Symbol + Abnormal Badge
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (report.isProcessing)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: ShapeDecoration(
                                color: BioLensColors.mint,
                                shape: BioLensShapes.superellipse(radius: 10),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 10,
                                      height: 10,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.6,
                                        color: BioLensColors.forest,
                                      ),
                                    ),
                                    SizedBox(width: 5),
                                    Text(
                                      "Analyzing",
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: BioLensColors.forest,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (report.hasAiAnalysisFailed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: ShapeDecoration(
                                color: BioLensColors.dangerLight,
                                shape: BioLensShapes.superellipse(radius: 10),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.close_rounded,
                                      size: 13,
                                      color: BioLensColors.danger,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      "Analysis Failed",
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: BioLensColors.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (report.isAiAnalyzed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: ShapeDecoration(
                                color: BioLensColors.mint,
                                shape: BioLensShapes.superellipse(radius: 10),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: BioLensColors.forest,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      "AI Analyzed",
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: BioLensColors.forest,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Biomarkers Health Badge
                          if (!report.isProcessing &&
                              !report.hasAiAnalysisFailed)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: ShapeDecoration(
                                color: isAbnormal
                                    ? BioLensColors.attentionLight
                                    : BioLensColors.mint,
                                shape: BioLensShapes.superellipse(radius: 10),
                              ),
                              child: Text(
                                isAbnormal
                                    ? "${report.abnormalCount} Review"
                                    : "Optimal",
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: isAbnormal
                                      ? BioLensColors.attention
                                      : BioLensColors.forest,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: BioLensColors.textMuted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, {IconData? icon}) {
    final bool isSelected = _selectedFilter == label;
    return InkWell(
      onTap: () {
        widget.filterState.setFilter(label);
        if (label == "All Reports") {
          widget.filterState.clearSearch();
          _searchController.clear();
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(
          color: isSelected ? BioLensColors.forest : Colors.white,
          shape: BioLensShapes.superellipse(
            radius: 16,
            side: BorderSide(
              color: isSelected ? BioLensColors.forest : BioLensColors.border,
              width: 1.2,
            ),
          ),
          shadows: [
            BoxShadow(
              color: isSelected
                  ? BioLensColors.forest.withValues(alpha: 0.2)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: isSelected ? Colors.white : BioLensColors.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : BioLensColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChip({required String label, required IconData icon}) {
    final bool isSelected =
        _selectedFilter == label ||
        _searchQuery.toLowerCase() == label.toLowerCase();

    return InkWell(
      onTap: () => _onSelectSuggestion(label),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: ShapeDecoration(
          color: isSelected ? BioLensColors.forest : BioLensColors.mint,
          shape: BioLensShapes.superellipse(
            radius: 14,
            side: BorderSide(
              color: isSelected
                  ? BioLensColors.forest
                  : BioLensColors.forest.withValues(alpha: 0.2),
              width: 1.2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : BioLensColors.forest,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : BioLensColors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

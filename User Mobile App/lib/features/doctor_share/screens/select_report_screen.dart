import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';

class SelectReportScreen extends StatefulWidget {
  final ReportsStore reportsStore;
  final List<String> initiallySelectedIds;

  const SelectReportScreen({
    super.key,
    required this.reportsStore,
    this.initiallySelectedIds = const [],
  });

  @override
  State<SelectReportScreen> createState() => _SelectReportScreenState();
}

class _SelectReportScreenState extends State<SelectReportScreen> {
  late final Set<String> _selectedReportIds;
  String _selectedFilter = "All Reports";
  String _searchQuery = "";
  final _searchController = TextEditingController();

  // Hover states
  String? _hoveredReportId;
  bool _isBackHovered = false;
  bool _isSelectAllHovered = false;
  bool _isSubmitHovered = false;

  @override
  void initState() {
    super.initState();
    _selectedReportIds = Set<String>.from(widget.initiallySelectedIds);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LabReportModel> _getFilteredReports() {
    return widget.reportsStore.reports.where((report) {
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
  }

  void _toggleSelectAll(List<LabReportModel> filteredReports) {
    setState(() {
      final allFilteredIds = filteredReports.map((r) => r.id).toSet();
      final bool allSelected = allFilteredIds.every(
        (id) => _selectedReportIds.contains(id),
      );

      if (allSelected) {
        _selectedReportIds.removeAll(allFilteredIds);
      } else {
        _selectedReportIds.addAll(allFilteredIds);
      }
    });
  }

  void _submitSelection() {
    if (_selectedReportIds.isEmpty) return;
    final selectedReports = widget.reportsStore.reports
        .where((r) => _selectedReportIds.contains(r.id))
        .toList();
    Navigator.pop(context, selectedReports);
  }

  @override
  Widget build(BuildContext context) {
    final filteredReports = _getFilteredReports();
    final bool hasSelection = _selectedReportIds.isNotEmpty;
    final allFilteredIds = filteredReports.map((r) => r.id).toSet();
    final bool allSelected =
        filteredReports.isNotEmpty &&
        allFilteredIds.every((id) => _selectedReportIds.contains(id));

    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top App Bar with Back, Select All, and Green Right Arrow
              _buildTopAppBar(allSelected, hasSelection, filteredReports),

              // Scrollable Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Bar (Matching Reports Tab)
                      _buildSearchBar(),
                      const SizedBox(height: 18),

                      // Filter Chips Row
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip("All Reports"),
                            const SizedBox(width: 10),
                            _buildFilterChip(
                              "Needs Attention",
                              icon: Icons.warning_amber_rounded,
                            ),
                            const SizedBox(width: 10),
                            _buildFilterChip(
                              "Lab Delivered",
                              icon: Icons.local_hospital_outlined,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Section Title & Selection Counter
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              "Available Reports (${filteredReports.length})",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: BioLensColors.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (hasSelection)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: BioLensColors.mint,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                "${_selectedReportIds.length} selected",
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: BioLensColors.forest,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Reports List with Custom Checkbox Overlay
                      if (filteredReports.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: BioLensColors.border),
                          ),
                          child: const Center(
                            child: Text(
                              "No medical reports match your filter.",
                              style: TextStyle(
                                fontSize: 15,
                                color: BioLensColors.textMuted,
                              ),
                            ),
                          ),
                        )
                      else
                        Column(
                          children: filteredReports
                              .map(
                                (report) => _buildSelectableReportCard(report),
                              )
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopAppBar(
    bool allSelected,
    bool hasSelection,
    List<LabReportModel> filteredReports,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          bottom: BorderSide(color: BioLensColors.border, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top Left: Back Button with Hover Halo
          MouseRegion(
            onEnter: (_) => setState(() => _isBackHovered = true),
            onExit: (_) => setState(() => _isBackHovered = false),
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(24),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _isBackHovered
                      ? BioLensColors.mint
                      : BioLensColors.scaffoldBackground,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isBackHovered
                        ? BioLensColors.forest
                        : BioLensColors.border,
                    width: 1.2,
                  ),
                  boxShadow: _isBackHovered
                      ? [
                          BoxShadow(
                            color: BioLensColors.forest.withValues(alpha: 0.2),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ]
                      : [],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 22,
                  color: BioLensColors.textPrimary,
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),
          // Title
          const Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Text(
                "Select Reports",
                maxLines: 1,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.forest,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Top Right: Select All & Green Right Arrow Button
          Row(
            children: [
              // Select All Button
              MouseRegion(
                onEnter: (_) => setState(() => _isSelectAllHovered = true),
                onExit: (_) => setState(() => _isSelectAllHovered = false),
                child: InkWell(
                  onTap: () => _toggleSelectAll(filteredReports),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _isSelectAllHovered
                          ? BioLensColors.mint
                          : BioLensColors.scaffoldBackground,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _isSelectAllHovered
                            ? BioLensColors.forest
                            : BioLensColors.border,
                        width: 1.2,
                      ),
                      boxShadow: _isSelectAllHovered
                          ? [
                              BoxShadow(
                                color: BioLensColors.forest.withValues(
                                  alpha: 0.15,
                                ),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ]
                          : [],
                    ),
                    child: Text(
                      allSelected ? "Clear" : "All",
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: allSelected
                            ? BioLensColors.forest
                            : BioLensColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Green Right Arrow Button (Grayed out if no report is selected)
              MouseRegion(
                onEnter: (_) {
                  if (hasSelection) setState(() => _isSubmitHovered = true);
                },
                onExit: (_) => setState(() => _isSubmitHovered = false),
                child: InkWell(
                  onTap: hasSelection ? _submitSelection : null,
                  borderRadius: BorderRadius.circular(22),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: hasSelection
                          ? BioLensColors.forest
                          : BioLensColors.borderLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hasSelection
                            ? (_isSubmitHovered
                                  ? BioLensColors.emerald
                                  : BioLensColors.forest)
                            : BioLensColors.border,
                        width: 1.5,
                      ),
                      boxShadow: hasSelection
                          ? [
                              BoxShadow(
                                color: BioLensColors.forest.withValues(
                                  alpha: _isSubmitHovered ? 0.45 : 0.25,
                                ),
                                blurRadius: _isSubmitHovered ? 12 : 8,
                                spreadRadius: _isSubmitHovered ? 2 : 0,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : [],
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 22,
                      color: hasSelection
                          ? Colors.white
                          : BioLensColors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BioLensColors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
          });
        },
        style: const TextStyle(fontSize: 15, color: BioLensColors.textPrimary),
        decoration: InputDecoration(
          hintText: "Search records, biomarkers or labs...",
          hintStyle: const TextStyle(
            fontSize: 14,
            color: BioLensColors.textMuted,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 22,
            color: BioLensColors.textMuted,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: BioLensColors.textMuted,
                  ),
                  onPressed: () {
                    setState(() {
                      _searchQuery = "";
                      _searchController.clear();
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
        ),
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
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? BioLensColors.forest : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? BioLensColors.forest : BioLensColors.border,
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: BioLensColors.forest.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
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
                size: 16,
                color: isSelected ? Colors.white : BioLensColors.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : BioLensColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectableReportCard(LabReportModel report) {
    final bool isSelected = _selectedReportIds.contains(report.id);
    final bool isHovered = _hoveredReportId == report.id;
    final bool isAbnormal = report.abnormalCount > 0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredReportId = report.id),
      onExit: (_) => setState(() => _hoveredReportId = null),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BioLensShapes.decoration(
          color: isSelected ? BioLensColors.surfaceSelected : Colors.white,
          radius: 24,
          borderColor: isSelected
              ? BioLensColors.forest
              : (isHovered
                    ? BioLensColors.emerald.withValues(alpha: 0.6)
                    : BioLensColors.border),
          borderWidth: isSelected ? 1.8 : 1.2,
          shadows: isSelected
              ? [
                  BoxShadow(
                    color: BioLensColors.forest.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : BioLensShapes.subtleGreenHalo,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedReportIds.remove(report.id);
                } else {
                  _selectedReportIds.add(report.id);
                }
              });
            },
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Report Icon with Stacked Selection Indicator at bottom-right
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 50x50 Light Mint Container
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? BioLensColors.mint
                              : BioLensColors.mint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: report.isProcessing
                            ? const Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: BioLensColors.forest,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.description_rounded,
                                color: BioLensColors.forest,
                                size: 26,
                              ),
                      ),

                      // Empty circle or Green Checkmark Arrow at Right Bottom
                      Positioned(
                        right: -4,
                        bottom: -4,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? BioLensColors.forest
                                : Colors.white,
                            border: Border.all(
                              color: isSelected
                                  ? BioLensColors.forest
                                  : BioLensColors.border,
                              width: isSelected ? 2 : 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isSelected
                                    ? BioLensColors.forest.withValues(
                                        alpha: 0.4,
                                      )
                                    : Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 14,
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),

                  // Report Details (Title, Lab, Date)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? BioLensColors.forest
                                : BioLensColors.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "${report.date} • ${report.labName}",
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: BioLensColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (report.hasAiAnalysisFailed)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: BioLensColors.dangerLight,
                                  borderRadius: BorderRadius.circular(10),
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
                                        "Failed",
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
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: BioLensColors.mint,
                                  borderRadius: BorderRadius.circular(10),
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isAbnormal
                                    ? BioLensColors.attentionLight
                                    : BioLensColors.mint,
                                borderRadius: BorderRadius.circular(10),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

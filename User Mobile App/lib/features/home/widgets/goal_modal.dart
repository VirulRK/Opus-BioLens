import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/home_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';
import 'package:biolens/core/widgets/biomarker_range_bar.dart';
import 'package:biolens/core/widgets/wheel_date_picker.dart';

class GoalSettingModal extends StatefulWidget {
  final HomeState homeState;
  final ReportsStore reportsStore;

  const GoalSettingModal({
    super.key,
    required this.homeState,
    required this.reportsStore,
  });

  static void show(
    BuildContext context,
    HomeState homeState,
    ReportsStore reportsStore,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          GoalSettingModal(homeState: homeState, reportsStore: reportsStore),
    );
  }

  @override
  State<GoalSettingModal> createState() => _GoalSettingModalState();
}

class _GoalSettingModalState extends State<GoalSettingModal> {
  int _selectedStrategy =
      0; // 0 for Auto-Suggested, 1 for Custom Doctor-Advised
  bool _showAllBiomarkers = false;
  late final Set<String> _selectedBiomarkers;
  late final Map<String, BiomarkerData> _biomarkersCatalog;

  late TextEditingController _targetValCtrl;
  DateTime _targetDate = DateTime(2026, 12, 15);

  static const List<String> _monthNames = [
    "",
    "Jan",
    "Feb",
    "Mar",
    "Apr",
    "May",
    "Jun",
    "Jul",
    "Aug",
    "Sep",
    "Oct",
    "Nov",
    "Dec",
  ];

  String get _formattedTargetDate {
    return "${_targetDate.day} ${_monthNames[_targetDate.month]} ${_targetDate.year}";
  }

  @override
  void initState() {
    super.initState();
    _selectedBiomarkers = {widget.homeState.goal.biomarkerName};

    // Populate catalog from state reports & fallbacks
    _biomarkersCatalog = {
      "Fasting Blood Glucose": BiomarkerData(
        name: "Fasting Blood Glucose",
        value: 115,
        unit: "mg/dL",
        refMin: 70,
        refMax: 99,
        refIntervalText: "70–99",
        isHigh: true,
      ),
      "LDL Cholesterol": BiomarkerData(
        name: "LDL Cholesterol",
        value: 142,
        unit: "mg/dL",
        refMin: 0,
        refMax: 129,
        refIntervalText: "< 130",
        isHigh: true,
      ),
      "25-OH Vitamin D": BiomarkerData(
        name: "25-OH Vitamin D",
        value: 34,
        unit: "ng/mL",
        refMin: 30,
        refMax: 100,
        refIntervalText: "30–100",
      ),
      "Hemoglobin (Hb)": BiomarkerData(
        name: "Hemoglobin (Hb)",
        value: 14.8,
        unit: "g/dL",
        refMin: 13.5,
        refMax: 17.5,
        refIntervalText: "13.5–17.5",
      ),
    };

    for (final report in widget.reportsStore.reports) {
      for (final b in report.biomarkers) {
        _biomarkersCatalog.putIfAbsent(b.name, () => b);
      }
    }

    _targetValCtrl = TextEditingController(
      text: widget.homeState.goal.targetValue.toInt().toString(),
    );
  }

  @override
  void dispose() {
    _targetValCtrl.dispose();
    super.dispose();
  }

  void _toggleBiomarker(String name) {
    setState(() {
      if (_selectedBiomarkers.contains(name)) {
        if (_selectedBiomarkers.length > 1) {
          _selectedBiomarkers.remove(name);
        }
      } else {
        _selectedBiomarkers.add(name);
      }

      final primary = _biomarkersCatalog[_selectedBiomarkers.first];
      if (primary != null && _selectedStrategy == 0) {
        _targetValCtrl.text = primary.refMax.toInt().toString();
      }
    });
  }

  void _saveGoals() {
    final double? customVal = double.tryParse(_targetValCtrl.text);

    for (final name in _selectedBiomarkers) {
      final bio =
          _biomarkersCatalog[name] ??
          BiomarkerData(
            name: name,
            value: 110,
            unit: "mg/dL",
            refMin: 70,
            refMax: 99,
            refIntervalText: "70–99",
          );

      final double targetVal = (_selectedStrategy == 1 && customVal != null)
          ? customVal
          : bio.refMax;

      final newGoal = HealthGoalModel(
        biomarkerName: bio.name,
        startValue: bio.value * 1.1,
        currentValue: bio.value,
        targetValue: targetVal,
        targetDate: _formattedTargetDate,
        unit: bio.unit,
      );

      widget.homeState.addOrUpdateGoal(newGoal);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Successfully set ${_selectedBiomarkers.length} health goals for target date: $_formattedTargetDate",
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        backgroundColor: BioLensColors.forest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.homeState;
    final suggestedList = _biomarkersCatalog.values.take(4).toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: AmbientGlowBackground(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              22,
              20,
              22,
              MediaQuery.viewPaddingOf(context).bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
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
                const SizedBox(height: 18),

                // Modal Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        "Set Health Target",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: BioLensColors.forest,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: BioLensColors.textMuted,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  "Select one or multiple biomarker widgets to track towards target ranges.",
                  style: TextStyle(
                    fontSize: 13.5,
                    color: BioLensColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),

                // 1. Tracked Biomarker Selection Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _showAllBiomarkers
                            ? "All Laboratory Biomarkers"
                            : "Suggested Biomarkers",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: BioLensColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _showAllBiomarkers = !_showAllBiomarkers;
                        });
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: ShapeDecoration(
                          color: _showAllBiomarkers
                              ? BioLensColors.forest
                              : BioLensColors.mint,
                          shape: BioLensShapes.superellipse(radius: 12),
                        ),
                        child: Text(
                          _showAllBiomarkers
                              ? "Show Suggested"
                              : "Select from All",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: _showAllBiomarkers
                                ? Colors.white
                                : BioLensColors.forest,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Biomarker Widgets Representation (just like main menu)
                if (!_showAllBiomarkers)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: suggestedList.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent:
                          (152 *
                                  MediaQuery.textScalerOf(context)
                                      .scale(1.0)
                                      .clamp(1.0, 1.35))
                              .clamp(152.0, 210.0),
                    ),
                    itemBuilder: (context, idx) {
                      final b = suggestedList[idx];
                      final isSelected = _selectedBiomarkers.contains(b.name);
                      return _buildBiomarkerGoalWidget(b, isSelected);
                    },
                  )
                else
                  _buildAllCategorizedBiomarkers(state),

                const SizedBox(height: 24),

                // 2. Goal Strategy Section
                const Text(
                  "Goal Strategy",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 10),

                // Option 0: Auto-Suggested Reference Range
                InkWell(
                  onTap: () {
                    setState(() {
                      _selectedStrategy = 0;
                    });
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _selectedStrategy == 0
                            ? [BioLensColors.mint, BioLensColors.mintSoft]
                            : [Colors.white, BioLensColors.mintBackground],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selectedStrategy == 0
                            ? BioLensColors.forest
                            : BioLensColors.border,
                        width: _selectedStrategy == 0 ? 1.8 : 1.2,
                      ),
                      boxShadow: BioLensShapes.subtleGreenHalo,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                "Auto-Suggested Reference Range",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: BioLensColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3.5,
                              ),
                              decoration: ShapeDecoration(
                                color: BioLensColors.forest,
                                shape: BioLensShapes.superellipse(radius: 10),
                              ),
                              child: const Text(
                                "Standard",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "Calibrates goals to stay within clinical upper and lower reference boundaries.",
                          style: TextStyle(
                            fontSize: 13,
                            color: BioLensColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Option 1: Custom Doctor-Advised Target
                InkWell(
                  onTap: () {
                    setState(() {
                      _selectedStrategy = 1;
                    });
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _selectedStrategy == 1
                            ? [BioLensColors.mint, BioLensColors.mintSoft]
                            : [Colors.white, BioLensColors.mintBackground],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: _selectedStrategy == 1
                            ? BioLensColors.forest
                            : BioLensColors.border,
                        width: _selectedStrategy == 1 ? 1.8 : 1.2,
                      ),
                      boxShadow: BioLensShapes.subtleGreenHalo,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Custom Doctor-Advised Target",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "Enter personalized numerical target and target date advised by your physician.",
                          style: TextStyle(
                            fontSize: 13,
                            color: BioLensColors.textSecondary,
                            height: 1.35,
                          ),
                        ),

                        if (_selectedStrategy == 1) ...[
                          const SizedBox(height: 16),
                          Text(
                            "Target Numerical Value",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _targetValCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              hintText: "e.g. 95",
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BioLensColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BioLensColors.forest,
                                  width: 1.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Target Date with 3 Scrollable Wheels (Day, Month, Year)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        "Target Date",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: BioLensColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 10),
                      ),
                      child: Text(
                        _formattedTargetDate,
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

                // 3 Scrollable Wheels Date Picker
                WheelDatePickerWidget(
                  initialDate: _targetDate,
                  minDate: DateTime(2026, 1, 1),
                  maxDate: DateTime(2035, 12, 31),
                  height: 150,
                  onDateChanged: (newDate) {
                    setState(() {
                      _targetDate = newDate;
                    });
                  },
                ),
                const SizedBox(height: 24),

                // Save Health Goals Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _selectedBiomarkers.isEmpty ? null : _saveGoals,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BioLensColors.forest,
                      elevation: 2,
                      shape: BioLensShapes.superellipse(
                        radius: 20,
                      ) as OutlinedBorder,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        "Save ${_selectedBiomarkers.length} Health ${_selectedBiomarkers.length > 1 ? 'Goals' : 'Goal'}",
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBiomarkerGoalWidget(BiomarkerData biomarker, bool isSelected) {
    final bool isHigh = biomarker.isHigh;

    return InkWell(
      onTap: () => _toggleBiomarker(biomarker.name),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSelected
                ? [BioLensColors.mint, BioLensColors.mintSoft]
                : [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? BioLensColors.forest : BioLensColors.border,
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: BioLensShapes.subtleGreenHalo,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Row: Selection Checkbox + Name
            Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isSelected
                      ? BioLensColors.forest
                      : BioLensColors.textMuted,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    biomarker.name,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected
                          ? FontWeight.w900
                          : FontWeight.w700,
                      color: isSelected
                          ? BioLensColors.forest
                          : BioLensColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),

            // Value & Ref
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        biomarker.value.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: isHigh
                              ? BioLensColors.danger
                              : BioLensColors.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        biomarker.unit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: BioLensColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  "Ref: ${biomarker.refIntervalText}",
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: BioLensColors.textMuted,
                  ),
                ),
              ],
            ),

            // Biomarker Range Bar
            BiomarkerRangeBar(
              currentValue: biomarker.value,
              refMin: biomarker.refMin,
              refMax: biomarker.refMax,
              isHigh: isHigh,
              trackHeight: 5,
              dotDiameter: 11,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllCategorizedBiomarkers(HomeState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widget.reportsStore.reports.map((report) {
        if (report.biomarkers.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BioLensColors.mintBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: BioLensColors.border, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Report Category Header
              Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 16,
                    color: BioLensColors.forest,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "${report.title} (${report.date})",
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.forest,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // 2-Column Grid of biomarkers for this report
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: report.biomarkers.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent:
                      (152 *
                              MediaQuery.textScalerOf(context)
                                  .scale(1.0)
                                  .clamp(1.0, 1.35))
                          .clamp(152.0, 210.0),
                ),
                itemBuilder: (context, idx) {
                  final b = report.biomarkers[idx];
                  final isSelected = _selectedBiomarkers.contains(b.name);
                  return _buildBiomarkerGoalWidget(b, isSelected);
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

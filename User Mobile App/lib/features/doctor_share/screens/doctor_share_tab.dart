import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/doctor_share_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';

import 'select_report_screen.dart';
import 'qr_pass_dialog.dart';
import 'doctor_view_screen.dart';

class DoctorShareTab extends StatefulWidget {
  final DoctorShareState doctorShareState;
  final ReportsStore reportsStore;
  final bool isViewOnly;

  const DoctorShareTab({
    super.key,
    required this.doctorShareState,
    required this.reportsStore,
    this.isViewOnly = false,
  });

  @override
  State<DoctorShareTab> createState() => _DoctorShareTabState();
}

enum _ShareDurationMode { presets, custom, untilRevoked }

class _DoctorShareTabState extends State<DoctorShareTab> {
  final Set<String> _selectedReportIds = {"REP-01", "REP-02"};
  final TextEditingController _doctorNameController = TextEditingController();

  // Duration configuration
  _ShareDurationMode _durationMode = _ShareDurationMode.presets;
  String _selectedPresetDuration = "24 Hours";
  int _customDurationValue = 3;
  String _customDurationUnit = "Days"; // "Hours" | "Days" | "Weeks"

  @override
  void dispose() {
    _doctorNameController.dispose();
    super.dispose();
  }

  bool get _isUntilRevokedMode =>
      _durationMode == _ShareDurationMode.untilRevoked;

  bool get _canGeneratePass {
    if (_selectedReportIds.isEmpty) return false;
    if (_isUntilRevokedMode && _doctorNameController.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  String get _effectiveDurationText {
    switch (_durationMode) {
      case _ShareDurationMode.presets:
        return _selectedPresetDuration;
      case _ShareDurationMode.custom:
        return "$_customDurationValue $_customDurationUnit";
      case _ShareDurationMode.untilRevoked:
        return "Until Revoked";
    }
  }

  Future<void> _openSelectReportsScreen() async {
    final result = await Navigator.push<List<LabReportModel>>(
      context,
      MaterialPageRoute(
        builder: (context) => SelectReportScreen(
          reportsStore: widget.reportsStore,
          initiallySelectedIds: _selectedReportIds.toList(),
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _selectedReportIds.clear();
        _selectedReportIds.addAll(result.map((r) => r.id));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.doctorShareState,
        widget.reportsStore,
      ]),
      builder: (context, _) {
        final state = widget.doctorShareState;
        final selectedReports = widget.reportsStore.reports
            .where((r) => _selectedReportIds.contains(r.id))
            .toList();

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Screen Title: Doctor Share
              const Text(
                "Doctor Share",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.forest,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Generate secure, expiring QR passes and access links for doctor visits.",
                style: TextStyle(
                  fontSize: 14.5,
                  color: BioLensColors.textSecondary,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),

              // 2. Selected Reports Header with Small Select/Change Button on Top Right
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Text(
                      "Selected Reports",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _openSelectReportsScreen,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.swap_horiz_rounded,
                            size: 16,
                            color: BioLensColors.forest,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _selectedReportIds.isEmpty
                                ? "Select"
                                : "Change (${_selectedReportIds.length})",
                            style: const TextStyle(
                              fontSize: 13,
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
              const SizedBox(height: 12),

              // Selected Reports Cards List
              if (selectedReports.isEmpty)
                Container(
                  width: double.infinity,
                  decoration: ShapeDecoration(
                    color: Colors.white,
                    shape: BioLensShapes.superellipse(
                      radius: 22,
                      side: const BorderSide(
                        color: BioLensColors.border,
                        width: 1.4,
                      ),
                    ),
                    shadows: BioLensShapes.subtleGreenHalo,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: BioLensShapes.superellipse(radius: 22),
                    child: InkWell(
                      customBorder: BioLensShapes.superellipse(radius: 22),
                      onTap: _openSelectReportsScreen,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 28,
                          horizontal: 20,
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: ShapeDecoration(
                                color: BioLensColors.mint,
                                shape: BioLensShapes.superellipse(radius: 16),
                              ),
                              child: const Icon(
                                Icons.post_add_rounded,
                                color: BioLensColors.forest,
                                size: 26,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              "No Reports Selected",
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: BioLensColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              "Tap here to choose lab reports to share with your doctor",
                              style: TextStyle(
                                fontSize: 13,
                                color: BioLensColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else ...[
                ...selectedReports.map(
                  (report) => _buildSelectedReportCard(report),
                ),
              ],

              const SizedBox(height: 26),

              // 3. Set Validity Duration & Custom Time Toggle
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  const Text(
                    "Set Validity Duration",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),

                  // Separate Toggle: Presets vs Custom vs Family GP (Until Revoked)
                  Container(
                    decoration: ShapeDecoration(
                      color: BioLensColors.scaffoldBackground,
                      shape: BioLensShapes.superellipse(
                        radius: 14,
                        side: const BorderSide(color: BioLensColors.border),
                      ),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildModeToggle(
                            "Presets",
                            _durationMode == _ShareDurationMode.presets,
                            () {
                              setState(
                                () =>
                                    _durationMode = _ShareDurationMode.presets,
                              );
                            },
                          ),
                          _buildModeToggle(
                            "Custom",
                            _durationMode == _ShareDurationMode.custom,
                            () {
                              setState(
                                () => _durationMode = _ShareDurationMode.custom,
                              );
                            },
                          ),
                          _buildModeToggle(
                            "Family GP",
                            _durationMode == _ShareDurationMode.untilRevoked,
                            () {
                              setState(
                                () => _durationMode =
                                    _ShareDurationMode.untilRevoked,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Duration Configuration Body
              if (_durationMode == _ShareDurationMode.presets)
                Row(
                  children: [
                    _buildDurationPill("1 Hour", Icons.timer_outlined),
                    const SizedBox(width: 10),
                    _buildDurationPill(
                      "24 Hours",
                      Icons.calendar_today_outlined,
                    ),
                    const SizedBox(width: 10),
                    _buildDurationPill("7 Days", Icons.date_range_outlined),
                  ],
                )
              else if (_durationMode == _ShareDurationMode.custom)
                _buildCustomDurationSetter()
              else
                _buildUntilRevokedSetter(),

              const SizedBox(height: 22),

              // Generate Pass Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: !_canGeneratePass
                      ? null
                      : () {
                          if (widget.isViewOnly) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "🔒 Generating doctor passes is restricted in View-Only mode.",
                                ),
                                backgroundColor: BioLensColors.warning,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } else {
                            state.generateDoctorPass(
                              _selectedReportIds.length,
                              _effectiveDurationText,
                              reportTitles: selectedReports
                                  .map((r) => r.title)
                                  .toList(),
                              isUntilRevoked: _isUntilRevokedMode,
                              doctorName: _isUntilRevokedMode
                                  ? _doctorNameController.text.trim()
                                  : null,
                            );
                            if (_isUntilRevokedMode) {
                              _doctorNameController.clear();
                            }
                            QrPassDialog.show(
                              context,
                              state.doctorPasses.first,
                            );
                          }
                        },
                  icon: const Icon(Icons.qr_code_2_rounded, size: 22),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      "Generate Pass ($_effectiveDurationText)",
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BioLensColors.forest,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: BioLensColors.border,
                    elevation: 2,
                    shape: BioLensShapes.superellipse(
                      radius: 24,
                    ) as OutlinedBorder,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // 4. Active Shared Reports Section
              const Text(
                "Active Shared Reports",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 14),

              ...state.doctorPasses.asMap().entries.map(
                (entry) => _buildActivePassCard(
                  context,
                  state,
                  entry.value,
                  entry.key + 1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- Selected Report Card ---
  Widget _buildSelectedReportCard(LabReportModel report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 20,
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
                    "${report.date} • ${report.labName}",
                    style: const TextStyle(
                      fontSize: 13,
                      color: BioLensColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () {
                setState(() {
                  _selectedReportIds.remove(report.id);
                });
              },
              borderRadius: BorderRadius.circular(16),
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

  Widget _buildModeToggle(String label, bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: ShapeDecoration(
          color: isSelected ? BioLensColors.forest : Colors.transparent,
          shape: BioLensShapes.superellipse(radius: 12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : BioLensColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildDurationPill(String duration, IconData icon) {
    final bool isSelected = _selectedPresetDuration == duration;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedPresetDuration = duration;
          });
        },
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: ShapeDecoration(
            color: isSelected ? BioLensColors.forest : Colors.white,
            shape: BioLensShapes.superellipse(
              radius: 18,
              side: BorderSide(
                color: isSelected ? BioLensColors.forest : BioLensColors.border,
                width: 1.2,
              ),
            ),
            shadows: [
              BoxShadow(
                color: isSelected
                    ? BioLensColors.forest.withValues(alpha: 0.22)
                    : Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : BioLensColors.textSecondary,
              ),
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    duration,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? Colors.white
                          : BioLensColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomDurationSetter() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 22,
          side: BorderSide(
            color: BioLensColors.forest.withValues(alpha: 0.25),
            width: 1.3,
          ),
        ),
        shadows: [
          BoxShadow(
            color: BioLensColors.forest.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Set Custom Duration",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: BioLensColors.textPrimary,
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
                  "$_customDurationValue $_customDurationUnit",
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

          // Stepper + Unit Wrap
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Decrement
                  InkWell(
                    onTap: () {
                      if (_customDurationValue > 1) {
                        setState(() => _customDurationValue--);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: BioLensColors.scaffoldBackground,
                        shape: BoxShape.circle,
                        border: Border.all(color: BioLensColors.border),
                      ),
                      child: const Icon(
                        Icons.remove,
                        size: 20,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Number Display
                  Container(
                    width: 48,
                    alignment: Alignment.center,
                    child: Text(
                      "$_customDurationValue",
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.forest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Increment
                  InkWell(
                    onTap: () {
                      setState(() => _customDurationValue++);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: BioLensColors.scaffoldBackground,
                        shape: BoxShape.circle,
                        border: Border.all(color: BioLensColors.border),
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 20,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),

              // Unit Selector: Hours / Days / Weeks
              Container(
                decoration: ShapeDecoration(
                  color: BioLensColors.scaffoldBackground,
                  shape: BioLensShapes.superellipse(
                    radius: 14,
                    side: const BorderSide(color: BioLensColors.border),
                  ),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ["Hours", "Days", "Weeks"].map((unit) {
                    final bool isUnitSelected = _customDurationUnit == unit;
                    return InkWell(
                      onTap: () => setState(() => _customDurationUnit = unit),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          color: isUnitSelected
                              ? BioLensColors.forest
                              : Colors.transparent,
                          shape: BioLensShapes.superellipse(radius: 10),
                        ),
                        child: Text(
                          unit,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isUnitSelected
                                ? Colors.white
                                : BioLensColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            "The generated pass link and QR code will remain valid for exactly $_customDurationValue $_customDurationUnit from creation.",
            style: const TextStyle(
              fontSize: 12.5,
              color: BioLensColors.textMuted,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUntilRevokedSetter() {
    final bool hasName = _doctorNameController.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 22,
          side: BorderSide(
            color: BioLensColors.forest.withValues(alpha: 0.28),
            width: 1.3,
          ),
        ),
        shadows: [
          BoxShadow(
            color: BioLensColors.forest.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  "Family Doctor Access",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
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
                  shape: BioLensShapes.superellipse(radius: 12),
                ),
                child: const Text(
                  "Until Revoked",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Doctor / Clinic Name (Required)",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _doctorNameController,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: "e.g., Dr. Perera — Family GP",
              prefixIcon: const Icon(
                Icons.medical_services_outlined,
                size: 18,
                color: BioLensColors.forest,
              ),
              filled: true,
              fillColor: BioLensColors.scaffoldBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: BioLensColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: hasName
                      ? BioLensColors.forest.withValues(alpha: 0.45)
                      : BioLensColors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: BioLensColors.forest,
                  width: 1.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: ShapeDecoration(
              color: BioLensColors.attentionLight,
              shape: BioLensShapes.superellipse(
                radius: 14,
                side: BorderSide(
                  color: BioLensColors.warning.withValues(alpha: 0.35),
                ),
              ),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: BioLensColors.attention,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Active until you manually revoke it. A fresh 8-character OTP is required per device, with a 90-day security review reminder.",
                    style: TextStyle(
                      fontSize: 12,
                      color: BioLensColors.attention,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivePassCard(
    BuildContext context,
    DoctorShareState state,
    DoctorSharePassModel pass,
    int sessionNumber,
  ) {
    final String cardTitle =
        (pass.doctorName != null && pass.doctorName!.isNotEmpty)
        ? pass.doctorName!
        : "Session $sessionNumber";
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pass.isRevoked
              ? [BioLensColors.mintBackground, BioLensColors.borderLight]
              : [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: pass.isRevoked
              ? BioLensColors.border
              : BioLensColors.forest.withValues(alpha: 0.25),
          width: 1.2,
        ),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: pass.isRevoked
                          ? BioLensColors.textSecondary
                          : BioLensColors.forest,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (pass.isUntilRevoked && !pass.isRevoked) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: ShapeDecoration(
                      color: BioLensColors.attentionLight,
                      shape: BioLensShapes.superellipse(radius: 10),
                    ),
                    child: const Text(
                      "Family GP",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.attention,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    color: pass.isRevoked
                        ? BioLensColors.border
                        : BioLensColors.mint,
                    shape: BioLensShapes.superellipse(radius: 12),
                  ),
                  child: Text(
                    pass.isRevoked ? "Inactive" : "Active",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: pass.isRevoked
                          ? BioLensColors.textMuted
                          : BioLensColors.forest,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Text(
              "${pass.reportsCount} Laboratory Records Shared • ${pass.isRevoked ? 'Session Inactive' : pass.timeRemaining}",
              style: const TextStyle(
                fontSize: 13.5,
                color: BioLensColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Divider(color: BioLensColors.border, height: 24),

            // Responsive Actions Wrap (prevents horizontal overflow on 360dp-390dp phones)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: pass.isRevoked
                      ? null
                      : () => QrPassDialog.show(context, pass),
                  icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                  label: const Text(
                    "Show QR",
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BioLensColors.forest,
                    side: const BorderSide(
                      color: BioLensColors.forest,
                      width: 1.2,
                    ),
                    shape: BioLensShapes.superellipse(
                      radius: 18,
                    ) as OutlinedBorder,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
                if (!pass.isRevoked)
                  OutlinedButton.icon(
                    onPressed: () => _showEditPassModal(context, state, pass),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 15,
                      color: BioLensColors.forest,
                    ),
                    label: const Text(
                      "Edit",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BioLensColors.forest,
                      side: const BorderSide(
                        color: BioLensColors.forest,
                        width: 1.2,
                      ),
                      shape: BioLensShapes.superellipse(
                        radius: 18,
                      ) as OutlinedBorder,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () {
                    final sharedReportModels = widget.reportsStore.reports
                        .where(
                          (r) => pass.reportTitles.any(
                            (t) =>
                                r.title.toLowerCase().contains(
                                  t.toLowerCase(),
                                ) ||
                                t.toLowerCase().contains(r.title.toLowerCase()),
                          ),
                        )
                        .toList();

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DoctorViewScreen(
                          reports: sharedReportModels.isNotEmpty
                              ? sharedReportModels
                              : null,
                          sessionTitle: cardTitle,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text(
                    "Preview",
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BioLensColors.textPrimary,
                    side: const BorderSide(
                      color: BioLensColors.border,
                      width: 1.2,
                    ),
                    shape: BioLensShapes.superellipse(
                      radius: 18,
                    ) as OutlinedBorder,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
                if (!pass.isRevoked)
                  InkWell(
                    onTap: () => state.revokeDoctorPass(pass.id),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.dangerLight,
                        shape: BioLensShapes.superellipse(radius: 16),
                      ),
                      child: const Text(
                        "Revoke",
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.danger,
                        ),
                      ),
                    ),
                  )
                else
                  InkWell(
                    onTap: () => _showReactivateDialog(context, state, pass),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 16),
                      ),
                      child: const Text(
                        "Reactivate",
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showReactivateDialog(
    BuildContext context,
    DoctorShareState state,
    DoctorSharePassModel pass,
  ) {
    String selectedTime = "24 Hours";
    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.refresh_rounded,
                  color: BioLensColors.forest,
                  size: 24,
                ),
                SizedBox(width: 8),
                Text(
                  "Reactivate Session",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Choose new validity duration to reactivate this doctor access link:",
                  style: TextStyle(
                    fontSize: 13.5,
                    color: BioLensColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ["1 Hour", "24 Hours", "7 Days", "14 Days"].map((
                    duration,
                  ) {
                    final isSel = selectedTime == duration;
                    return InkWell(
                      onTap: () =>
                          setDialogState(() => selectedTime = duration),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSel
                              ? BioLensColors.forest
                              : BioLensColors.scaffoldBackground,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSel
                                ? BioLensColors.forest
                                : BioLensColors.border,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          duration,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isSel
                                ? Colors.white
                                : BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    color: BioLensColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  state.reactivateDoctorPass(pass.id, selectedTime);
                  Navigator.pop(dialogCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        "Session reactivated with $selectedTime validity!",
                      ),
                      backgroundColor: BioLensColors.forest,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.forest,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                ),
                child: const Text(
                  "Reactivate",
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditPassModal(
    BuildContext context,
    DoctorShareState state,
    DoctorSharePassModel pass,
  ) {
    final Set<String> editedReportIds = {};
    for (final r in widget.reportsStore.reports) {
      if (pass.reportTitles.any(
        (t) =>
            r.title.toLowerCase().contains(t.toLowerCase()) ||
            t.toLowerCase().contains(r.title.toLowerCase()),
      )) {
        editedReportIds.add(r.id);
      }
    }
    if (editedReportIds.isEmpty && widget.reportsStore.reports.isNotEmpty) {
      editedReportIds.add(widget.reportsStore.reports.first.id);
    }

    String editedDuration = "24 Hours";
    bool editIsCustomDuration = false;
    int editCustomValue = 24;
    String editCustomUnit = "Hours";

    if ([
      "1 Hour",
      "24 Hours",
      "7 Days",
      "14 Days",
      "30 Days",
    ].contains(pass.duration)) {
      editedDuration = pass.duration;
      editIsCustomDuration = false;
    } else if (pass.duration.isNotEmpty) {
      final parts = pass.duration.trim().split(" ");
      if (parts.length >= 2 && int.tryParse(parts[0]) != null) {
        editCustomValue = int.tryParse(parts[0]) ?? 24;
        editCustomUnit = parts[1];
        editIsCustomDuration = true;
      } else {
        editedDuration = pass.duration;
      }
    } else if (pass.expiryText.contains("1 Hour")) {
      editedDuration = "1 Hour";
    } else if (pass.expiryText.contains("7 Days")) {
      editedDuration = "7 Days";
    } else if (pass.expiryText.contains("24 Hours")) {
      editedDuration = "24 Hours";
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final mediaQuery = MediaQuery.of(ctx);

          return Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.88,
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                (mediaQuery.viewInsets.bottom > 0
                        ? mediaQuery.viewInsets.bottom
                        : mediaQuery.viewPadding.bottom) +
                    20,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            "Edit Active Share Session",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.textPrimary,
                              letterSpacing: -0.3,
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

                    // Section 1: Shared Reports Header with Select All / Deselect All Toggle
                    Builder(
                      builder: (context) {
                        final bool allSelected =
                            editedReportIds.length ==
                            widget.reportsStore.reports.length;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                "Shared Laboratory Records (${editedReportIds.length} of ${widget.reportsStore.reports.length})",
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: BioLensColors.textPrimary,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                setModalState(() {
                                  if (allSelected) {
                                    editedReportIds.clear();
                                  } else {
                                    editedReportIds.clear();
                                    editedReportIds.addAll(
                                      widget.reportsStore.reports.map(
                                        (r) => r.id,
                                      ),
                                    );
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: ShapeDecoration(
                                  color: allSelected
                                      ? BioLensColors.forest
                                      : BioLensColors.mint,
                                  shape: BioLensShapes.superellipse(radius: 12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      allSelected
                                          ? Icons.check_circle_rounded
                                          : Icons
                                                .radio_button_unchecked_rounded,
                                      size: 14,
                                      color: allSelected
                                          ? Colors.white
                                          : BioLensColors.forest,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      allSelected
                                          ? "Deselect All"
                                          : "Select All",
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: allSelected
                                            ? Colors.white
                                            : BioLensColors.forest,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),

                    // In-place Report List with toggles for adding and removing
                    Column(
                      children: widget.reportsStore.reports.map((report) {
                        final bool isIncluded = editedReportIds.contains(
                          report.id,
                        );
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () {
                              setModalState(() {
                                if (isIncluded) {
                                  editedReportIds.remove(report.id);
                                } else {
                                  editedReportIds.add(report.id);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: ShapeDecoration(
                                color: isIncluded
                                    ? BioLensColors.surfaceTinted
                                    : Colors.white,
                                shape: BioLensShapes.superellipse(
                                  radius: 18,
                                  side: BorderSide(
                                    color: isIncluded
                                        ? BioLensColors.forest
                                        : BioLensColors.border,
                                    width: isIncluded ? 1.4 : 1.0,
                                  ),
                                ),
                                shadows: isIncluded
                                    ? BioLensShapes.subtleGreenHalo
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: ShapeDecoration(
                                      color: isIncluded
                                          ? BioLensColors.mint
                                          : BioLensColors.scaffoldBackground,
                                      shape: BioLensShapes.superellipse(
                                        radius: 12,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.description_rounded,
                                      color: isIncluded
                                          ? BioLensColors.forest
                                          : BioLensColors.textMuted,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          report.title,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: isIncluded
                                                ? BioLensColors.forest
                                                : BioLensColors.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          "${report.date} • ${report.labName}",
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: BioLensColors.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Switch.adaptive(
                                    value: isIncluded,
                                    activeThumbColor: BioLensColors.forest,
                                    activeTrackColor: BioLensColors.mint,
                                    onChanged: (val) {
                                      setModalState(() {
                                        if (val) {
                                          editedReportIds.add(report.id);
                                        } else {
                                          editedReportIds.remove(report.id);
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 18),

                    // Section 2: Validity Duration displayed in the usual way (Presets vs Custom Time)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const Text(
                          "Validity Duration",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        Container(
                          decoration: ShapeDecoration(
                            color: BioLensColors.scaffoldBackground,
                            shape: BioLensShapes.superellipse(
                              radius: 12,
                              side: const BorderSide(
                                color: BioLensColors.border,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.all(2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => setModalState(
                                  () => editIsCustomDuration = false,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: !editIsCustomDuration
                                        ? BioLensColors.forest
                                        : Colors.transparent,
                                    shape: BioLensShapes.superellipse(
                                      radius: 10,
                                    ),
                                  ),
                                  child: Text(
                                    "Presets",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: !editIsCustomDuration
                                          ? Colors.white
                                          : BioLensColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => setModalState(
                                  () => editIsCustomDuration = true,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: editIsCustomDuration
                                        ? BioLensColors.forest
                                        : Colors.transparent,
                                    shape: BioLensShapes.superellipse(
                                      radius: 10,
                                    ),
                                  ),
                                  child: Text(
                                    "Custom Time",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: editIsCustomDuration
                                          ? Colors.white
                                          : BioLensColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (!editIsCustomDuration)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            [
                              "1 Hour",
                              "24 Hours",
                              "7 Days",
                              "14 Days",
                              "30 Days",
                            ].map((dur) {
                              final isSel = editedDuration == dur;
                              return InkWell(
                                onTap: () =>
                                    setModalState(() => editedDuration = dur),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: isSel
                                        ? BioLensColors.forest
                                        : Colors.white,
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
                                  child: Text(
                                    dur,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: isSel
                                          ? Colors.white
                                          : BioLensColors.textPrimary,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: ShapeDecoration(
                          color: Colors.white,
                          shape: BioLensShapes.superellipse(
                            radius: 18,
                            side: BorderSide(
                              color: BioLensColors.forest.withValues(
                                alpha: 0.25,
                              ),
                              width: 1.2,
                            ),
                          ),
                          shadows: [
                            BoxShadow(
                              color: BioLensColors.forest.withValues(
                                alpha: 0.05,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Stepper decrement
                                    InkWell(
                                      onTap: () {
                                        if (editCustomValue > 1) {
                                          setModalState(
                                            () => editCustomValue--,
                                          );
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color:
                                              BioLensColors.scaffoldBackground,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: BioLensColors.border,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.remove,
                                          size: 18,
                                          color: BioLensColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),

                                    // Value
                                    Container(
                                      width: 44,
                                      alignment: Alignment.center,
                                      child: Text(
                                        "$editCustomValue",
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                          color: BioLensColors.forest,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),

                                    // Increment
                                    InkWell(
                                      onTap: () {
                                        setModalState(() => editCustomValue++);
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color:
                                              BioLensColors.scaffoldBackground,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: BioLensColors.border,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.add,
                                          size: 18,
                                          color: BioLensColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // Unit Selector
                                Container(
                                  decoration: ShapeDecoration(
                                    color: BioLensColors.scaffoldBackground,
                                    shape: BioLensShapes.superellipse(
                                      radius: 12,
                                      side: const BorderSide(
                                        color: BioLensColors.border,
                                      ),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: ["Hours", "Days", "Weeks"].map((
                                      unit,
                                    ) {
                                      final bool isSel = editCustomUnit == unit;
                                      return InkWell(
                                        onTap: () => setModalState(
                                          () => editCustomUnit = unit,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 150,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 5,
                                          ),
                                          decoration: ShapeDecoration(
                                            color: isSel
                                                ? BioLensColors.forest
                                                : Colors.transparent,
                                            shape: BioLensShapes.superellipse(
                                              radius: 10,
                                            ),
                                          ),
                                          child: Text(
                                            unit,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: isSel
                                                  ? Colors.white
                                                  : BioLensColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "The pass will remain valid for $editCustomValue $editCustomUnit.",
                              style: const TextStyle(
                                fontSize: 12,
                                color: BioLensColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: editedReportIds.isEmpty
                            ? null
                            : () {
                                final selectedReports = widget
                                    .reportsStore
                                    .reports
                                    .where(
                                      (r) => editedReportIds.contains(r.id),
                                    )
                                    .toList();
                                final finalDuration = editIsCustomDuration
                                    ? "$editCustomValue $editCustomUnit"
                                    : editedDuration;
                                state.updateDoctorPass(
                                  pass.id,
                                  reportsCount: editedReportIds.length,
                                  duration: finalDuration,
                                  reportTitles: selectedReports
                                      .map((r) => r.title)
                                      .toList(),
                                );
                                Navigator.pop(modalCtx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      "Session updated: ${editedReportIds.length} reports, $finalDuration validity!",
                                    ),
                                    backgroundColor: BioLensColors.forest,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          "Save Changes",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BioLensColors.forest,
                          foregroundColor: Colors.white,
                          shape: BioLensShapes.superellipse(
                            radius: 20,
                          ) as OutlinedBorder,
                          elevation: 0,
                        ),
                      ),
                    ),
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

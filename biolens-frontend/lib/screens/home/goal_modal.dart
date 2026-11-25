import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';

class GoalSettingModal extends StatefulWidget {
  final BioLensAppState appState;

  const GoalSettingModal({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GoalSettingModal(appState: state),
    );
  }

  @override
  State<GoalSettingModal> createState() => _GoalSettingModalState();
}

class _GoalSettingModalState extends State<GoalSettingModal> {
  int _selectedOption = 0; // 0 for Option A, 1 for Option B
  late TextEditingController _targetValCtrl;
  late TextEditingController _targetDateCtrl;

  @override
  void initState() {
    super.initState();
    _targetValCtrl = TextEditingController(
      text: widget.appState.goal.targetValue.toInt().toString(),
    );
    _targetDateCtrl = TextEditingController(
      text: widget.appState.goal.targetDate,
    );
  }

  @override
  void dispose() {
    _targetValCtrl.dispose();
    _targetDateCtrl.dispose();
    super.dispose();
  }

  void _saveGoal() {
    final double? val = double.tryParse(_targetValCtrl.text);
    if (val != null) {
      widget.appState.updateGoal(val, _targetDateCtrl.text);
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Personal Health Goal updated: ≤ ${_targetValCtrl.text} mg/dL by ${_targetDateCtrl.text}",
        ),
        backgroundColor: BioLensColors.primaryDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "PERSONAL HEALTH GOAL",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: BioLensColors.primary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Configure Biomarker Target",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: BioLensColors.mintBackground,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(color: BioLensColors.borderLight, height: 24),

            // Select Tracked Biomarker
            const Text(
              "SELECT TRACKED BIOMARKER",
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: BioLensColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: BioLensColors.mintBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: BioLensColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Fasting Blood Glucose (Current: 115 mg/dL)",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  Icon(Icons.arrow_drop_down, color: BioLensColors.textPrimary),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Choose Goal Definition Method
            const Text(
              "Choose Goal Definition Method:",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            // Option A
            InkWell(
              onTap: () {
                setState(() {
                  _selectedOption = 0;
                  _targetValCtrl.text = "99";
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _selectedOption == 0
                      ? BioLensColors.mintBackground
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedOption == 0
                        ? BioLensColors.primary
                        : BioLensColors.border,
                    width: _selectedOption == 0 ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Option A: Auto-Suggested Reference Range",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: BioLensColors.primaryDark,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "Default",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Uses Asiri Health Lab's normal upper boundary extracted via OCR (≤ 99 mg/dL).",
                      style: TextStyle(
                        fontSize: 12,
                        color: BioLensColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Option B
            InkWell(
              onTap: () {
                setState(() {
                  _selectedOption = 1;
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _selectedOption == 1
                      ? BioLensColors.mintBackground
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _selectedOption == 1
                        ? BioLensColors.primary
                        : BioLensColors.border,
                    width: _selectedOption == 1 ? 1.5 : 1,
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Option B: Custom Doctor-Advised Target",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Enter a personalized numerical goal recommended by your physician.",
                      style: TextStyle(
                        fontSize: 12,
                        color: BioLensColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Row for Target Value & Target Date
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "TARGET VALUE (MG/DL)",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _targetValCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: BioLensColors.mintBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "TARGET DATE",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _targetDateCtrl,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: BioLensColors.mintBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveGoal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.primaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  "Save Health Goal",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

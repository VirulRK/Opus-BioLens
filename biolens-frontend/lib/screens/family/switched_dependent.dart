import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';

class SwitchedDependentWidget extends StatefulWidget {
  final BioLensAppState appState;

  const SwitchedDependentWidget({super.key, required this.appState});

  @override
  State<SwitchedDependentWidget> createState() =>
      _SwitchedDependentWidgetState();
}

class _SwitchedDependentWidgetState extends State<SwitchedDependentWidget> {
  late TextEditingController _nameCtrl;
  late TextEditingController _dobCtrl;
  late TextEditingController _relCtrl;

  @override
  void initState() {
    super.initState();
    final profile = widget.appState.switchedProfile!;
    _nameCtrl = TextEditingController(text: profile.name);
    _dobCtrl = TextEditingController(text: profile.dob ?? "1942-07-19");
    _relCtrl = TextEditingController(text: profile.relationship);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dobCtrl.dispose();
    _relCtrl.dispose();
    super.dispose();
  }

  void _saveChanges() {
    widget.appState.updateDependentProfile(
      widget.appState.switchedProfile!.id,
      _nameCtrl.text,
      _dobCtrl.text,
      _relCtrl.text,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Dependent profile details updated successfully!"),
        backgroundColor: BioLensColors.primaryDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: BioLensColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: BioLensColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                "CAREGIVER-CREATED DEPENDENT (ISDEPENDENTACCOUNT = TRUE)",
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.primaryDark,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Title
            const Text(
              "Editable Dependent Profile Details",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Because you created and manage this dependent sub-profile (no separate email required), you have full permission to edit their details:",
              style: TextStyle(
                fontSize: 12,
                color: BioLensColors.textMuted,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 18),

            // Input: Dependent Full Name
            const Text(
              "DEPENDENT FULL NAME",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: BioLensColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                filled: true,
                fillColor: BioLensColors.mintBackground,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: BioLensColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: BioLensColors.border),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Row: Date of Birth & Relationship
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "DATE OF BIRTH",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _dobCtrl,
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
                        "RELATIONSHIP",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _relCtrl,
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

            // Save Changes Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.primaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  "Save Dependent Profile Changes",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

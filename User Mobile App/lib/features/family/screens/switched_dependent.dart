import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/session_state.dart';

import '../state/family_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';

class SwitchedDependentWidget extends StatefulWidget {
  final FamilyState familyState;
  final SessionState sessionState;

  const SwitchedDependentWidget({
    super.key,
    required this.familyState,
    required this.sessionState,
  });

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
    final profile = widget.sessionState.switchedProfile!;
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
    widget.familyState.updateDependentProfile(
      widget.sessionState.switchedProfile!.id,
      _nameCtrl.text,
      _dobCtrl.text,
      _relCtrl.text,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Dependent profile details updated successfully!",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: BioLensColors.forest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Container(
        padding: const EdgeInsets.all(22),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: BioLensColors.mint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                "CAREGIVER-MANAGED DEPENDENT",
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: BioLensColors.forest,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Title
            const Text(
              "Editable Dependent Profile Details",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Because you manage this dependent sub-profile, you have full administrative permission to edit their details:",
              style: TextStyle(
                fontSize: 14,
                color: BioLensColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),

            // Input: Dependent Full Name
            const Text(
              "Dependent Full Name",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: BioLensColors.textPrimary,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: BioLensColors.scaffoldBackground,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: BioLensColors.border,
                    width: 1.2,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: BioLensColors.border,
                    width: 1.2,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: BioLensColors.forest,
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Row: Date of Birth & Relationship
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Date of Birth",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _dobCtrl,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: BioLensColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: BioLensColors.scaffoldBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.forest,
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Relationship",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _relCtrl,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: BioLensColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: BioLensColors.scaffoldBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.forest,
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Save Changes Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.forest,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: const Text(
                  "Save Profile Changes",
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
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

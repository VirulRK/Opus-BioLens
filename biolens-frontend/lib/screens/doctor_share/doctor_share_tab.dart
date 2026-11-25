import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';
import 'qr_pass_dialog.dart';
import 'doctor_view_screen.dart';

class DoctorShareTab extends StatefulWidget {
  final BioLensAppState appState;

  const DoctorShareTab({super.key, required this.appState});

  @override
  State<DoctorShareTab> createState() => _DoctorShareTabState();
}

class _DoctorShareTabState extends State<DoctorShareTab> {
  final Set<String> _selectedReportIds = {"REP-01", "REP-02"};
  String _selectedDuration = "24 Hours";

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Unbiased Clinical Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFD6F5E7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.medical_services_outlined,
                  size: 13,
                  color: BioLensColors.primaryDark,
                ),
                SizedBox(width: 4),
                Text(
                  "UNBIASED CLINICAL SHARING",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: BioLensColors.primaryDark,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Title
          const Text(
            "Temporary Doctor Access",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),

          // Official Lab Data Only Notice Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: BioLensColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("🛡️", style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 11.5,
                        color: BioLensColors.textSecondary,
                        height: 1.35,
                      ),
                      children: [
                        TextSpan(
                          text: "Official Lab Data Only: ",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: BioLensColors.primaryDark,
                          ),
                        ),
                        TextSpan(
                          text: "Shared passes display verified laboratory PDFs and biomarker tables only (no AI commentary) so your doctor's clinical opinion remains uninfluenced.",
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 1. Select Reports to Share
          Text(
            "1. Select Reports to Share (${_selectedReportIds.length} Selected)",
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),

          // Checkbox List of Reports
          ...state.reports.map((report) {
            final isChecked = _selectedReportIds.contains(report.id);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isChecked
                      ? BioLensColors.primary
                      : BioLensColors.border,
                  width: isChecked ? 1.5 : 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: CheckboxListTile(
                  value: isChecked,
                  activeColor: BioLensColors.primaryDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  title: Text(
                    report.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    "${report.date} • ${report.labName}",
                    style: const TextStyle(
                      fontSize: 11,
                      color: BioLensColors.textMuted,
                    ),
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedReportIds.add(report.id);
                      } else {
                        _selectedReportIds.remove(report.id);
                      }
                    });
                  },
                ),
              ),
            );
          }),
          const SizedBox(height: 12),

          // Duration Pills Row
          Row(
            children: [
              _buildDurationPill("1 Hour", Icons.timer_outlined),
              const SizedBox(width: 8),
              _buildDurationPill("24 Hours", Icons.calendar_today_outlined),
              const SizedBox(width: 8),
              _buildDurationPill("7 Days", Icons.date_range_outlined),
            ],
          ),
          const SizedBox(height: 14),

          // Generate Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                if (state.isViewOnlyMode) {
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
                    _selectedDuration,
                  );
                  QrPassDialog.show(context, state.doctorPasses.first);
                }
              },
              icon: const Icon(Icons.qr_code, size: 18),
              label: const Text(
                "Generate QR & Share Link",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: BioLensColors.primaryDark,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Active Passes Section
          const Text(
            "Active Shared Passes",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),

          ...state.doctorPasses.map(
            (pass) => _buildActivePassCard(context, state, pass),
          ),
        ],
      ),
    );
  }

  Widget _buildActivePassCard(
    BuildContext context,
    BioLensAppState state,
    DoctorSharePassModel pass,
  ) {
    if (pass.isRevoked) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BioLensColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cancel_outlined,
              color: BioLensColors.danger,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              "${pass.token} — Revoked",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: BioLensColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Pill: Active — 42 mins remaining
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: BioLensColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                pass.timeRemaining,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          Text(
            "Consultation QR Pass #${pass.id}",
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "${pass.token} • ${pass.reportsCount} Official Lab Reports (No AI Bias)",
            style: const TextStyle(
              fontSize: 11,
              color: BioLensColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),

          // 3 Action Buttons: Show QR | Doctor View | Revoke
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => QrPassDialog.show(context, pass),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    side: const BorderSide(color: BioLensColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Show QR",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.primaryDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DoctorViewScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BioLensColors.primaryDark,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Doctor View",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => state.revokeDoctorPass(pass.id),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: BioLensColors.dangerLight,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Revoke",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.danger,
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

  Widget _buildDurationPill(String label, IconData icon) {
    final bool isSelected = _selectedDuration == label;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedDuration = label;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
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
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: isSelected ? Colors.white : BioLensColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? Colors.white
                      : BioLensColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

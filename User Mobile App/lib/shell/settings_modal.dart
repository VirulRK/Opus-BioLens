import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/features/auth/screens/login_screen.dart';
import 'package:biolens/shell/main_shell.dart';
import 'package:biolens/core/widgets/avatar_widget.dart';

import 'profile_modal.dart';

class SettingsModalSheet extends StatelessWidget {
  final BioLensAppState appState;

  const SettingsModalSheet({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SettingsModalSheet(appState: appState),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          MediaQuery.viewPaddingOf(context).bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: BioLensColors.forest,
                        size: 24,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Privacy Policy",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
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
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoSection(
                      icon: Icons.gavel_rounded,
                      title: "1. Sri Lanka PDPA Compliance",
                      description: "BioLens complies with the Sri Lanka Personal Data Protection Act (PDPA) No. 9 of 2022. Your personal identifiable information is securely stored, never sold, and processed strictly for health timeline analysis.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.auto_fix_high_rounded,
                      title: "2. Automatic AI Anonymization (sanitizePII)",
                      description: "Prior to sending optical character recognition (OCR) text to AI models for medical summarization, all sensitive data—including full patient names, National Identity Card (NIC) numbers, addresses, and phone numbers—are automatically detected and stripped.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.lock_outline_rounded,
                      title: "3. End-to-End Data Security",
                      description: "All uploaded biometric reports, trends, and laboratory parameters are stored with AES-256 bit encryption at rest and TLS 1.3 encryption in transit.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.key_rounded,
                      title: "4. Doctor Sharing & Access Controls",
                      description: "External physicians can only access specified reports when you generate an explicit time-limited QR/PIN pass. Doctor access logs are auditable, and permissions can be revoked at any second from your dashboard.",
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTermsAndConditions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          MediaQuery.viewPaddingOf(context).bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        color: BioLensColors.forest,
                        size: 24,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Terms & Conditions",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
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
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoSection(
                      icon: Icons.health_and_safety_outlined,
                      title: "1. Medical Informational Disclaimer",
                      description: "BioLens provides digital health timeline visualization, laboratory trend tracking, and artificial intelligence-assisted educational explanations. BioLens does NOT replace professional medical diagnosis, clinical treatment plans, or emergency healthcare services.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.folder_shared_outlined,
                      title: "2. Health Records Ownership",
                      description: "You retain full ownership of all lab reports uploaded to BioLens. You may export, share, or delete your health records and associated biomarker histories at any time.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.supervisor_account_outlined,
                      title: "3. Family & Dependent Delegation",
                      description: "By granting family members 'Privileged' or 'View-Only' roles, you consent to their ability to view or upload lab records on behalf of your profile as specified in the Family Tab.",
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordModal(BuildContext context) {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();

    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              20,
              24,
              MediaQuery.viewPaddingOf(context).bottom + 24,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.lock_reset_rounded,
                              color: BioLensColors.forest,
                              size: 24,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "Passwords",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: BioLensColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 22,
                          color: BioLensColors.textMuted,
                        ),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Update your account credentials to keep your health data secure.",
                    style: TextStyle(
                      fontSize: 13.5,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: BioLensColors.dangerLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: BioLensColors.danger,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: BioLensColors.danger,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Current Password
                  const Text(
                    "Current Password",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: currentPassCtrl,
                    obscureText: obscureCurrent,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: BioLensColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: "Enter current password",
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: BioLensColors.textMuted,
                      ),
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
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: BioLensColors.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: BioLensColors.forest,
                          width: 1.8,
                        ),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureCurrent
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: BioLensColors.textMuted,
                        ),
                        onPressed: () => setModalState(
                          () => obscureCurrent = !obscureCurrent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // New Password
                  const Text(
                    "New Password",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: newPassCtrl,
                    obscureText: obscureNew,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: BioLensColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: "At least 4 characters",
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: BioLensColors.textMuted,
                      ),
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
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: BioLensColors.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: BioLensColors.forest,
                          width: 1.8,
                        ),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureNew
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: BioLensColors.textMuted,
                        ),
                        onPressed: () =>
                            setModalState(() => obscureNew = !obscureNew),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Confirm New Password
                  const Text(
                    "Confirm New Password",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: confirmPassCtrl,
                    obscureText: obscureConfirm,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: BioLensColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: "Re-enter new password",
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: BioLensColors.textMuted,
                      ),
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
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: BioLensColors.border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: BioLensColors.forest,
                          width: 1.8,
                        ),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: BioLensColors.textMuted,
                        ),
                        onPressed: () => setModalState(
                          () => obscureConfirm = !obscureConfirm,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        final cur = currentPassCtrl.text.trim();
                        final nw = newPassCtrl.text.trim();
                        final conf = confirmPassCtrl.text.trim();

                        if (cur.isEmpty || nw.isEmpty || conf.isEmpty) {
                          setModalState(
                            () => errorMessage =
                                "Please fill in all password fields.",
                          );
                          return;
                        }
                        if (cur != appState.session.currentUser.password) {
                          setModalState(
                            () => errorMessage =
                                "Current password does not match.",
                          );
                          return;
                        }
                        if (nw.length < 4) {
                          setModalState(
                            () => errorMessage =
                                "New password must be at least 4 characters.",
                          );
                          return;
                        }
                        if (nw != conf) {
                          setModalState(
                            () => errorMessage =
                                "New password confirmation does not match.",
                          );
                          return;
                        }

                        appState.session.updatePassword(nw);
                        Navigator.pop(sheetCtx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Password updated successfully!"),
                            backgroundColor: BioLensColors.forest,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BioLensColors.forest,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        "Save New Password",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: BioLensColors.danger, size: 24),
            SizedBox(width: 10),
            Text(
              "Log Out",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: const Text(
          "Are you sure you want to log out of your BioLens account? You will need to log back in to access your health data.",
          style: TextStyle(
            fontSize: 14.5,
            color: BioLensColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              "Cancel",
              style: TextStyle(
                color: BioLensColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.pop(context);
              appState.auth.logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => LoginScreen(
                    authState: appState.auth,
                    sessionState: appState.session,
                    onLoginSuccess: (ctx) => Navigator.pushReplacement(
                      ctx,
                      MaterialPageRoute<void>(
                        builder: (_) => MainShell(appState: appState),
                      ),
                    ),
                  ),
                ),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.danger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              "Log Out",
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.settings_outlined,
                          color: BioLensColors.forest,
                          size: 24,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Settings & Account",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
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
              const SizedBox(height: 18),

              // 1. User Profile Hero Card (Click to edit previously entered profile data)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    ProfileDetailModalSheet.show(
                      context,
                      appState,
                      editMode: true,
                    );
                  },
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: BioLensColors.mint,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: BioLensColors.forest.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        BioLensAvatar(
                          user: appState.session.currentUser,
                          size: 54,
                          showBadge: true,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      appState.session.userName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: BioLensColors.textPrimary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: BioLensColors.forest,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      "Owner",
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                appState.session.userEmail,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: BioLensColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Row(
                                children: [
                                  Icon(
                                    Icons.edit_note_rounded,
                                    size: 14,
                                    color: BioLensColors.forest,
                                  ),
                                  SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      "Tap to edit profile data",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: BioLensColors.forest,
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
                          Icons.arrow_forward_ios_rounded,
                          size: 15,
                          color: BioLensColors.forest,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 2. Account & Security Section Title
              const Text(
                "Account & Security",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: BioLensColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              // Grouped Container
              Container(
                decoration: BioLensShapes.decoration(
                  color: Colors.white,
                  radius: 24,
                  borderColor: BioLensColors.border,
                  borderWidth: 1.2,
                  shadows: BioLensShapes.subtleGreenHalo,
                ),
                child: Column(
                  children: [
                    _buildSettingsTile(
                      context: context,
                      icon: Icons.shield_outlined,
                      title: "Privacy & Data",
                      subtitle: "Manage your health data sharing & AI rules",
                      onTap: () => _showPrivacyPolicy(context),
                    ),
                    const Divider(
                      height: 1,
                      indent: 68,
                      endIndent: 20,
                      color: BioLensColors.borderLight,
                    ),
                    _buildSettingsTile(
                      context: context,
                      icon: Icons.description_outlined,
                      title: "Terms & Conditions",
                      subtitle: "Medical disclaimer, consent & usage policy",
                      onTap: () => _showTermsAndConditions(context),
                    ),
                    const Divider(
                      height: 1,
                      indent: 68,
                      endIndent: 20,
                      color: BioLensColors.borderLight,
                    ),
                    _buildSettingsTile(
                      context: context,
                      icon: Icons.lock_outline_rounded,
                      title: "Passwords",
                      subtitle: "Change account password & credentials",
                      onTap: () => _showChangePasswordModal(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 3. Log Out Button
              InkWell(
                onTap: () => _confirmLogout(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: BioLensColors.dangerLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: BioLensColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: BioLensColors.danger,
                        size: 22,
                      ),
                      SizedBox(width: 10),
                      Text(
                        "Log Out",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.danger,
                        ),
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

  // Matching Image 2 list item style
  Widget _buildSettingsTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            // Circular light mint icon background with green icon (Matching Image 2)
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: BioLensColors.mint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: BioLensColors.forest, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: BioLensColors.textMuted,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildInfoSection({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BioLensColors.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: BioLensColors.forest, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: BioLensColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

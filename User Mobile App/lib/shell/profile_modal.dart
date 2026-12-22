import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/avatar_widget.dart';

class ProfileDetailModalSheet extends StatefulWidget {
  final BioLensAppState appState;
  final bool initialEditMode;

  const ProfileDetailModalSheet({
    super.key,
    required this.appState,
    this.initialEditMode = false,
  });

  static void show(
    BuildContext context,
    BioLensAppState appState, {
    bool editMode = false,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProfileDetailModalSheet(
        appState: appState,
        initialEditMode: editMode,
      ),
    );
  }

  @override
  State<ProfileDetailModalSheet> createState() =>
      _ProfileDetailModalSheetState();
}

class _ProfileDetailModalSheetState extends State<ProfileDetailModalSheet> {
  late bool _isEditing;
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _ageController;
  late TextEditingController _weightController;
  late String _selectedGender;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.initialEditMode;
    final user = widget.appState.session.currentUser;
    _nameController = TextEditingController(text: user.fullName);
    _emailController = TextEditingController(text: user.email);
    _ageController = TextEditingController(text: user.age);
    _weightController = TextEditingController(text: user.weight);
    _selectedGender = ["Male", "Female", "Other"].contains(user.gender)
        ? user.gender
        : "Male";
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _openAvatarPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (pickerCtx) => Container(
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          MediaQuery.viewPaddingOf(pickerCtx).bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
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
            const SizedBox(height: 20),
            const Text(
              "Choose Profile Avatar",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  ...kAvatarPresets.map((preset) {
                    final isSelected =
                        widget.appState.session.currentUser.profileImage ==
                        preset.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: InkWell(
                        onTap: () {
                          widget.appState.session.updateProfileImage(
                            preset.key,
                          );
                          setState(() {});
                          Navigator.pop(pickerCtx);
                        },
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? BioLensColors.forest
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: preset.backgroundColor,
                            ),
                            child: Icon(
                              preset.icon,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  // Initials avatar option showing user's initial letters
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: InkWell(
                      onTap: () {
                        widget.appState.session.updateProfileImage(null);
                        setState(() {});
                        Navigator.pop(pickerCtx);
                      },
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                widget
                                        .appState
                                        .session
                                        .currentUser
                                        .profileImage ==
                                    null
                                ? BioLensColors.forest
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: BioLensColors.mint,
                            border: Border.all(color: BioLensColors.border),
                          ),
                          child: Center(
                            child: Text(
                              widget.appState.session.currentUser.initials,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: BioLensColors.forest,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // + button to upload own picture (no functionality)
                  InkWell(
                    onTap: () {}, // No functionality as requested
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: BioLensColors.scaffoldBackground,
                          border: Border.all(
                            color: BioLensColors.border,
                            width: 1.5,
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.add_rounded,
                            size: 26,
                            color: BioLensColors.forest,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.session.currentUser;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewPaddingOf(context).bottom + 24,
      ),
      child: Column(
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
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      _isEditing
                          ? Icons.edit_note_rounded
                          : Icons.account_circle_outlined,
                      color: BioLensColors.forest,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEditing ? "Edit Profile Data" : "Profile Details",
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_isEditing)
                    IconButton(
                      icon: const Icon(
                        Icons.edit_note_rounded,
                        size: 24,
                        color: BioLensColors.forest,
                      ),
                      tooltip: "Edit Profile",
                      onPressed: () => setState(() => _isEditing = true),
                    ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: BioLensColors.textMuted,
                    ),
                    onPressed: () {
                      if (_isEditing && widget.initialEditMode) {
                        Navigator.pop(context);
                      } else if (_isEditing) {
                        setState(() => _isEditing = false);
                      } else {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Scrollable Body
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: _isEditing
                  ? _buildEditForm(context, user)
                  : _buildViewDetails(context, user),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewDetails(BuildContext context, UserProfileModel user) {
    return Column(
      children: [
        // Profile Avatar Hero
        Center(
          child: Stack(
            children: [
              BioLensAvatar(user: user, size: 90, showBadge: true),
              Positioned(
                right: -2,
                bottom: -2,
                child: InkWell(
                  onTap: _openAvatarPicker,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: BioLensColors.forest,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Name & Username
        Text(
          user.fullName,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "@${user.username} • ${user.email}",
          style: const TextStyle(
            fontSize: 14,
            color: BioLensColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),

        // Primary Health Profile Tag
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: BioLensColors.mint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: BioLensColors.forest,
                ),
                SizedBox(width: 6),
                Text(
                  "Primary Health Profile",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BioLensColors.forest,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Biometrics & Demographics Cards Grid
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                icon: Icons.cake_outlined,
                label: "Age",
                value: "${user.age} yrs",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                icon: Icons.person_outline_rounded,
                label: "Gender",
                value: user.gender,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                icon: Icons.monitor_weight_outlined,
                label: "Weight",
                value: "${user.weight} kg",
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Actions: Edit Profile & Change Avatar
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    "Edit Profile",
                    maxLines: 1,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.forest,
                  foregroundColor: Colors.white,
                  shape:
                      BioLensShapes.superellipse(radius: 18) as OutlinedBorder,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _openAvatarPicker,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    "Avatar",
                    maxLines: 1,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: BioLensColors.forest,
                  side: const BorderSide(
                    color: BioLensColors.border,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditForm(BuildContext context, UserProfileModel user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Full Name
        const Text(
          "Full Name",
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.person_rounded,
              color: BioLensColors.forest,
              size: 20,
            ),
            hintText: "Enter full name",
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: BioLensColors.forest,
                width: 1.5,
              ),
            ),
            filled: true,
            fillColor: BioLensColors.surfaceSoft,
          ),
        ),
        const SizedBox(height: 14),

        // 2. Email Address
        const Text(
          "Email Address",
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.email_outlined,
              color: BioLensColors.forest,
              size: 20,
            ),
            hintText: "Enter email address",
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: BioLensColors.forest,
                width: 1.5,
              ),
            ),
            filled: true,
            fillColor: BioLensColors.surfaceSoft,
          ),
        ),
        const SizedBox(height: 14),

        // 3. Age & Weight Row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Age (years)",
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.cake_outlined,
                        color: BioLensColors.forest,
                        size: 20,
                      ),
                      hintText: "e.g. 28",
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
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: BioLensColors.forest,
                          width: 1.5,
                        ),
                      ),
                      filled: true,
                      fillColor: BioLensColors.surfaceSoft,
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
                    "Weight (kg)",
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.monitor_weight_outlined,
                        color: BioLensColors.forest,
                        size: 20,
                      ),
                      hintText: "e.g. 68",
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
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: BioLensColors.forest,
                          width: 1.5,
                        ),
                      ),
                      filled: true,
                      fillColor: BioLensColors.surfaceSoft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 4. Gender Dropdown (Male, Female, Other)
        const Text(
          "Gender",
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedGender,
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.person_outline_rounded,
              color: BioLensColors.forest,
              size: 20,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: BioLensColors.forest,
                width: 1.5,
              ),
            ),
            filled: true,
            fillColor: BioLensColors.surfaceSoft,
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: BioLensColors.forest,
          ),
          items: ["Male", "Female", "Other"].map((g) {
            return DropdownMenuItem(
              value: g,
              child: Text(
                g,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedGender = val);
          },
        ),
        const SizedBox(height: 24),

        // 5. Save & Cancel Buttons
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: () {
              final name = _nameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Name cannot be empty"),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }
              widget.appState.session.updateProfileData(
                fullName: name,
                age: _ageController.text.trim().isNotEmpty
                    ? _ageController.text.trim()
                    : user.age,
                gender: _selectedGender,
                weight: _weightController.text.trim().isNotEmpty
                    ? _weightController.text.trim()
                    : user.weight,
                email: _emailController.text.trim().isNotEmpty
                    ? _emailController.text.trim()
                    : user.email,
              );
              setState(() => _isEditing = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text("Profile data updated successfully!"),
                  backgroundColor: BioLensColors.forest,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
            label: const Text(
              "Save Changes",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.forest,
              foregroundColor: Colors.white,
              shape: BioLensShapes.superellipse(radius: 20) as OutlinedBorder,
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () {
              if (widget.initialEditMode) {
                Navigator.pop(context);
              } else {
                setState(() => _isEditing = false);
              }
            },
            child: const Text(
              "Cancel",
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: BioLensColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: BioLensColors.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BioLensColors.forest.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: BioLensColors.forest),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 13,
                color: BioLensColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: BioLensColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

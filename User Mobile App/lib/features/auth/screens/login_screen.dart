import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/session_state.dart';

import '../state/auth_state.dart';

import 'package:biolens/core/theme/biolens_responsive.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/avatar_widget.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';
import 'package:biolens/core/widgets/wheel_date_picker.dart';

class LoginScreen extends StatefulWidget {
  final AuthState authState;
  final SessionState sessionState;
  final void Function(BuildContext context) onLoginSuccess;
  const LoginScreen({
    super.key,
    required this.authState,
    required this.sessionState,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _selectedProfileImage;
  DateTime _birthDate = DateTime(1998, 5, 20);

  int get _calculatedAge => WheelDatePickerWidget.calculateAge(_birthDate);

  late final TextEditingController _usernameCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _genderCtrl;
  late final TextEditingController _weightCtrl;

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController(
      text: widget.sessionState.currentUser.username,
    );
    _passwordCtrl = TextEditingController();
    _fullNameCtrl = TextEditingController();
    _genderCtrl = TextEditingController();
    _weightCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _fullNameCtrl.dispose();
    _genderCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _handleAuthAction() {
    setState(() => _errorMessage = null);

    if (_isLogin) {
      final error = widget.authState.loginUser(
        username: _usernameCtrl.text,
        password: _passwordCtrl.text,
      );

      if (error != null) {
        setState(() => _errorMessage = error);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: BioLensColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      widget.onLoginSuccess(context);
    } else {
      final error = widget.authState.registerUser(
        fullName: _fullNameCtrl.text,
        username: _usernameCtrl.text,
        password: _passwordCtrl.text,
        age: _calculatedAge.toString(),
        gender: _genderCtrl.text,
        weight: _weightCtrl.text,
        profileImage: _selectedProfileImage,
      );

      if (error != null) {
        setState(() => _errorMessage = error);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: BioLensColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      widget.onLoginSuccess(context);
    }
  }

  void _openProfilePicturePicker() {
    final urlCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (pickerCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(pickerCtx).viewInsets.bottom,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(pickerCtx).height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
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
                  const Row(
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        color: BioLensColors.forest,
                        size: 24,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Profile Picture (Optional)",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Select a preset avatar or enter an image link. You can also skip this step.",
                    style: TextStyle(
                      fontSize: 14,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Presets Wrap
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ...kAvatarPresets.map((preset) {
                          final isSelected =
                              _selectedProfileImage == preset.key;
                          return InkWell(
                            onTap: () {
                              setState(
                                () => _selectedProfileImage = preset.key,
                              );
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
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: urlCtrl,
                    decoration: InputDecoration(
                      hintText: "Or paste image URL (e.g. https://...)",
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: BioLensColors.textMuted,
                      ),
                      filled: true,
                      fillColor: BioLensColors.mintBackground,
                      prefixIcon: const Icon(
                        Icons.link,
                        size: 22,
                        color: BioLensColors.textMuted,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(
                          Icons.check_circle,
                          color: BioLensColors.forest,
                        ),
                        onPressed: () {
                          if (urlCtrl.text.trim().isNotEmpty) {
                            setState(
                              () => _selectedProfileImage = urlCtrl.text.trim(),
                            );
                          }
                          Navigator.pop(pickerCtx);
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_selectedProfileImage != null)
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          setState(() => _selectedProfileImage = null);
                          Navigator.pop(pickerCtx);
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          color: BioLensColors.danger,
                          size: 18,
                        ),
                        label: const Text(
                          "Remove Selected Picture",
                          style: TextStyle(
                            color: BioLensColors.danger,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: BioLensResponsive.maxPhoneContentWidth,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: BioLensColors.forest,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: BioLensColors.forest.withValues(alpha: 0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.monitor_heart,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _isLogin ? 'Welcome to BioLens' : 'Create Account',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isLogin
                          ? 'Your personal longitudinal health timeline.'
                          : 'Join to start tracking your biomarkers.',
                      style: const TextStyle(
                        fontSize: 15,
                        color: BioLensColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(32),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: Container(
                          padding: const EdgeInsets.all(26),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(color: Colors.white, width: 1.5),
                            boxShadow: [
                              ...BioLensShapes.subtleGreenHalo,
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Sign Up Profile Picture (Optional)
                              if (!_isLogin) ...[
                                Center(
                                  child: Column(
                                    children: [
                                      InkWell(
                                        onTap: _openProfilePicturePicker,
                                        borderRadius: BorderRadius.circular(40),
                                        child: Stack(
                                          children: [
                                            Container(
                                              width: 76,
                                              height: 76,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: BioLensColors.mint,
                                                border: Border.all(
                                                  color: BioLensColors.forest,
                                                  width: 2.5,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: BioLensColors.forest
                                                        .withValues(
                                                          alpha: 0.15,
                                                        ),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 3),
                                                  ),
                                                ],
                                              ),
                                              child: ClipOval(
                                                child:
                                                    _buildSelectedAvatarPreview(),
                                              ),
                                            ),
                                            Positioned(
                                              bottom: 0,
                                              right: 0,
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  6,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: BioLensColors.forest,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.camera_alt,
                                                  color: Colors.white,
                                                  size: 15,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        "Profile Picture (Optional)",
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: BioLensColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                  ),
                                ),

                                _buildTextField(
                                  'Full Name',
                                  'Enter your full name',
                                  Icons.badge_outlined,
                                  controller: _fullNameCtrl,
                                ),
                                const SizedBox(height: 16),
                                // Date of Birth 3-Wheel Date Picker & Dynamic Current Age Display
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Expanded(
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.cake_outlined,
                                                size: 18,
                                                color: BioLensColors.forest,
                                              ),
                                              SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  "Date of Birth",
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: BioLensColors
                                                        .textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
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
                                            shape: BioLensShapes.superellipse(
                                              radius: 10,
                                            ),
                                          ),
                                          child: Text(
                                            "Age: $_calculatedAge yrs",
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: BioLensColors.forest,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    WheelDatePickerWidget(
                                      initialDate: _birthDate,
                                      minDate: DateTime(1930, 1, 1),
                                      maxDate: DateTime.now(),
                                      height: 140,
                                      onDateChanged: (newDate) {
                                        setState(() {
                                          _birthDate = newDate;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        'Gender',
                                        'Male / Female',
                                        Icons.person_outline,
                                        controller: _genderCtrl,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _buildTextField(
                                        'Weight',
                                        'kg',
                                        Icons.monitor_weight_outlined,
                                        isNumber: true,
                                        controller: _weightCtrl,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                              ],

                              _buildTextField(
                                'Username',
                                'Enter your username',
                                Icons.person_outline,
                                controller: _usernameCtrl,
                              ),
                              const SizedBox(height: 16),

                              const Text(
                                'Password',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: BioLensColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _passwordCtrl,
                                obscureText: _obscurePassword,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: BioLensColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Enter your password',
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: BioLensColors.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
                                    color: BioLensColors.textMuted,
                                    size: 22,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: BioLensColors.textMuted,
                                      size: 22,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: BorderSide.none,
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.forest,
                                      width: 1.8,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 15,
                                  ),
                                ),
                              ),

                              if (_isLogin) ...[
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {},
                                    child: const Text(
                                      'Forgot Password?',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: BioLensColors.forest,
                                      ),
                                    ),
                                  ),
                                ),
                              ] else
                                const SizedBox(height: 20),

                              // Error Banner
                              if (_errorMessage != null) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: BioLensColors.dangerLight,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: BioLensColors.danger.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: BioLensColors.danger,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: const TextStyle(
                                            color: BioLensColors.danger,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              // Submit Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _handleAuthAction,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: BioLensColors.forest,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    elevation: 3,
                                  ),
                                  child: Text(
                                    _isLogin ? 'Log In' : 'Create Account',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),

                              if (_isLogin) ...[
                                const SizedBox(height: 14),
                                const Center(
                                  child: Text(
                                    "Demo Login: randinu / password123",
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: BioLensColors.textMuted,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _isLogin
                              ? "Don't have an account?"
                              : "Already have an account?",
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: BioLensColors.textSecondary,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isLogin = !_isLogin;
                              _errorMessage = null;
                              _passwordCtrl.clear();
                            });
                          },
                          child: Text(
                            _isLogin ? 'Sign Up' : 'Log In',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.forest,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedAvatarPreview() {
    if (_selectedProfileImage != null && _selectedProfileImage!.isNotEmpty) {
      final preset = kAvatarPresets
          .where((p) => p.key == _selectedProfileImage)
          .firstOrNull;
      if (preset != null) {
        return Container(
          color: preset.backgroundColor,
          child: Center(
            child: Icon(preset.icon, color: Colors.white, size: 36),
          ),
        );
      }
      if (_selectedProfileImage!.startsWith('http://') ||
          _selectedProfileImage!.startsWith('https://')) {
        return Image.network(
          _selectedProfileImage!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              const Icon(Icons.person, color: BioLensColors.forest, size: 38),
        );
      }
    }
    return const Center(
      child: Icon(Icons.person_outline, color: BioLensColors.forest, size: 40),
    );
  }

  Widget _buildTextField(
    String label,
    String hint,
    IconData icon, {
    bool isNumber = false,
    TextEditingController? controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(
            fontSize: 15,
            color: BioLensColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 14,
              color: BioLensColors.textMuted,
            ),
            filled: true,
            fillColor: Colors.white,
            prefixIcon: Icon(icon, color: BioLensColors.textMuted, size: 22),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(
                color: BioLensColors.forest,
                width: 1.8,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}

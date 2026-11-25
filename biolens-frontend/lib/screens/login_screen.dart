import 'dart:ui';

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/biolens_theme.dart';
import '../widgets/avatar_widget.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  final BioLensAppState appState;
  const LoginScreen({super.key, required this.appState});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true;
  bool _obscurePassword = true;
  String? _errorMessage;
  String? _selectedProfileImage;

  late final TextEditingController _usernameCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _genderCtrl;
  late final TextEditingController _weightCtrl;

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController(
      text: widget.appState.currentUser.username,
    );
    _passwordCtrl = TextEditingController();
    _fullNameCtrl = TextEditingController();
    _ageCtrl = TextEditingController();
    _genderCtrl = TextEditingController();
    _weightCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _fullNameCtrl.dispose();
    _ageCtrl.dispose();
    _genderCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _handleAuthAction() {
    setState(() => _errorMessage = null);

    if (_isLogin) {
      // 1. Authenticate existing account & check password constraint
      final error = widget.appState.loginUser(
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

      // Successful login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainShell(appState: widget.appState),
        ),
      );
    } else {
      // 2. Register brand new account with optional profile picture
      final error = widget.appState.registerUser(
        fullName: _fullNameCtrl.text,
        username: _usernameCtrl.text,
        password: _passwordCtrl.text,
        age: _ageCtrl.text,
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

      // Successful registration
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainShell(appState: widget.appState),
        ),
      );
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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BioLensColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: BioLensColors.primary,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Profile Picture (Optional)",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Select a preset avatar or enter an image link. You can also skip this step.",
                style: TextStyle(fontSize: 12, color: BioLensColors.textMuted),
              ),
              const SizedBox(height: 16),

              // Presets Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ...kAvatarPresets.map((preset) {
                    final isSelected = _selectedProfileImage == preset.key;
                    return InkWell(
                      onTap: () {
                        setState(() => _selectedProfileImage = preset.key);
                        Navigator.pop(pickerCtx);
                      },
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? BioLensColors.primary
                                : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: preset.backgroundColor,
                          ),
                          child: Icon(
                            preset.icon,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 18),

              // Photo URL Option
              TextField(
                controller: urlCtrl,
                decoration: InputDecoration(
                  hintText: "Or paste image URL (e.g. https://...)",
                  hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
                  filled: true,
                  fillColor: BioLensColors.mintBackground,
                  prefixIcon: const Icon(
                    Icons.link,
                    size: 20,
                    color: Colors.grey,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(
                      Icons.check_circle,
                      color: BioLensColors.primary,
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
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Clear/Skip Option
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
                      size: 16,
                    ),
                    label: const Text(
                      "Remove Selected Picture",
                      style: TextStyle(
                        color: BioLensColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFE6F4EE),
                  Color(0xFFF2F7F5),
                  Color(0xFFDDF0E8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // Decorative Glowing Orbs
          Positioned(
            top: -50,
            right: -50,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFA7F3D0).withOpacity(0.5),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF6EE7B7).withOpacity(0.3),
                ),
              ),
            ),
          ),

          // Main Glassmorphic Form
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E7A50),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0E7A50).withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.monitor_heart,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _isLogin ? 'Welcome to BioLens' : 'Create Account',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLogin
                        ? 'Your personal longitudinal health timeline.'
                        : 'Join to start tracking your biomarkers.',
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 26),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.9),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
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
                                            width: 72,
                                            height: 72,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color:
                                                  BioLensColors.mintBackground,
                                              border: Border.all(
                                                color: BioLensColors.primary,
                                                width: 2,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: BioLensColors.primary
                                                      .withValues(alpha: 0.15),
                                                  blurRadius: 8,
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
                                              padding: const EdgeInsets.all(5),
                                              decoration: const BoxDecoration(
                                                color: BioLensColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.camera_alt,
                                                color: Colors.white,
                                                size: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      "Profile Picture (Optional)",
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: BioLensColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                  ],
                                ),
                              ),

                              _buildTextField(
                                'Full Name',
                                'Enter your full name',
                                Icons.badge_outlined,
                                controller: _fullNameCtrl,
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTextField(
                                      'Age',
                                      'Yrs',
                                      Icons.cake_outlined,
                                      isNumber: true,
                                      controller: _ageCtrl,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildTextField(
                                      'Gender',
                                      'M/F/O',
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
                              const SizedBox(height: 14),
                            ],

                            _buildTextField(
                              'Username',
                              'Enter your username',
                              Icons.person_outline,
                              controller: _usernameCtrl,
                            ),
                            const SizedBox(height: 14),

                            const Text(
                              'Password',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _passwordCtrl,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                hintText: 'Enter your password',
                                hintStyle: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.9),
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  color: Colors.grey,
                                  size: 20,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: Colors.grey,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF0E7A50),
                                    width: 1.5,
                                  ),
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
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0E7A50),
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              const SizedBox(height: 18),

                            // Error Banner
                            if (_errorMessage != null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: BioLensColors.dangerLight,
                                  borderRadius: BorderRadius.circular(12),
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
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: const TextStyle(
                                          color: BioLensColors.danger,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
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
                                  backgroundColor: const Color(0xFF0E7A50),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 4,
                                  shadowColor: const Color(0xFF0E7A50)
                                      .withOpacity(0.4),
                                ),
                                child: Text(
                                  _isLogin ? 'Log In' : 'Create Account',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            if (_isLogin) ...[
                              const SizedBox(height: 10),
                              const Center(
                                child: Text(
                                  "Demo Login: randinu / password123",
                                  style: TextStyle(
                                    fontSize: 11,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _isLogin
                            ? "Don't have an account?"
                            : "Already have an account?",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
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
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0E7A50),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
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
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.person, color: BioLensColors.primary, size: 36),
        );
      }
    }
    return const Center(
      child: Icon(Icons.person_outline, color: BioLensColors.primary, size: 38),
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
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
            filled: true,
            fillColor: Colors.white.withOpacity(0.9),
            prefixIcon: Icon(icon, color: Colors.grey, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: Color(0xFF0E7A50),
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }
}

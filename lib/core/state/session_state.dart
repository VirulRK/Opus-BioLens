import 'package:flutter/foundation.dart';

import '../models/family_model.dart';
import '../models/user_model.dart';

/// Shared session state holding the authenticated user, directory lookup,
/// and caregiver profile-switching context (zero cross-feature imports).
class SessionState extends ChangeNotifier {
  final List<UserProfileModel> _registeredAccounts;
  late UserProfileModel _currentUser;
  FamilyProfileModel? _switchedProfile;

  SessionState({required List<UserProfileModel> initialAccounts})
    : _registeredAccounts = List<UserProfileModel>.from(initialAccounts) {
    _currentUser = _registeredAccounts.isNotEmpty
        ? _registeredAccounts.first
        : const UserProfileModel(
            fullName: 'BioLens User',
            username: 'user',
            password: 'password123',
          );
  }

  List<UserProfileModel> get registeredAccounts =>
      List.unmodifiable(_registeredAccounts);
  UserProfileModel get currentUser => _currentUser;
  String get userName => _currentUser.fullName;
  String get userEmail => _currentUser.email;

  FamilyProfileModel? get switchedProfile => _switchedProfile;
  bool get isSwitchedMode => _switchedProfile != null;
  bool get isViewOnlyMode => _switchedProfile?.role == AccessRole.viewOnly;
  bool get isPrivilegedMode => _switchedProfile?.role == AccessRole.privileged;
  bool get isDependentMode => _switchedProfile?.role == AccessRole.dependent;

  List<UserProfileModel> searchUsersByUsername(String query) {
    final clean = query.trim().toLowerCase().replaceAll('@', '');
    if (clean.isEmpty) {
      return _registeredAccounts
          .where(
            (acc) =>
                acc.username.toLowerCase() !=
                _currentUser.username.toLowerCase(),
          )
          .toList();
    }
    return _registeredAccounts.where((acc) {
      if (acc.username.toLowerCase() == _currentUser.username.toLowerCase()) {
        return false;
      }
      return acc.username.toLowerCase().contains(clean) ||
          acc.fullName.toLowerCase().contains(clean);
    }).toList();
  }

  void setAuthenticatedUser(UserProfileModel user) {
    _currentUser = user;
    _switchedProfile = null;
    notifyListeners();
  }

  void addRegisteredAccount(UserProfileModel account) {
    _registeredAccounts.add(account);
    _currentUser = account;
    _switchedProfile = null;
    notifyListeners();
  }

  void _replaceCurrentUser(UserProfileModel updated) {
    final idx = _registeredAccounts.indexWhere(
      (a) => a.username.toLowerCase() == _currentUser.username.toLowerCase(),
    );
    _currentUser = updated;
    if (idx != -1) {
      _registeredAccounts[idx] = updated;
    }
    notifyListeners();
  }

  void updateProfileImage(String? image) {
    _replaceCurrentUser(
      _currentUser.copyWith(
        profileImage: image,
        clearProfileImage: image == null,
      ),
    );
  }

  void updateProfileData({
    required String fullName,
    required String age,
    required String gender,
    required String weight,
    required String email,
  }) {
    _replaceCurrentUser(
      _currentUser.copyWith(
        fullName: fullName.trim(),
        age: age.trim(),
        gender: gender.trim(),
        weight: weight.trim(),
        email: email.trim(),
      ),
    );
  }

  void updateUserName(String name) {
    _replaceCurrentUser(_currentUser.copyWith(fullName: name));
  }

  void updatePassword(String newPassword) {
    _replaceCurrentUser(_currentUser.copyWith(password: newPassword));
  }

  void switchProfile(FamilyProfileModel profile) {
    _switchedProfile = profile;
    notifyListeners();
  }

  void switchBackToSelf() {
    _switchedProfile = null;
    notifyListeners();
  }

  void clearSwitchedProfile() {
    _switchedProfile = null;
    notifyListeners();
  }
}

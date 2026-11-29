import 'package:flutter/foundation.dart';
import 'package:biolens/core/models/user_model.dart';
import 'package:biolens/core/state/session_state.dart';

import '../data/auth_repository.dart';

class AuthState extends ChangeNotifier {
  final SessionState session;
  final VoidCallback onResetNavigation;

  AuthState({
    required AuthRepository repository,
    required this.session,
    required this.onResetNavigation,
  });

  UserProfileModel get currentUser => session.currentUser;

  String? loginUser({required String username, required String password}) {
    final cleanUser = username.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanUser.isEmpty) return 'Please enter your username.';
    if (cleanPass.isEmpty) return 'Please enter your password.';

    final accounts = session.registeredAccounts;
    final accountIndex = accounts.indexWhere(
      (acc) =>
          acc.username.toLowerCase() == cleanUser ||
          acc.fullName.toLowerCase() == cleanUser,
    );

    if (accountIndex == -1) {
      return 'Account does not exist. Please check your username or sign up.';
    }

    final account = accounts[accountIndex];
    if (account.password != cleanPass) {
      return 'Incorrect password. Please try again.';
    }

    session.setAuthenticatedUser(account);
    onResetNavigation();
    notifyListeners();
    return null;
  }

  String? registerUser({
    required String fullName,
    required String username,
    required String password,
    String? age,
    String? gender,
    String? weight,
    String? profileImage,
  }) {
    final cleanName = fullName.trim();
    final cleanUser = username.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanName.isEmpty) return 'Please enter your full name.';
    if (cleanUser.isEmpty) return 'Please enter a username.';
    if (cleanPass.isEmpty) return 'Please enter a password.';
    if (cleanPass.length < 4) {
      return 'Password must be at least 4 characters long.';
    }

    final exists = session.registeredAccounts.any(
      (acc) => acc.username.toLowerCase() == cleanUser,
    );
    if (exists) {
      return "Username '$username' is already registered. Please log in or choose another.";
    }

    final newAccount = UserProfileModel(
      fullName: cleanName,
      username: username.trim(),
      password: cleanPass,
      email: "${cleanUser.replaceAll(' ', '')}@example.com",
      age: age?.trim().isNotEmpty == true ? age!.trim() : '25',
      gender: gender?.trim().isNotEmpty == true
          ? gender!.trim()
          : 'Not Specified',
      weight: weight?.trim().isNotEmpty == true ? weight!.trim() : '65',
      profileImage: profileImage,
    );

    session.addRegisteredAccount(newAccount);
    onResetNavigation();
    notifyListeners();
    return null;
  }

  void logout() {
    session.clearSwitchedProfile();
    onResetNavigation();
    notifyListeners();
  }
}

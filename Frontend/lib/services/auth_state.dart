// This file keeps track of where the user is logged in (Bool), the role (whether CUSTOMER, EMPLOYEE, or MANAGER) and gets the user email as well

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:optiflow/services/token_service.dart';

class AuthState extends ChangeNotifier {
  String? _userRole;
  String? _userEmail;
  bool _isAuthenticated = false;

  String? get userRole => _userRole;
  String? get userEmail => _userEmail;
  bool get isAuthenticated => _isAuthenticated;

  // Initialize auth state from stored preferences
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _userRole = prefs.getString('userRole');
    _userEmail = prefs.getString('userEmail');
    _isAuthenticated = prefs.getBool('isAuthenticated') ?? false;
    notifyListeners();
  }

  // Login user
  Future<void> login(String email, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userEmail', email);
    await prefs.setString('userRole', role);
    await prefs.setBool('isAuthenticated', true);

    _userEmail = email;
    _userRole = role;
    _isAuthenticated = true;
    notifyListeners();
  }

  // Logout user
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userEmail');
    await prefs.remove('userRole');
    await prefs.setBool('isAuthenticated', false);

    // Also clear any stored auth token to avoid stale authentication state
    try {
      await TokenService.clearToken();
    } catch (_) {}

    _userEmail = null;
    _userRole = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  // Check if user has specific role
  bool hasRole(String role) {
    return _userRole?.toLowerCase() == role.toLowerCase();
  }
}

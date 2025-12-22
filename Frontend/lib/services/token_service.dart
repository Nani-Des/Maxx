import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class TokenService {
  static const String _tokenKey = 'auth_token';
  static const String _userRoleKey = 'user_role';

  // Save token and user info
  static Future<void> saveToken(String token, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userRoleKey, role);
  }

  // Get stored token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Get user role
  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleKey);
  }

  // Check if user is authenticated
  static Future<bool> isAuthenticated() async {
    final token = await getToken();
    if (token == null) return false;

    return !isTokenExpired(token); // Reused helper
  }

  // ✅ helper to Check if a given token is expired
  static bool isTokenExpired(String token) {
    final decoded = decodeToken(token);
    if (decoded == null) return true; // invalid token → treat as expired

    final exp = decoded['exp'];
    if (exp == null) return true; // no expiration in token → treat as expired

    final expiryDate = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
    return DateTime.now().isAfter(expiryDate);
  }

  // Clear stored data (logout)
  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userRoleKey);
  }

  // Decode JWT token to get user info
  static Map<String, dynamic>? decodeToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final resp = utf8.decode(base64Url.decode(normalized));
      return json.decode(resp);
    } catch (e) {
      return null;
    }
  }

  // Get user ID from token
  static int? getUserId(String token) {
    final decoded = decodeToken(token);
    return decoded?['userId'];
  }

  // Get user role from token
  static String? getRoleFromToken(String token) {
    final decoded = decodeToken(token);
    return decoded?['role'];
  }
}

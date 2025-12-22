import 'package:shared_preferences/shared_preferences.dart';
import 'package:optiflow/constants/api_constants.dart';

class ApiConfig {
  static Future<Map<String, String>> getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';

    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
    return headers;
  }

  static String get url => baseUrl;
}

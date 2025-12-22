import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';

// For Driver Assistants to be able to see what report is assigned to them.
class AssistantService {
  static Future<List<Map<String, dynamic>>> getMyAssignedReports() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final uri = Uri.parse('$baseUrl/api/assistant/reports');
    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map && body['reports'] is List) {
        return List<Map<String, dynamic>>.from(body['reports']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      return [];
    }

    throw Exception('Failed to fetch assigned reports: ${res.body}');
  }
}

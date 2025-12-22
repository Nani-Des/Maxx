import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';
import 'package:intl/intl.dart';

class BacklogService {
  /// Check if a given date is allowed for backlog for a report type.
  /// Calls GET /api/driver-report/backlog-requests/check or /api/bag/backlog-requests/check
  /// Query params: date=yyyy-MM-dd, reportType=DRIVER|BAGGER
  /// Returns a Map like { 'allowed': bool, 'backlogRequest': Map?, 'used': int }
  static Future<Map<String, dynamic>> checkPermissionForDate(
    DateTime date, {
    required String reportType,
    bool forBag = false,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token');
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final path = forBag
        ? '/api/bag/backlog-requests/check'
        : '/api/driver-report/backlog-requests/check';
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: {
      'date': dateStr,
      'reportType': reportType,
    });

    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) return body;
      return {'allowed': false};
    }

    // For 400/403 etc, parse body for message
    try {
      final bodyErr = jsonDecode(res.body);
      throw Exception(bodyErr['message'] ?? res.body);
    } catch (_) {
      throw Exception('Failed to check backlog permission: ${res.body}');
    }
  }
  // For the supervisor to create a request
  static Future<Map<String, dynamic>> createRequest(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token');
    final url = Uri.parse('$baseUrl/api/driver-report/backlog-requests');
    final res = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );
    if (res.statusCode == 201 || res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    final body = jsonDecode(res.body);
    throw Exception(body['message'] ?? res.body);
  }

  static Future<List<Map<String, dynamic>>> listRequests() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token');
    final url = Uri.parse('$baseUrl/api/manager/backlog-requests');
    final res = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is List) {
        return List<Map<String, dynamic>>.from(
          body.map((e) => Map<String, dynamic>.from(e as Map)),
        );
      }
      if (body is Map && body['items'] is List) {
        return List<Map<String, dynamic>>.from(
          (body['items'] as List).map(
            (e) => Map<String, dynamic>.from(e as Map),
          ),
        );
      }
      return <Map<String, dynamic>>[];
    }
    final body = jsonDecode(res.body);
    throw Exception(body['message'] ?? res.body);
  }

  // For manager to grant request to the supervisor
  static Future<void> grantRequest(
    int id, {
    required int durationHours,
    int? maxReports,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token');
    final url = Uri.parse('$baseUrl/api/manager/backlog-requests/$id/grant');
    final body = {'durationHours': durationHours};
    if (maxReports != null) body['maxReports'] = maxReports;
    final res = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return;
    final bodyErr = jsonDecode(res.body);
    throw Exception(bodyErr['message'] ?? res.body);
  }

  // For manager to reject request of the supervisor
  static Future<void> rejectRequest(int id) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token');
    final url = Uri.parse('$baseUrl/api/manager/backlog-requests/$id/reject');
    final res = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) return;
    final bodyErr = jsonDecode(res.body);
    throw Exception(bodyErr['message'] ?? res.body);
  }
}

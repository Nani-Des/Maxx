import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';

class DriverServices {
  /// Fetch paginated driver reports for the current authenticated driver.
  /// Uses query params `page` and `limit`. Returns a map with keys:
  /// { items: `List<Map<String,dynamic>>`, total: int }
  static Future<Map<String, dynamic>> fetchReports({
    int page = 1,
    int limit = 20,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    // Backend expects skip & take. Convert page/limit to skip/take for convenience.
    final skip = (page - 1) * limit;
    final take = limit;

    final url = Uri.parse(
      '$baseUrl/api/driver-report/my?skip=$skip&take=$take',
    );

    final res = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final items =
            (body['items'] as List<dynamic>?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            <Map<String, dynamic>>[];
        final total =
            body['totalCount'] is int
                ? body['totalCount'] as int
                : (body['total'] is int
                    ? body['total'] as int
                    : (body['count'] is int
                        ? body['count'] as int
                        : items.length));
        return {'items': items, 'total': total};
      }
      throw Exception('Unexpected response fetching driver reports');
    } else if (res.statusCode == 404) {
      return {'items': <Map<String, dynamic>>[], 'total': 0};
    } else {
      throw Exception('Failed to fetch reports: ${res.body}');
    }
  }

  /// Submit a driver report. `payload` should mirror the backend expected
  /// body: { loads: [{quantity, isFirstLoad}], quantitySold, giftQty, returnedQty, wasteQty, debtAmount, oldDebtPaid }
  /// This is now a supervisor task
  static Future<Map<String, dynamic>> submitReport(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/driver-report/submit');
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

    throw Exception('Failed to submit report: ${res.body}');
  }

  /// Approve a report (driver action)
  static Future<void> approveReport(String reportId) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/driver-report/${reportId.toString()}');
    final res = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'approved': true}),
    );

    if (res.statusCode == 200) return;
    throw Exception('Failed to approve report: ${res.body}');
  }

  /// Reject a report with a required reason
  static Future<void> rejectReport(String reportId, String reason) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/driver-report/${reportId.toString()}');
    final res = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'approved': false, 'reason': reason}),
    );

    if (res.statusCode == 200) return;
    throw Exception('Failed to reject report: ${res.body}');
  }

  /// Supervisor updates an existing driver report.
  /// Calls PATCH /api/driver-report/:id/update with the partial payload.
  static Future<Map<String, dynamic>> supervisorUpdateReport(
    dynamic reportId,
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    // Accept numeric ids or UUID/string ids; convert to string for URL.
    final url = Uri.parse(
      '$baseUrl/api/driver-report/${reportId.toString()}/update',
    );
    final res = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }

    throw Exception('Failed to update report: ${res.body}');
  }
}

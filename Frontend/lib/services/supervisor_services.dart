import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';
import 'package:intl/intl.dart';

class SupervisorServices {
  /// Fetch reports submitted by the authenticated supervisor.
  /// Accepts optional pagination (page, limit) and optional status filter
  /// ("pending", "approved", "rejected"). Returns a map: { items, total }
  static Future<Map<String, dynamic>> fetchSupervisorReports({
    int page = 1,
    int limit = 20,
    String? status,
    String? supervisorId,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final skip = (page - 1) * limit;
    final take = limit;

    final queryParams = <String, String>{
      'skip': skip.toString(),
      'take': take.toString(),
    };
    if (status != null && status.isNotEmpty) {
      queryParams['status'] = status;
    }
    if (supervisorId != null && supervisorId.isNotEmpty) {
      queryParams['supervisorId'] = supervisorId;
    }

    final uri = Uri.parse(
      '$baseUrl/api/driver-report/submitted',
    ).replace(queryParameters: queryParams);

    final res = await http.get(
      uri,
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
                : (body['total'] is int ? body['total'] as int : items.length);
        return {'items': items, 'total': total};
      }
      throw Exception('Unexpected response fetching supervisor reports');
    } else if (res.statusCode == 404) {
      return {'items': <Map<String, dynamic>>[], 'total': 0};
    } else {
      throw Exception('Failed to fetch supervisor reports: ${res.body}');
    }
  }

  // ==============================
  // ‼️=== Create Bagging Record (Supervisor) ===
  // ==============================
  /// Create a bagging record on behalf of a bagger (supervisor/manager)
  /// POST /api/bag/records
  static Future<Map<String, dynamic>> createBaggingRecord({
    required int numberOfBags,
    int? baggerId,
    DateTime? recordDate,
    int? backlogRequestId,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/bag/records');

    final body = <String, dynamic>{'numberOfBags': numberOfBags};
    if (baggerId != null) body['baggerId'] = baggerId;
    if (recordDate != null) {
      body['recordDate'] = DateFormat('yyyy-MM-dd').format(recordDate);
    }
    if (backlogRequestId != null) body['backlogRequestId'] = backlogRequestId;

    final res = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );

    if (res.statusCode == 201) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }

    final bodyErr = jsonDecode(res.body);
    throw Exception(bodyErr['message'] ?? 'Failed to create bagging record');
  }

  // ==============================
  // ‼️=== Get Supervisor Submitted Bagging Records ===
  // ==============================
  /// GET /api/bag/records/submitted
  static Future<List<Map<String, dynamic>>>
  getSupervisorSubmittedBaggingRecords() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');
  final url = Uri.parse('$baseUrl/api/bag/records/submitted');

    final res = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      // Accept several shapes: { items: [...] } | { data: [...] } | [ ... ] | { success:true, items: [...] }
      if (body is Map<String, dynamic>) {
        if (body['items'] is List) {
          return List<Map<String, dynamic>>.from(
            (body['items'] as List).map(
              (e) => Map<String, dynamic>.from(e as Map),
            ),
          );
        }
        if (body['data'] is List) {
          return List<Map<String, dynamic>>.from(
            (body['data'] as List).map(
              (e) => Map<String, dynamic>.from(e as Map),
            ),
          );
        }
        // Some responses use 'count'/'items' wrappers
        if (body['items'] is List) {
          return List<Map<String, dynamic>>.from(
            (body['items'] as List).map(
              (e) => Map<String, dynamic>.from(e as Map),
            ),
          );
        }
        // If backend returned success:true and items under other key, try 'items' fallback above
        // Otherwise, return empty list
        return <Map<String, dynamic>>[];
      }

      if (body is List) {
        return List<Map<String, dynamic>>.from(
          body.map((e) => Map<String, dynamic>.from(e as Map)),
        );
      }

      return <Map<String, dynamic>>[];
    }

    final bodyErr = jsonDecode(res.body);
    throw Exception(
      bodyErr['message'] ?? 'Failed to fetch submitted bagging records',
    );
  }

  /// Supervisor updates an existing bagging record they created.
  /// Calls PATCH /api/bag/records/:id/update with a partial payload.
  static Future<Map<String, dynamic>> supervisorUpdateBaggingRecord(
    dynamic recordId,
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/bag/records/${recordId.toString()}/update');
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

    final bodyErr = jsonDecode(res.body);
    throw Exception(bodyErr['message'] ?? 'Failed to update bagging record');
  }

  // ==============================
  // === Fetch Announcements ===
  // ==============================
  /// GET /api/announcements?limit=N
  /// Returns a list of announcement maps.
  static Future<List<Map<String, dynamic>>> fetchAnnouncements({
    int limit = 5,
    String? audience,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final query = <String, String>{'limit': limit.toString()};
    if (audience != null && audience.isNotEmpty) query['audience'] = audience;

    final uri = Uri.parse(
      '$baseUrl/api/announcement',
    ).replace(queryParameters: query);

    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      // Support several response shapes: { items: [...] } | { data: [...] } | [ ... ]
      if (body is Map<String, dynamic>) {
        if (body['items'] is List) {
          return List<Map<String, dynamic>>.from(
            (body['items'] as List).map(
              (e) => Map<String, dynamic>.from(e as Map),
            ),
          );
        }
        if (body['data'] is List) {
          return List<Map<String, dynamic>>.from(
            (body['data'] as List).map(
              (e) => Map<String, dynamic>.from(e as Map),
            ),
          );
        }
      }
      if (body is List) {
        return List<Map<String, dynamic>>.from(
          body.map((e) => Map<String, dynamic>.from(e as Map)),
        );
      }
      return <Map<String, dynamic>>[];
    }

    if (res.statusCode == 404) return <Map<String, dynamic>>[];

    final bodyErr = jsonDecode(res.body);
    throw Exception(bodyErr['message'] ?? 'Failed to fetch announcements');
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';

class SalaryService {
  /// Get fixed salaries (for fixed-department employees / managers)
  static Future<List<Map<String, dynamic>>> getFixedSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/salary/fixed',
    ).replace(queryParameters: params);
    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map && body['salaries'] is List) {
        return List<Map<String, dynamic>>.from(body['salaries']);
      }
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      return [];
    }

    throw Exception('Failed to fetch fixed salaries: ${res.body}');
  }

  /// Get latest fixed salary setting for a department
  static Future<Map<String, dynamic>?> getFixedSalarySetting({
    required String department,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');
    // Try a few normalized variants of the department to handle mismatches
    final candidates = <String>{
      department.trim(),
      department.trim().toLowerCase(),
      department.trim().toUpperCase(),
      // Title case: Supervisor -> Supervisor
      department
          .trim()
          .splitMapJoin(
            RegExp(r'\s+'),
            onMatch: (m) => ' ',
            onNonMatch: (s) => s,
          )
          .split(' ')
          .map((part) {
            if (part.isEmpty) return part;
            return part[0].toUpperCase() + part.substring(1).toLowerCase();
          })
          .join(' '),
    };

    for (final deptVariant in candidates) {
      final uri = Uri.parse(
        '$baseUrl/api/salary/fixed/setting',
      ).replace(queryParameters: {'department': deptVariant});
      final res = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is Map && body['fixedSalarySetting'] is Map) {
          return Map<String, dynamic>.from(body['fixedSalarySetting']);
        }
      }
      // continue trying variants on 404 or other non-200
    }

    return null;
  }

  /// Get driver salaries (drivers)
  static Future<List<Map<String, dynamic>>> getDriverSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/salary/drivers',
    ).replace(queryParameters: params);
    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map && body['salaries'] is List) {
        return List<Map<String, dynamic>>.from(body['salaries']);
      }
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      return [];
    }

    throw Exception('Failed to fetch driver salaries: ${res.body}');
  }

  /// Get bagger salaries
  static Future<List<Map<String, dynamic>>> getBaggerSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/salary/baggers',
    ).replace(queryParameters: params);
    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map && body['salaries'] is List) {
        return List<Map<String, dynamic>>.from(body['salaries']);
      }
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      return [];
    }

    throw Exception('Failed to fetch bagger salaries: ${res.body}');
  }

  /// Get manager salaries (manager only)
  static Future<List<Map<String, dynamic>>> getManagerSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/salary/manager',
    ).replace(queryParameters: params);
    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200) {
      final body = jsonDecode(res.body);
      if (body is Map && body['salaries'] is List) {
        return List<Map<String, dynamic>>.from(body['salaries']);
      }
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      return [];
    }

    throw Exception('Failed to fetch manager salaries: ${res.body}');
  }

  /// Get salaries from all endpoints and aggregate them. Assistant requires both dates to be provided.
  static Future<List<Map<String, dynamic>>> getAllSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final List<Map<String, dynamic>> aggregate = [];

    // Try driver
    try {
      final d = await getDriverSalaries(startDate: startDate, endDate: endDate);
      aggregate.addAll(d);
    } catch (_) {}

    // Try assistant (only if dates provided)
    if (startDate != null && endDate != null) {
      try {
        final a = await getAssistantSalaries(
          startDate: startDate,
          endDate: endDate,
        );
        aggregate.addAll(a);
      } catch (_) {}
    }

    // Try baggers
    try {
      final b = await getBaggerSalaries(startDate: startDate, endDate: endDate);
      aggregate.addAll(b);
    } catch (_) {}

    // Try fixed
    try {
      final f = await getFixedSalaries(startDate: startDate, endDate: endDate);
      aggregate.addAll(f);
    } catch (_) {}

    // Try manager (if permitted)
    try {
      final m = await getManagerSalaries(
        startDate: startDate,
        endDate: endDate,
      );
      aggregate.addAll(m);
    } catch (_) {}

    // Remove duplicates by id if present
    final Map<String, Map<String, dynamic>> byId = {};
    for (final item in aggregate) {
      final id =
          (item['id'] ?? item['salaryId'] ?? item['recordId'] ?? '').toString();
      if (id.isEmpty) {
        // fallback: generate key using index
        byId.putIfAbsent(
          DateTime.now().microsecondsSinceEpoch.toString(),
          () => item,
        );
      } else {
        byId[id] = item;
      }
    }

    return byId.values.toList();
  }

  /// Get assistant salaries
  static Future<List<Map<String, dynamic>>> getAssistantSalaries({
    required String startDate,
    required String endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final params = <String, String>{'startDate': startDate, 'endDate': endDate};

    final uri = Uri.parse(
      '$baseUrl/api/salary/assistants',
    ).replace(queryParameters: params);
    final res = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (res.statusCode == 200 || res.statusCode == 404) {
      final body = jsonDecode(res.body);
      // Backend returns { assistants: [...] } with assistant summaries
      if (body is Map && body['assistants'] is List) {
        // Convert assistant aggregation shape into salary-record-like objects the UI expects
        final List orig = body['assistants'];
        final List<Map<String, dynamic>> mapped =
            orig.map<Map<String, dynamic>>((a) {
              final assistantId =
                  a['assistantId'] ?? a['assistant_id'] ?? a['id'];
              final start =
                  body['dateRange']?['startDate'] ??
                  body['dateRange']?['start'];
              final end =
                  body['dateRange']?['endDate'] ?? body['dateRange']?['end'];
              final gross = a['totalEarned'] ?? a['totalEarnings'] ?? 0;
              return {
                'id':
                    assistantId?.toString() ??
                    DateTime.now().microsecondsSinceEpoch.toString(),
                'startDate': start,
                'endDate': end,
                'grossAmount': gross,
                'advances': 0,
                'netAmount': gross,
                'outstandingAdvances': 0,
                // Keep original assistant payload for debug/inspection in UI if needed
                'assistant': a,
              };
            }).toList();
        return mapped;
      }
      if (body is Map && body['salaries'] is List) {
        return List<Map<String, dynamic>>.from(body['salaries']);
      }
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      return [];
    }

    throw Exception('Failed to fetch assistant salaries: ${res.body}');
  }

  /// Get salaries for the currently authenticated user regardless of department.
  /// Tries assistant (requires both dates), then driver, then fixed.
  /// Returns an empty list when no records found.
  static Future<List<Map<String, dynamic>>> getMySalaries({
    String? startDate,
    String? endDate,
  }) async {
    // If both dates provided, try assistant endpoint first (assistants require dates)
    if (startDate != null && endDate != null) {
      try {
        final res = await getAssistantSalaries(
          startDate: startDate,
          endDate: endDate,
        );
        if (res.isNotEmpty) return res;
      } catch (_) {
        // ignore and continue
      }
    }

    // Try driver salaries
    try {
      final res = await getDriverSalaries(
        startDate: startDate,
        endDate: endDate,
      );
      if (res.isNotEmpty) return res;
    } catch (_) {
      // continue to fixed
    }

    // Try bagger salaries (employees who are baggers)
    try {
      final res = await getBaggerSalaries(
        startDate: startDate,
        endDate: endDate,
      );
      if (res.isNotEmpty) return res;
    } catch (_) {}

    // Try fixed salaries as a fallback
    try {
      final res = await getFixedSalaries(
        startDate: startDate,
        endDate: endDate,
      );
      return res;
    } catch (_) {
      return [];
    }
  }

  /// Manager-only: generate assistant salary records (persist to DB)
  static Future<Map<String, dynamic>> generateAssistantSalaries({
    required String startDate,
    required String endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final uri = Uri.parse('$baseUrl/api/salary/assistants/generate');
    final res = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'startDate': startDate, 'endDate': endDate}),
    );

    if (res.statusCode == 201 || res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to generate assistant salaries: ${res.body}');
  }
}

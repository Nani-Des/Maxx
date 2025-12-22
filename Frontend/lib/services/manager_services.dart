// Manager backend service helpers
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';

class ManagerServices {
  /// Fetch and normalize manager profile similar to EmployeeServices
  static Future<Map<String, dynamic>> getManagerProfile() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/dashboard');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        // Common wrapper: { data: {...} }
        if (body.containsKey('data') && body['data'] is Map) {
          return Map<String, dynamic>.from(body['data']);
        }

        // If API returned a `user` wrapper similar to some endpoints
        if (body.containsKey('user') && body['user'] is Map) {
          final userMap = Map<String, dynamic>.from(body['user']);
          // merge nested managerProfile or employeeProfile into userMap
          if (userMap.containsKey('managerProfile') &&
              userMap['managerProfile'] is Map) {
            final profile = Map<String, dynamic>.from(
              userMap['managerProfile'],
            );
            final merged = <String, dynamic>{...userMap, ...profile};
            merged.remove('managerProfile');
            return merged;
          }
          if (userMap.containsKey('employeeProfile') &&
              userMap['employeeProfile'] is Map) {
            final profile = Map<String, dynamic>.from(
              userMap['employeeProfile'],
            );
            final merged = <String, dynamic>{...userMap, ...profile};
            merged.remove('employeeProfile');
            return merged;
          }
          return userMap;
        }

        // Some manager endpoints return root fields plus `employeeProfile`.
        if (body.containsKey('managerProfile') &&
            body['managerProfile'] is Map) {
          final profile = Map<String, dynamic>.from(body['managerProfile']);
          final merged = <String, dynamic>{...body, ...profile};
          merged.remove('managerProfile');
          return merged;
        }

        if (body.containsKey('employeeProfile') &&
            body['employeeProfile'] is Map) {
          final profile = Map<String, dynamic>.from(body['employeeProfile']);
          final merged = <String, dynamic>{...body, ...profile};
          merged.remove('employeeProfile');
          return merged;
        }

        // If API returned a 'profile' wrapper
        if (body.containsKey('profile') && body['profile'] is Map) {
          return Map<String, dynamic>.from(body['profile']);
        }

        // Fall back to returning flattened body
        return Map<String, dynamic>.from(body);
      }
      throw Exception(
        'Unexpected response format when fetching manager profile',
      );
    } else {
      throw Exception('Failed to fetch manager profile: ${response.body}');
    }
  }

  /// Update manager profile
  static Future<Map<String, dynamic>> updateManagerProfile(
    Map<String, dynamic> updatedData,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/update');
    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(updatedData),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update manager profile: ${response.body}');
    }
  }

  /// Fetch all employees (manager-only route)
  static Future<List<Map<String, dynamic>>> getAllEmployees() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/employees');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      // Expecting { employees: [...] } or just an array
      if (body is Map && body['employees'] is List) {
        return List<Map<String, dynamic>>.from(body['employees']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      throw Exception('Unexpected response format when fetching employees');
    } else {
      throw Exception('Failed to fetch employees: ${response.body}');
    }
  }

  /// Fetch all customers (manager-only route)
  static Future<List<Map<String, dynamic>>> getAllCustomers() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/customers');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      // Expecting { customers: [...] } or just an array
      if (body is Map && body['customers'] is List) {
        return List<Map<String, dynamic>>.from(body['customers']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      throw Exception('Unexpected response format when fetching customers');
    } else {
      throw Exception('Failed to fetch customers: ${response.body}');
    }
  }

  /// Fetch driver reports with optional query params (filtering/pagination)
  static Future<Map<String, dynamic>> getDriverReports({
    int? skip,
    int? take,
    String? filter,
    String? startDate,
    String? endDate,
    String? driverName,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final queryParameters = <String, String>{};
    if (skip != null) queryParameters['skip'] = skip.toString();
    if (take != null) queryParameters['take'] = take.toString();
    if (filter != null) queryParameters['filter'] = filter;
    if (startDate != null) queryParameters['startDate'] = startDate;
    if (endDate != null) queryParameters['endDate'] = endDate;
    if (driverName != null) queryParameters['driverName'] = driverName;

    final uri = Uri.parse(
      '$baseUrl/api/manager/driver-reports',
    ).replace(queryParameters: queryParameters);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return Map<String, dynamic>.from(body);
      throw Exception(
        'Unexpected response format when fetching driver reports',
      );
    } else {
      throw Exception('Failed to fetch driver reports: ${response.body}');
    }
  }

  /// Fetch bagging records (manager view). Returns a list or map wrapper with `data`.
  static Future<List<Map<String, dynamic>>> getBaggerReports({
    int? skip,
    int? take,
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (skip != null) params['skip'] = skip.toString();
    if (take != null) params['take'] = take.toString();
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/bag/records',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      // Controller returns { message: '', data: records }
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      throw Exception(
        'Unexpected response format when fetching bagger reports',
      );
    } else {
      throw Exception('Failed to fetch bagger reports: ${response.body}');
    }
  }

  /// Download driver reports as Excel (returns raw bytes)
  static Future<List<int>> downloadDriverReportsExcel({
    int? take,
    int? skip,
    String? startDate,
    String? endDate,
    String? filter,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (take != null) params['take'] = take.toString();
    if (skip != null) params['skip'] = skip.toString();
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;
    if (filter != null) params['filter'] = filter;

    final uri = Uri.parse(
      '$baseUrl/api/manager/driver-reports/export/excel',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }
    throw Exception('Failed to download excel: ${response.statusCode}');
  }

  /// Download driver reports as PDF (returns raw bytes)
  static Future<List<int>> downloadDriverReportsPdf({
    int? take,
    int? skip,
    String? startDate,
    String? endDate,
    String? filter,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (take != null) params['take'] = take.toString();
    if (skip != null) params['skip'] = skip.toString();
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;
    if (filter != null) params['filter'] = filter;

    final uri = Uri.parse(
      '$baseUrl/api/manager/driver-reports/export/pdf',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }
    throw Exception('Failed to download pdf: ${response.statusCode}');
  }

  /// Fetch manager summary (bags sold, revenue, debts etc.) with optional date range
  static Future<Map<String, dynamic>> getManagerSummary({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/manager/summary',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return body;
      throw Exception(
        'Unexpected response format when fetching manager summary',
      );
    } else {
      throw Exception('Failed to fetch manager summary: ${response.body}');
    }
  }

  /// Set price & commission settings (manager only)
  static Future<Map<String, dynamic>> setPriceSetting(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/price-setting');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to set price setting: ${response.body}');
    }
  }

  /// Get latest price setting
  static Future<Map<String, dynamic>> getLatestPriceSetting() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/price-setting/latest');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to fetch latest price setting: ${response.body}');
    }
  }

  /// Set a fixed salary for a department (manager only)
  static Future<Map<String, dynamic>> setFixedSalary(
    String department,
    num amount,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/fixed-salaries');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'department': department, 'amount': amount}),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to set fixed salary: ${response.body}');
    }
  }

  /// Get fixed salaries. Accepts optional startDate/endDate (yyyy-MM-dd)
  static Future<List<Map<String, dynamic>>> getFixedSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/salary/fixed',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      // Some endpoints return { fixedSalaries: [...] }
      if (body is Map && body['fixedSalaries'] is List) {
        return List<Map<String, dynamic>>.from(body['fixedSalaries']);
      }
      // Some backend routes return { message: '', salaries: [...] }
      if (body is Map && body['salaries'] is List) {
        return List<Map<String, dynamic>>.from(body['salaries']);
      }
      throw Exception(
        'Unexpected response format when fetching fixed salaries',
      );
    } else {
      throw Exception('Failed to fetch fixed salaries: ${response.body}');
    }
  }

  /// Generate fixed salaries for all departments (manager only)
  static Future<Map<String, dynamic>> generateAllFixedSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final uri = Uri.parse('$baseUrl/api/salary/fixed/generate-all');
    final body = <String, dynamic>{};
    if (startDate != null) body['startDate'] = startDate;
    if (endDate != null) body['endDate'] = endDate;

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to generate all fixed salaries: ${response.body}');
  }

  /// Generate a screening code (manager only)
  /// payload: { expiresInHours, targetRole }
  static Future<Map<String, dynamic>> generateScreeningCode({
    int? expiresInHours,
    required String targetRole,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/codes');
    final body = <String, dynamic>{'targetRole': targetRole};
    if (expiresInHours != null) body['expiresInHours'] = expiresInHours;

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'message': response.body};
    }
    throw Exception('Failed to generate screening code: ${response.body}');
  }

  /// Revoke a screening code by id (manager only)
  static Future<Map<String, dynamic>> revokeScreeningCode(int id) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/codes/$id/revoke');
    final response = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'message': response.body};
    }
    throw Exception('Failed to revoke screening code: ${response.body}');
  }

  /// Fetch screening codes created by the manager
  static Future<List<Map<String, dynamic>>> getScreeningCodes() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/codes');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map && body['codes'] is List) {
        return List<Map<String, dynamic>>.from(body['codes']);
      }
      throw Exception(
        'Unexpected response format when fetching screening codes',
      );
    }
    throw Exception('Failed to fetch screening codes: ${response.body}');
  }

  /// Permanently delete a screening code (manager only)
  static Future<Map<String, dynamic>> deleteScreeningCode(int id) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/codes/$id');
    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'message': response.body};
    }
    throw Exception('Failed to delete screening code: ${response.body}');
  }

  /// Get manager fixed salary settings (includes manager who set them)
  static Future<List<Map<String, dynamic>>> getFixedSalarySettings() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/fixed-salaries');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map && body['fixedSalaries'] is List) {
        return List<Map<String, dynamic>>.from(body['fixedSalaries']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      throw Exception(
        'Unexpected response format when fetching fixed salary settings',
      );
    } else {
      throw Exception(
        'Failed to fetch fixed salary settings: ${response.body}',
      );
    }
  }

  /// Create a salary advance (manager)
  static Future<Map<String, dynamic>> createSalaryAdvance(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/salary-advances');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to create salary advance: ${response.body}');
    }
  }

  /// Get salary advances (manager)
  static Future<dynamic> getSalaryAdvances({
    String? employeeId,
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (employeeId != null) params['employeeId'] = employeeId;
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/manager/salary-advances',
    ).replace(queryParameters: params.isEmpty ? null : params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      return body;
    } else {
      throw Exception('Failed to fetch salary advances: ${response.body}');
    }
  }

  /// Get assistant salaries (manager or assistant) with optional date range
  static Future<Map<String, dynamic>> getAssistantSalaries({
    String? startDate,
    String? endDate,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (startDate != null) params['startDate'] = startDate;
    if (endDate != null) params['endDate'] = endDate;

    final uri = Uri.parse(
      '$baseUrl/api/salary/assistants',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else if (response.statusCode == 404) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to fetch assistant salaries: ${response.body}');
    }
  }

  /// Generate driver salary (manager) - wrapper
  static Future<Map<String, dynamic>> generateDriverSalary(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/salary/drivers/generate');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to generate driver salary: ${response.body}');
    }
  }

  /// Generate fixed-department salary (manager) - wrapper
  /// payload: { department, startDate?, endDate? }
  static Future<Map<String, dynamic>> generateFixedDepartmentSalary(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/salary/fixed/generate');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to generate fixed-department salary: ${response.body}',
      );
    }
  }

  /// Generate bagger salary (manager) - wrapper
  /// payload: { baggerId?, startDate?, endDate? }
  static Future<Map<String, dynamic>> generateBaggerSalary(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/salary/baggers/generate');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to generate bagger salary: ${response.body}');
    }
  }

  /// Generate manager salary (manager) - wrapper
  /// payload: { managerId?, startDate?, endDate? }
  static Future<Map<String, dynamic>> generateManagerSalary(
    Map<String, dynamic> payload,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/salary/manager/generate');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to generate manager salary: ${response.body}');
    }
  }

  /// Record a new bag delivery (manager)
  /// Backend route POST /api/bag/deliveries with body { quantityDelivered, notesTaken, supplierName }
  static Future<Map<String, dynamic>> postBagDelivery(
    int quantity,
    String notes,
    String supplierName,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/bag/deliveries');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'quantityDelivered': quantity,
        'notesTaken': notes,
        'supplierName': supplierName,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to record bag delivery: ${response.body}');
    }
  }

  /// Fetch bag inventory summary (manager)
  /// GET /api/bag/inventory
  /// Get all bagging records (manager only)
  static Future<List<Map<String, dynamic>>> getAllBaggingRecords() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/bag/records');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      return [];
    } else {
      throw Exception('Failed to fetch bagging records: ${response.body}');
    }
  }

  static Future<Map<String, dynamic>> getBagInventorySummary() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/bag/inventory');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return body;
      throw Exception('Unexpected response format when fetching bag inventory');
    } else {
      throw Exception('Failed to fetch bag inventory: ${response.body}');
    }
  }

  /// Fetch all driver assistants
  static Future<List<Map<String, dynamic>>> getAllAssistants() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/assistants');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return List<Map<String, dynamic>>.from(data['assistants'] ?? []);
    } else {
      throw Exception('Failed to fetch assistants: ${response.body}');
    }
  }

  /// Fetch driver report audits (manager)
  /// GET /api/manager/audits/driver-reports
  /// Supports optional query params: skip, take, reportId, action
  static Future<Map<String, dynamic>> getDriverReportAudits({
    int? skip,
    int? take,
    String? reportId,
    String? action,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (skip != null) params['skip'] = skip.toString();
    if (take != null) params['take'] = take.toString();
    if (reportId != null) params['reportId'] = reportId;
    if (action != null) params['action'] = action;

    final uri = Uri.parse(
      '$baseUrl/api/manager/audits/driver-reports',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return body;
      throw Exception(
        'Unexpected response format when fetching driver report audits',
      );
    }
    throw Exception('Failed to fetch driver report audits: ${response.body}');
  }

  /// Fetch bagging record audits (manager)
  /// GET /api/manager/audits/bagging
  /// Supports optional query params: skip, take, recordId, action
  static Future<Map<String, dynamic>> getBaggingRecordAudits({
    int? skip,
    int? take,
    String? recordId,
    String? action,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final params = <String, String>{};
    if (skip != null) params['skip'] = skip.toString();
    if (take != null) params['take'] = take.toString();
    if (recordId != null) params['recordId'] = recordId;
    if (action != null) params['action'] = action;

    final uri = Uri.parse(
      '$baseUrl/api/manager/audits/bagging',
    ).replace(queryParameters: params);
    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return body;
      throw Exception(
        'Unexpected response format when fetching bagging record audits',
      );
    }
    throw Exception('Failed to fetch bagging record audits: ${response.body}');
  }

  /// Get assistants assigned to a specific report
  static Future<List<Map<String, dynamic>>> getReportAssistants(
    String reportId,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/reports/$reportId/assistants');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return List<Map<String, dynamic>>.from(data['assignedAssistants'] ?? []);
    } else {
      throw Exception('Failed to fetch report assistants: ${response.body}');
    }
  }

  /// Assign assistant to a driver report
  static Future<Map<String, dynamic>> assignAssistantToReport({
    required String driverReportId,
    required int assistantId,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/assign-assistant');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'driverReportId': driverReportId,
        'assistantId': assistantId,
      }),
    );

    if (response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to assign assistant: ${response.body}');
    }
  }

  /// Update assistants on a driver report (replace list).
  /// Uses the supervisor update endpoint to set the assistants array.
  /// Pass an empty list to remove all assistants.
  static Future<Map<String, dynamic>> updateReportAssistants({
    required String reportId,
    required List<int> assistantIds,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse(
      '$baseUrl/api/driver-report/${reportId.toString()}/update',
    );
    final response = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({'assistants': assistantIds}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to update report assistants: ${response.body}');
    }
  }

  /// Delete an employee account
  static Future<void> deleteEmployee(String employeeId) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/employee/id/$employeeId');
    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete employee: ${response.body}');
    }
  }

  /// Delete a customer account
  static Future<void> deleteCustomer(String customerId) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/customer/id/$customerId');
    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete customer: ${response.body}');
    }
  }

  /// Get all bag deliveries
  static Future<List<Map<String, dynamic>>> getAllBagDeliveries() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/bag/deliveries');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      }
      if (body is List) return List<Map<String, dynamic>>.from(body);
      throw Exception(
        'Unexpected response format when fetching bag deliveries',
      );
    } else {
      throw Exception('Failed to fetch bag deliveries: ${response.body}');
    }
  }

  /// Delete a manager account
  static Future<void> deleteManager(String managerId) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/delete/id/$managerId');
    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete manager: ${response.body}');
    }
  }

  /// Delete manager's own account
  static Future<void> deleteOwnManagerAccount() async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/auth/manager/delete');
    final response = await http.delete(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete manager account: ${response.body}');
    }
  }

  /// Create a new expense
  static Future<Map<String, dynamic>> createExpense({
    required String category,
    required double amount,
    required String expenseDate,
    String? description,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/expense');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'category': category,
        'amount': amount,
        'expenseDate': expenseDate,
        if (description != null) 'description': description,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to create expense: ${response.body}');
    }
  }

  /// Get all expenses with optional filters
  static Future<Map<String, dynamic>> getExpenses({
    String? startDate,
    String? endDate,
    String? category,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final queryParams = <String, String>{};
    if (startDate != null) queryParams['startDate'] = startDate;
    if (endDate != null) queryParams['endDate'] = endDate;
    if (category != null) queryParams['category'] = category;

    final uri = Uri.parse(
      '$baseUrl/api/manager/expenses',
    ).replace(queryParameters: queryParams);

    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to fetch expenses: ${response.body}');
    }
  }

  /// Update an expense
  static Future<Map<String, dynamic>> updateExpense(
    int expenseId, {
    String? category,
    double? amount,
    String? expenseDate,
    String? description,
  }) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/expenses/$expenseId');
    final Map<String, dynamic> updateData = {};

    if (category != null) updateData['category'] = category;
    if (amount != null) updateData['amount'] = amount;
    if (expenseDate != null) updateData['expenseDate'] = expenseDate;
    if (description != null) updateData['description'] = description;

    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(updateData),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to update expense: ${response.body}');
    }
  }

  /// Delete an expense
  static Future<void> deleteExpense(int expenseId) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found.');

    final url = Uri.parse('$baseUrl/api/manager/expense/$expenseId');
    final response = await http.delete(
      url,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete expense: ${response.body}');
    }
  }
}

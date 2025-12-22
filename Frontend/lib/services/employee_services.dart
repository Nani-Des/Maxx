// This file is for all the backend logic/linking
// This file is the various links and api calls to the backend for any and all the employee stuff

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';
import 'package:optiflow/services/token_service.dart';

class EmployeeServices {
  //==============================
  // ‼️===Get Employee Profile===
  //==============================
  /// Fetching employee profile from backend.
  /// Normalizes common response shapes:
  /// - { data: {...} }
  /// - { user: {..., employeeProfile: {...}} }
  /// - { profile: {...} }
  /// Returns a flattened `Map<String, dynamic>` for easy use in UI.
  static Future<Map<String, dynamic>> getEmployeeProfile({String? userId}) async {
    // Get the stored token
    final token = await TokenService.getToken();
    if (token == null) {
      throw Exception("No token found. Please log in again");
    }

    // Getting user ID from the token (decoded)
    final employeeId = TokenService.getUserId(token);
    if (employeeId == null) {
      throw Exception("Invalid Token: UserId not found.");
    }

  // URL - if userId is provided, ask backend for that user's profile (manager view)
  final uri = Uri.parse("$baseUrl/api/auth/employee/dashboard");
  final url = (userId != null && userId.isNotEmpty)
    ? uri.replace(queryParameters: {'userId': userId})
    : uri;

    // Making the Request which is a GET request
    final response = await http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    // Returning the parsed response; normalize common wrapper shapes
    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        // Common wrappers: { data: {...} } or { user: {...} }
        if (body.containsKey('data') && body['data'] is Map) {
          return Map<String, dynamic>.from(body['data']);
        }
        if (body.containsKey('user') && body['user'] is Map) {
          final userMap = Map<String, dynamic>.from(body['user']);
          // If the user object includes an employeeProfile nested object,
          // merge its fields into the returned map for easier consumption
          if (userMap.containsKey('employeeProfile') &&
              userMap['employeeProfile'] is Map) {
            final profile = Map<String, dynamic>.from(
              userMap['employeeProfile'],
            );
            // Merge profile fields into userMap, profile values take precedence
            final merged = <String, dynamic>{...userMap, ...profile};
            merged.remove('employeeProfile');
            return merged;
          }
          return userMap;
        }
        if (body.containsKey('profile') && body['profile'] is Map) {
          return Map<String, dynamic>.from(body['profile']);
        }
        // If already a flat object with fields, return it directly
        return Map<String, dynamic>.from(body);
      }
      throw Exception(
        'Unexpected response format when fetching employee profile',
      );
    } else {
      throw Exception("Failed to fetch employee profile: ${response.body}");
    }
  }

  // ==============================
  // ‼️=== Update Employee Profile ===
  // ==============================
  static Future<Map<String, dynamic>> updateEmployeeProfile(
    Map<String, dynamic> updatedData,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) {
      throw Exception("No token found. Please log in again");
    }

    final url = Uri.parse("$baseUrl/api/auth/employee/update");

    final response = await http.put(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(updatedData),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to update profile: ${response.body}");
    }
  }

  // (createBaggingRecord and supervisor-specific listing moved to SupervisorServices)

  // ==============================
  // ‼️=== Get Bagger Records (Manager)===
  // ==============================
  static Future<List<Map<String, dynamic>>> getBaggerRecords() async {
    final token = await TokenService.getToken();
    if (token == null) {
      throw Exception("No token found. Please log in again");
    }

    final url = Uri.parse("$baseUrl/api/bag/records");

    final response = await http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
      return [];
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? "Failed to fetch bagging records");
    }
  }

  // ==============================
  // ‼️=== Get My Bagging Records (Individual Bagger)===
  // ==============================
  static Future<List<Map<String, dynamic>>> getMyBaggingRecords() async {
    final token = await TokenService.getToken();
    if (token == null) {
      throw Exception("No token found. Please log in again");
    }

    final url = Uri.parse("$baseUrl/api/bag/records/individual");

    final response = await http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }
      return [];
    } else {
      final error = jsonDecode(response.body);
      throw Exception(
        error['message'] ?? "Failed to fetch your bagging records",
      );
    }
  }

  // ==============================
  // Approve / Reject Bagging Record
  // ==============================
  static Future<void> approveBaggingRecord(String recordId) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/bag/records/${recordId.toString()}');
    final res = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'approved': true}),
    );

    if (res.statusCode == 200) return;
    throw Exception('Failed to approve bagging record: ${res.body}');
  }

  static Future<void> rejectBaggingRecord(
    String recordId,
    String reason,
  ) async {
    final token = await TokenService.getToken();
    if (token == null) throw Exception('No token found');

    final url = Uri.parse('$baseUrl/api/bag/records/${recordId.toString()}');
    final res = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'approved': false, 'reason': reason}),
    );

    if (res.statusCode == 200) return;
    throw Exception('Failed to reject bagging record: ${res.body}');
  }
}

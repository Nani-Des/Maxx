// This file is for all the backend logic/linking
// So the various links to sign-in, registering etc, basically all authentication services

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:optiflow/constants/api_constants.dart';

class AuthService {
  //==============================
  // ‼️=====Login==============
  //==============================
  static Future<http.Response> login(
    String email,
    String password,
    String loginType,
  ) async {
    final url = Uri.parse('$baseUrl/api/auth/login');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "email": email,
        "password": password,
        "loginType": loginType,
      }),
    );
    return response;
  }

  //==============================
  // ‼️=====Register Customer======
  //==============================
  static Future<http.Response> registerCustomer({
    required String name,
    required String email,
    required String address,
    required String phone,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/api/auth/customer/register');
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "address": address,
        "phone": phone,
        "password": password,
      }),
    );
    return response;
  }

  //==============================
  // ‼️=====Register Employee======
  //==============================
  static Future<http.Response> registerEmployee({
    required String name,
    required String email,
    required String department,
    required String phone,
    required String password,
    required String code,
  }) async {
    final url = Uri.parse('$baseUrl/api/auth/employee/register');
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "department": department,
        "phone": phone,
        "password": password,
        "code": code,
      }),
    );
    return response;
  }

  //==============================
  // ‼️=====Register Manager======
  //==============================
  static Future<http.Response> registerManager({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String code,
  }) async {
    final url = Uri.parse('$baseUrl/api/auth/employee/register-manager');
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "department": "Manager",
        "phone": phone,
        "password": password,
        "code": code,
      }),
    );
    return response;
  }

  //==============================
  // ‼️=====Register Supervisor======
  //==============================
  static Future<http.Response> registerSupervisor({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String code,
  }) async {
    final url = Uri.parse('$baseUrl/api/auth/employee/register-supervisor');
    final response = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "department": "Supervisor",
        "phone": phone,
        "code": code,
        "password": password,
      }),
    );
    return response;
  }

  //==============================================
  // ‼️=====Forgot Password Authentications======
  //==============================================

  // Sending of the code to the given email
  static Future<http.Response> enterEmail({required String email}) async {
    final url = Uri.parse('$baseUrl/api/auth/forgot-password');
    final response = await http.post(
      url,
      headers: {"Content-type": "application/json"},
      body: jsonEncode({"email": email}),
    );
    return response;
  }

  // Verifying the OTP code sent to the email
  static Future<http.Response> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final url = Uri.parse('$baseUrl/api/auth/verify-reset-otp');
    final response = await http.post(
      url,
      headers: {"Content-type": "application/json"},
      body: jsonEncode({"email": email, "otp": otp}),
    );
    return response;
  }

  // Changing the password
  static Future<http.Response> enterNewPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final url = Uri.parse('$baseUrl/api/auth/reset-password');
    final response = await http.post(
      url,
      headers: {"Content-type": "application/json"},
      body: jsonEncode({
        "email": email,
        "otp": otp,
        "newPassword": newPassword,
      }),
    );
    return response;
  }
}

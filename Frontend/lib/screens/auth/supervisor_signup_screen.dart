// Supervisor Registration Screen
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/widgets/app_logo.dart';
import 'package:optiflow/widgets/employeeformsfield.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/utils/navigation_helper.dart';

class SupervisorRegistrationScreen extends StatefulWidget {
  const SupervisorRegistrationScreen({super.key});

  @override
  State<SupervisorRegistrationScreen> createState() =>
      _SupervisorRegistrationScreenState();
}

class _SupervisorRegistrationScreenState
    extends State<SupervisorRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _codeController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _registerSupervisor() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final response = await AuthService.registerSupervisor(
          name: _nameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
          code: _codeController.text,
        );

        if (!mounted) return;

        final responseBody = jsonDecode(response.body);
        final errorMessage = responseBody['message'] ?? 'Registration Failed';

        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Account Created Successfully! Please Log In"),
              backgroundColor: Colors.green,
            ),
          );
          NavigationHelper.gotoSupervisorLogin(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $errorMessage'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration Failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToLogin() {
    NavigationHelper.gotoSupervisorLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(
          fallbackRoute: Routes.authEmployeeLogin,
          clearStackFallback: true,
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            AppLogo(size: 60),
            SizedBox(width: 8),
            Text(
              'MAXX Natural Mineral Water',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Supervisor Registration',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Join the MAXX Natural Mineral Water team',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            const SizedBox(height: 30),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NameField(controller: _nameController),
                  const SizedBox(height: 20),
                  EmailField(controller: _emailController),
                  const SizedBox(height: 20),
                  PhoneField(controller: _phoneController),
                  const SizedBox(height: 20),
                  PasswordField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    onToggleVisibility: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),

                  const SizedBox(height: 20),
                  // Code Generated by Manager to register employee
                  ManagerCodeField(controller: _codeController),
                  const SizedBox(height: 20),

                  ConfirmPasswordField(
                    controller: _confirmPasswordController,
                    passwordController: _passwordController,
                    obscureText: _obscureConfirmPassword,
                    onToggleVisibility: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  ),
                  const SizedBox(height: 30),
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 350),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _registerSupervisor,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child:
                              _isLoading
                                  ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                  : const Text('Register'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: _navigateToLogin,
                      child: const Text(
                        'Already have an account? Sign in',
                        style: TextStyle(color: Colors.blue),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

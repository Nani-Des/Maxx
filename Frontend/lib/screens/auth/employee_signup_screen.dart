// lib/screens/auth/employee_signup_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/widgets/app_logo.dart';
import 'package:optiflow/widgets/employeeformsfield.dart'; // contains EmailField, PasswordField, ConfirmPasswordField
import 'package:optiflow/utils/employee_validators.dart'; //validator file for employees
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/utils/navigation_helper.dart';

class EmployeeRegistrationScreen extends StatefulWidget {
  const EmployeeRegistrationScreen({super.key});

  @override
  State<EmployeeRegistrationScreen> createState() =>
      _EmployeeRegistrationScreenState();
}

class _EmployeeRegistrationScreenState
    extends State<EmployeeRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _codeController = TextEditingController();

  String? _selectedDepartment;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final List<String> _departments = [
    'Driver', // For Drivers
    'Operator', // For Operators ie. those that manage the machines
    'Palleter', // Carries water to the cars
    'Driver\'s Assistant', // The mates
    'Baggers', // Those that bag the water
  ];

  Future<void> _registerEmployee() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final response = await AuthService.registerEmployee(
          name: _nameController.text,
          email: _emailController.text,
          department: _selectedDepartment.toString(),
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
          NavigationHelper.goToEmployeeLogin(context);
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
                  'Employee Registration',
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
                  // Full Name
                  NameField(controller: _nameController),
                  const SizedBox(height: 20),

                  // Email
                  EmailField(controller: _emailController),
                  const SizedBox(height: 20),

                  // Department
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 350),
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedDepartment,
                        decoration: InputDecoration(
                          hintText: 'Select your department',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          filled: true,
                          fillColor: const Color.fromARGB(255, 172, 172, 172),
                          prefixIcon: const Icon(Icons.apartment),
                        ),
                        items:
                            _departments
                                .map(
                                  (department) => DropdownMenuItem(
                                    value: department,
                                    child: Text(department),
                                  ),
                                )
                                .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedDepartment = value;
                          });
                        },
                        validator: Validators.validateDepartment,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Phone Number
                  PhoneField(controller: _phoneController),
                  const SizedBox(height: 20),

                  // Code Generated by Manager to register employee
                  ManagerCodeField(controller: _codeController),
                  const SizedBox(height: 20),

                  // Password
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

                  // Confirm Password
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

                  // Register Button
                  Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 350),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _registerEmployee,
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
                                  ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                  : const Text(
                                    'Create Employee Account',
                                    style: TextStyle(fontSize: 16),
                                  ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Login Link
                  Center(
                    child: TextButton(
                      onPressed: () {
                        NavigationHelper.goToEmployeeLogin(context);
                      },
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

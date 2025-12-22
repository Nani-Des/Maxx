import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/utils/navigation_helper.dart';

/// SCREEN 3: CREATE NEW PASSWORD
class NewPasswordScreen extends StatefulWidget {
  final String email; // Email passed from previous screen
  final String otp; // OTP passed from previous screen
  final String userType; // User type: 'customer', 'employee', or 'manager'
  const NewPasswordScreen({
    super.key,
    required this.email,
    required this.otp,
    required this.userType,
  });

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>(); // Key to access form state
  final _newController =
      TextEditingController(); // Controller for new password field
  final _confirmController =
      TextEditingController(); // Controller for confirm password field
  bool _isLoading = false; // Tracks loading state for button
  bool _obscureNew = true; // toggle for new password field
  bool _obscureConfirm = true; // toggle for confirm password field
  final Color _primaryColor = const Color(0xFF0066CC); // Brand color

  @override
  void dispose() {
    _newController.dispose(); // Dispose new password controller
    _confirmController.dispose(); // Dispose confirm password controller
    super.dispose(); // Call parent dispose
  }

  /// Navigate to the appropriate login screen based on user type
  void _navigateToLoginScreen() {
    // Clear the navigation stack and navigate to the appropriate login screen
    switch (widget.userType.toLowerCase()) {
      case 'customer':
        NavigationHelper.goToCustomerLoginClear(context);
        break;
      case 'employee':
        NavigationHelper.goToEmployeeLoginClear(context);
        break;
      case 'manager':
        NavigationHelper.goToManagerLoginClear(context);
        break;
      default:
        // Fallback: go to customer login if user type is unknown
        NavigationHelper.goToCustomerLoginClear(context);
        break;
    }
  }

  /// Called when user taps "Create New Password"
  Future<void> _submitNewPassword() async {
    // Validate all form fields; if any invalid, return early
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true); // Show loading spinner

    try {
      final response = await AuthService.enterNewPassword(
        email: widget.email,
        otp: widget.otp,
        newPassword: _newController.text,
      );

      if (!mounted) return; // Ensures widget is still in tree

      final responseBody = jsonDecode(response.body);
      final message = responseBody['message'] ?? 'Invalid email or OTP.';

      if (response.statusCode == 200) {
        // Password has been successfully updated
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.green),
        );
        // Navigate to the appropriate login screen based on user type
        _navigateToLoginScreen();
      } else {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $message'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Invalid email or OTP. ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false); // Hide loading spinner
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Avoid status bar / notches
        child: SingleChildScrollView(
          // Allow vertical scrolling
          padding: const EdgeInsets.all(24), // Uniform padding around content
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            // Stretch children to fill horizontal space
            children: [
              // --- HEADER: Logo + App Name centered ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.water_drop,
                    size: 32,
                    color: _primaryColor,
                  ), // Logo icon
                  const SizedBox(width: 8), // Spacing
                  Text(
                    'MAXX Natural Mineral Water', // App name
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48), // Spacing
              // --- INSTRUCTION ---
              const Text(
                'Enter your new password below',
                textAlign: TextAlign.center, // Center align text
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey, // Secondary color
                ),
              ),
              const SizedBox(height: 16), // Spacing
              // --- PASSWORD FORM ---
              Form(
                key: _formKey, // Attach form key
                child: Column(
                  children: [
                    // New password field
                    Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        // Limit width for consistency
                        child: TextFormField(
                          controller: _newController, // Bind to controller
                          obscureText: _obscureNew, // Hide input when true
                          decoration: InputDecoration(
                            isDense: true, // Compact style
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 16,
                            ),
                            labelText: 'New Password',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureNew
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: 20,
                              ),
                              onPressed:
                                  () => setState(
                                    () => _obscureNew = !_obscureNew,
                                  ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          validator: (v) {
                            // Validation logic
                            if (v == null || v.isEmpty) {
                              return 'Enter a password';
                            }
                            if (v.length < 6) {
                              return 'Minimum 6 characters';
                            }
                            return null; // Valid input
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Confirm password field
                    Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: TextFormField(
                          controller: _confirmController,
                          obscureText: _obscureConfirm,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 16,
                            ),
                            labelText: 'Confirm Password',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: 20,
                              ),
                              onPressed:
                                  () => setState(
                                    () => _obscureConfirm = !_obscureConfirm,
                                  ),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          validator: (v) {
                            // Confirm matches new password
                            if (v != _newController.text) {
                              return 'Passwords do not match';
                            }
                            return null; // Valid
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24), // Spacing
              // --- CREATE NEW PASSWORD BUTTON ---
              Center(
                child: SizedBox(
                  width: 300, // Match field width
                  height: 48, // Fixed height
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitNewPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor, // Button color
                      foregroundColor: Colors.white, // Text color
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isLoading
                            // Show spinner if loading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            // Otherwise show button text
                            : const Text(
                              'Create New Password',
                              style: TextStyle(fontSize: 16),
                            ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

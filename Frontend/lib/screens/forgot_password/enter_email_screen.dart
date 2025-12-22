import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/widgets/app_back_button.dart';

/// Displays a form for the user to input their email to request

class EnterEmailScreen extends StatefulWidget {
  const EnterEmailScreen({super.key});

  @override
  State<EnterEmailScreen> createState() => _EnterEmailScreenState();
}

class _EnterEmailScreenState extends State<EnterEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  // Key to identify and validate the form
  final _emailController = TextEditingController();
  // Controller for the email text field
  bool _isLoading = false;
  // Tracks if a submission is in progress
  final Color _primaryColor = const Color(0xFF0066CC);
  // Brand color for buttons and header icons

  @override
  void dispose() {
    // Clean up the controller when the widget is removed from the

    _emailController.dispose();
    super.dispose();
  }

  /// Validates the form, simulates a backend call, then navigates
  /// to the code entry screen.
  Future<void> _submitEmail() async {
    // If any form field validator fails, do not proceed.
    if (!_formKey.currentState!.validate()) return;

    // Show loading spinner
    setState(() => _isLoading = true);

    try {
      final response = await AuthService.enterEmail(
        email: _emailController.text,
      );
      if (!mounted) return;
      // To show any error from the backend
      final responseBody = jsonDecode(response.body);
      final errorMessage =
          responseBody['message'] ??
          'If that account exists, a reset OTP has been sent.';
      // If successful email sent:
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("If that account exists, a reset OTP has been sent."),
            backgroundColor: Colors.green,
          ),
        );
        // Show the Code Entering screen with email parameter
        NavigationHelper.goToForgotPasswordCode(context, _emailController.text);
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
        SnackBar(content: Text("Couldn't get email: ${e.toString()}")),
      );
    } finally {
      // Hide loading spinner
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: AppBackButton(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          // Makes the content scrollable if it overflows vertically
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HEADER: App logo and title centered
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.water_drop, size: 32, color: _primaryColor),
                  const SizedBox(width: 8),
                  Text(
                    'MAXX Natural Mineral Water',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),

              // Instruction text
              Text(
                'Enter your email to receive a 6-digit code to reset your password',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              ),
              const SizedBox(height: 16),

              // EMAIL FIELD wrapped to a max width for compactness
              Form(
                key: _formKey, // Associates this TextFormField with the form
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 350),
                    // Limits the field’s width to 350px
                    child: TextFormField(
                      controller: _emailController,
                      // Binds the text input to _emailController
                      keyboardType: TextInputType.emailAddress,
                      // Shows a keyboard optimized for email input
                      decoration: InputDecoration(
                        isDense: true,
                        // Reduces vertical padding inside the field
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 16,
                        ),
                        labelText: 'Email',
                        prefixIcon: const Icon(Icons.email, size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      validator: (v) {
                        // Check that the field isn’t empty
                        if (v == null || v.isEmpty) return 'Enter your email';
                        // Basic email regex validation
                        final regex = RegExp(
                          r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                        );
                        if (!regex.hasMatch(v)) return 'Invalid email';
                        return null; // Field is valid
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              Center(
                child: SizedBox(
                  width: 350, // Matches email field width
                  height: 48, // Fixed button height
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitEmail,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white, // Submit text color
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child:
                        _isLoading
                            // Show spinner while loading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            // Otherwise, show “Submit”
                            : const Text(
                              'Submit',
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

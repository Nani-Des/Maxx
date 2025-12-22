// Manager Register Screen

// Importing necessary files and packages
import 'dart:convert';

import 'package:flutter/material.dart'; // Imports UI widgets
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/widgets/app_logo.dart'; // the custom logo
import 'package:optiflow/widgets/managerformsfield.dart'; //contains reusable code for the manager screen
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/utils/navigation_helper.dart';

class ManagerSignupScreen extends StatefulWidget {
  const ManagerSignupScreen({super.key});

  // Tells flutter which class holds the logic/state of this widget
  @override
  State<ManagerSignupScreen> createState() => _ManagerSignupScreenState();
}

class _ManagerSignupScreenState extends State<ManagerSignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>(); // For form validation
  final _nameController = TextEditingController(); // Get name text field
  final _emailController = TextEditingController(); // Get email field
  final _phoneController = TextEditingController(); // Get phone field
  final _employeeIdController = TextEditingController();
  final _passwordController = TextEditingController(); // Get password field
  final _confirmPasswordController =
      TextEditingController(); // Get confirm password field
  final _managerCodeController =
      TextEditingController(); //Get manager code field

  bool _obscurePassword = true; // Do not show password characters by default
  bool _obscureConfirmPassword =
      true; // Do not show confirm password characters by default
  bool _isLoading = false;

  late AnimationController
  _animationController; // Handles the logo scale animation
  late Animation<double> _logoAnimation; // Handles the logo scale animation

  //‼️==============================
  // =======Start Animation==========
  //==============================
  @override
  void initState() {
    super.initState();
    // Sets up an animation for the logo to bounce/scale in when the screen loads
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    );
    _animationController.forward(); // starts the animation immediately
  }

  // Freeing up memory by disposing controllers when the screen is closed
  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _employeeIdController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _managerCodeController.dispose();
    super.dispose();
  }

  //‼️==============================
  // =======Register Function========
  //==============================
  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(
      () => _isLoading = true,
    ); // shows a spinner while waiting for login
    try {
      //‼️==============================
      // =======Backend Logic==========
      //==============================
      final response = await AuthService.registerManager(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
        code: _managerCodeController.text,
      );
      final responseBody = jsonDecode(response.body);
      final errorMessage = responseBody['message'] ?? 'Login Failed';
      if (!mounted) return;
      if (response.statusCode == 201) {
        // Shows a green success message. 'mounted' ensures the screen is still visible before showing a SnackBar (success message)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        NavigationHelper.goToManagerLogin(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login Failed $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      //‼️==============================
      // =======Error handler==========
      //==============================
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Signup failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      // Always runs regardless
      // Always turn off loading spinner
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Navigate to the signin screen when user clicks 'Sign in'
  void _navigateToLogin() {
    NavigationHelper.goToManagerLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    // Gets the current theme (light or dark)
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      appBar: AppBar(
        leading: const AppBackButton(
          fallbackRoute: Routes.authManagerLogin,
          clearStackFallback: true,
        ),
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        elevation: 0,
      ),
      // Avoids notches/status bar
      body: SafeArea(
        child: Center(
          // Makes Screen scrollable
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            // wraps fields for validation
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    // Animated logo
                    scale: _logoAnimation,
                    child: const AppLogo(size: 200),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'MAXX Natural Mineral Water',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color:
                          isDark ? Colors.blue[200] : const Color(0xFF0066CC),
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Manager Registration',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your manager account',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 32),
                  //‼️==============================
                  // =========Full Name=============
                  //==============================
                  NameField(controller: _nameController),
                  const SizedBox(height: 18),

                  //‼️==============================
                  // ===========Email===============
                  // ================================
                  EmailField(controller: _emailController),
                  const SizedBox(height: 18),
                  //‼️==============================
                  // ======Phone Number==============
                  // ================================
                  PhoneField(controller: _phoneController),
                  const SizedBox(height: 18),

                  //==================================
                  //====Manager Code Field============
                  //==================================
                  ManagerCodeField(controller: _managerCodeController),
                  const SizedBox(height: 18),

                  //‼️==============================
                  // ========Password==============
                  // ================================
                  PasswordField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    onToggleVisibility: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  const SizedBox(height: 18),
                  //‼️==============================
                  // ======Confirm Password=========
                  // ================================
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
                  const SizedBox(height: 32),
                  //‼️==============================
                  // ======Register Button=========
                  // ================================
                  Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 350),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleSignup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0066CC),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 2,
                          ),
                          child:
                              _isLoading
                                  ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                  : const Text(
                                    'Register as Manager',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Sign In Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Already have an account? ",
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                      GestureDetector(
                        onTap: _navigateToLogin,
                        child: Text(
                          "Sign in",
                          style: TextStyle(
                            color: const Color(0xFF0066CC),
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

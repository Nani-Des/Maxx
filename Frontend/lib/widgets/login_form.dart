import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/services/token_service.dart';
import 'package:optiflow/services/auth_state.dart';
import 'package:optiflow/utils/navigation_helper.dart';

// A widget that provides a login form for users to sign in to their accounts.
class LoginForm extends StatefulWidget {
  final String userType; // 'CUSTOMER', 'EMPLOYEE', or 'MANAGER'

  const LoginForm({super.key, required this.userType});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

// The state class for LoginForm that manages the form state and handles user interactions.
class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  // Initializes the state of the form.
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Handles the login process when the user submits the form.
  // Validates the input, sends a login request, and handles the response.
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await AuthService.login(
        _emailController.text,
        _passwordController.text,
        widget.userType,
      );

      final responseBody = jsonDecode(response.body);
      final errorMessage = responseBody['message'] ?? 'Login Failed';

      if (!mounted) return;

      if (response.statusCode == 200) {
        final token = responseBody['token'];
        final userRole = responseBody['user']['role'];

        // Check if user is trying to login through the correct route
        if (userRole != widget.userType) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid login'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        await TokenService.saveToken(token, userRole);
        if (!mounted) return;

        // Update AuthState before navigation
        await Provider.of<AuthState>(
          context,
          listen: false,
        ).login(_emailController.text, userRole);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Successfully Logged In"),
            backgroundColor: Colors.green,
          ),
        );

        // redirects after AuthState.notifyListeners(). This prevents a race
        // where the router might still be using the previous auth state and
        // ignore the navigation attempt.
        Future.microtask(() {
          switch (userRole) {
            case 'CUSTOMER':
              NavigationHelper.goToCustomerDashboard(context);
              break;
            case 'EMPLOYEE':
              NavigationHelper.goToEmployeeDashboard(context);
              break;
            case 'MANAGER':
              NavigationHelper.goToManagerDashboard(context);
              break;
            case 'SUPERVISOR':
              NavigationHelper.gotoSupervisorDashboard(context);
              break;
            default:
              NavigationHelper.goToLanding(context);
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: Login Failed $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Login failed: ${e.toString()}')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Navigates to the sign-up page when the user clicks on the sign-up link.
  void _navigateToSignUp() {
    switch (widget.userType) {
      case 'CUSTOMER':
        NavigationHelper.goToCustomerRegister(context);
        break;
      case 'EMPLOYEE':
        NavigationHelper.goToEmployeeRegister(context);
        break;
      case 'MANAGER':
        NavigationHelper.goToManagerRegister(context);
        break;
      case 'SUPERVISOR':
        NavigationHelper.goToSupervisorRegister(context);
        break;
      default:
        NavigationHelper.goToCustomerRegister(context);
    }
  }

  // Validates the email input.
  // Returns an error message if the email is invalid or empty.
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your email';
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!emailRegex.hasMatch(value)) return 'Please enter a valid email';
    return null;
  }

  // Validates the password input.
  // Returns an error message if the password is empty.
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password';
    return null;
  }

  // Builds the login form UI.
  // Contains fields for email and password, a sign-in button, and a link to sign
  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // Email Field
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 350),
              child: TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'Enter your email',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: _validateEmail,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Password Field
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 350),
              child: TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter your password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                validator: _validatePassword,
              ),
            ),
          ),
          const SizedBox(height: 12),

          const SizedBox(height: 28),

          // Sign In Button
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 350),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066CC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child:
                      _isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Sign In'),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Sign Up Link
          Center(
            child: GestureDetector(
              onTap: _navigateToSignUp,
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 14),
                  children: [
                    TextSpan(
                      text: "Don't have an account? ",
                      style: TextStyle(color: Colors.grey),
                    ),
                    TextSpan(
                      text: 'Sign up',
                      style: TextStyle(
                        color: Color(0xFF0066CC),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Forgot Password Link
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () {
                NavigationHelper.pushToForgotPassword(context);
              },
              child: const Text(
                'Forgot password?',
                style: TextStyle(
                  color: Color(0xFF0066CC),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

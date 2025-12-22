// lib/widgets/signup_form.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:optiflow/services/auth_services.dart';
import 'package:optiflow/utils/customer_validators.dart';
import 'package:optiflow/utils/navigation_helper.dart';

// A widget that provides a signup form for user registration.
// It includes fields for full name, email, address, phone number, password, and confirm
class SignupForm extends StatefulWidget {
  const SignupForm({super.key});
 
  @override
  State<SignupForm> createState() => _SignupFormState();
}

// This stateful widget manages the signup form state and handles user input.
// It includes text fields for full name, email, address, phone number, password, and
class _SignupFormState extends State<SignupForm> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

// State variables to manage loading state and password visibility.
  // It validates the input and submits the data to the server.
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Build method to render the signup form UI.
  // It includes text fields for user input and a button to submit the form.
  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Text("Registration", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue[800])),
                const SizedBox(height: 8),
                Text("Create your account", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Build each field with a label and a text field.
          // Each field has its own validation logic.
          _buildField("Full Name", _buildTextField(
            controller: _fullNameController,
            hintText: "Enter your full name",
            icon: Icons.person_outline,
            validator: requiredValidator,
          )),
          _buildField("Email", _buildTextField(
            controller: _emailController,
            hintText: "Enter your email",
            keyboardType: TextInputType.emailAddress,
            icon: Icons.email_outlined,
            validator: emailValidator,
          )),
          _buildField("Address", _buildTextField(
            controller: _addressController,
            hintText: "Enter your delivery address",
            icon: Icons.location_on_outlined,
            validator: requiredValidator,
          )),
          _buildField("Phone Number", _buildTextField(
            controller: _phoneController,
            hintText: "Enter your phone number",
            keyboardType: TextInputType.phone,
            icon: Icons.phone_outlined,
            validator: phoneValidator,
          )),
          _buildField("Password", _buildPasswordField(
            controller: _passwordController,
            hintText: "Create a password",
            isPassword: _obscurePassword,
            onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
            validator: passwordValidator,
          )),
          _buildField("Confirm Password", _buildPasswordField(
            controller: _confirmPasswordController,
            hintText: "Confirm your password",
            isPassword: _obscureConfirmPassword,
            onToggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            validator: (value) => confirmPasswordValidator(value, _passwordController.text),
            isConfirm: true,
          )),

          // Button to submit the form.
          // It triggers the signup process and shows a loading indicator while processing.
          const SizedBox(height: 32),
          Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: 350),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSignUp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[800],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("CREATE ACCOUNT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () {
                  NavigationHelper.goToCustomerLogin(context);
              },
              child: RichText(
                text: TextSpan(
                  text: "Already have an account? ",
                  style: TextStyle(color: Colors.grey[600]),
                  children: [
                    TextSpan(
                      text: "Sign in",
                      style: TextStyle(color: Colors.blue[800], fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build each field with a label and a text field.
  // It ensures consistent styling and layout for each field.
  Widget _buildField(String label, Widget field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Center(
        child: Container(
          constraints: BoxConstraints(maxWidth: 350),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[800])),
              ),
              field,
            ],
          ),
        ),
      ),
    );
  }

  // Helper method to build a text field with common properties.
  // It includes a controller, hint text, icon, and validation logic.
  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(icon, color: Colors.blue[800]),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      validator: validator,
    );
  }

  // Helper method to build a password field with toggle visibility.
  // It includes a controller, hint text, visibility toggle, and validation logic.
  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required bool isPassword,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
    bool isConfirm = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(Icons.lock_outline, color: Colors.blue[800]),
        suffixIcon: IconButton(
          icon: Icon(isPassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
          onPressed: onToggle,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      validator: validator,
    );
  }

  // Method to handle the signup process.
  // It validates the input and submits the data to the server.
  Future<void> _handleSignUp() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final response = await AuthService.registerCustomer(
          name: _fullNameController.text,
          email: _emailController.text,
          address: _addressController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
        );
        final responseBody = jsonDecode(response.body);
        final errorMessage = responseBody['message'] ?? 'Registration failed';

        // If the response is successful, show a success message and navigate to the login page.
        // If the response fails, show an error message.
        if (!mounted) return;
        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Account created successfully! Please Sign In"),
              backgroundColor: Colors.green,
            ),
          );
          NavigationHelper.goToCustomerLogin(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $errorMessage'), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration failed: ${e.toString()}'), backgroundColor: Colors.red),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

// Dispose method to clean up the controllers when the widget is removed from the widget tree.  
  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }
}

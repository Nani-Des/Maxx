import 'package:flutter/material.dart';

// A widget that provides a text field for entering a password.
class PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggle;
  final String hintText;
  final String? Function(String?)? validator;
  // Constructor for PasswordField with required parameters.
  const PasswordField({
    super.key,
    required this.controller,
    required this.obscureText,
    required this.onToggle,
    required this.hintText,
    this.validator,
  });

  // Factory constructor to create a PasswordField with a default controller.
  // This widget builds a text field for password input with validation.
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(Icons.lock_outline, color: Colors.blue[800]),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_off : Icons.visibility,
            color: Colors.grey,
          ),
          onPressed: onToggle,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      
      // Validator function to check if the password is valid.
      // It checks if the password is empty or less than 6 characters.
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Password is required';
            }
            if (value.length < 6) {
              return 'Password must be at least 6 characters';
            }
            return null;
          },
    );
  }
}

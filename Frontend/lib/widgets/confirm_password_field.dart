import 'package:flutter/material.dart';

// This widget is used to create a confirm password field with validation
// It includes a text field for entering the confirm password, an icon to toggle visibility,
class ConfirmPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final String password;
  final bool obscureText;
  final VoidCallback onToggle;
  final String hintText;
  final String? Function(String?)? validator;

  // Constructor for ConfirmPasswordField
  // It takes a controller for the text field, the original password, a boolean for obscuring text,
  // a callback for toggling visibility, a hint text, and an optional validator function.
  const ConfirmPasswordField({
    super.key,
    required this.controller,
    required this.password,
    required this.obscureText,
    required this.onToggle,
    required this.hintText,
    this.validator,
  });

  // Builds the confirm password field with the provided properties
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

      // Validation logic for the confirm password field
      // It checks if the field is empty or if the length is less than 6 characters
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Confirm password is required';
            }
            if (value.length < 6) {
              return 'Password must be at least 6 characters';
            }
            if (value != password) {
              return 'Passwords do not match';
            }
            return null;
          },
    );
  }
}

import 'package:flutter/material.dart';

// This widget is used to create an email text field with validation
// It includes a text field for entering the email, an icon, and validation logic
class EmailTextField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  // Constructor for EmailTextField
  // It takes a controller for the text field and an optional validator function.
  const EmailTextField({
    super.key,
    required this.controller,
    this.validator,
  });

  // Builds the email text field with the provided properties
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      decoration: InputDecoration(
        hintText: 'Enter your email',
        prefixIcon: Icon(Icons.email_outlined, color: Colors.blue[800]),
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

      // Validation logic for the email field
      // It checks if the field is empty or if the email format is invalid
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your email';
            }
            final emailRegex = RegExp(r'^[\w.-]+@(gmail|yahoo)\.[\w-]{2,4}$');
            if (!emailRegex.hasMatch(value)) {
              return 'Please enter a valid email';
            }
            return null;
          },
    );
  }
}

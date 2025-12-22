import 'package:flutter/material.dart';

// A widget that provides a text field for entering a full name.
class FullNameField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  const FullNameField({
    super.key,
    required this.controller,
    this.validator,
  });

  // Factory constructor to create a FullNameField with a default controller.
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: 'Enter your full name',
        prefixIcon: Icon(Icons.person_outline, color: Colors.blue[800]),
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

      // Validator function to check if the full name is valid.
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Full name is required';
            }
            return null;
          },
    );
  }
}

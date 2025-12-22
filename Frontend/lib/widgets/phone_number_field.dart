import 'package:flutter/material.dart';

// A widget that provides a text field for entering a phone number.     
class PhoneNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  // Constructor for PhoneNumberField with required parameters.
  // This widget builds a text field for phone number input with validation.
  const PhoneNumberField({
    super.key,
    required this.controller,
    this.validator,
  });

  // Factory constructor to create a PhoneNumberField with a default controller.
  // This widget builds a text field for phone number input with validation.
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.phone,
      decoration: InputDecoration(
        hintText: 'Enter your phone number',
        prefixIcon: Icon(Icons.phone_outlined, color: Colors.blue[800]),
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

      // Validator function to check if the phone number is valid.
      // It checks if the phone number is empty or does not match a basic phone number format
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Phone number is required';
            }
            final phoneRegex = RegExp(r'^\+?\d{7,15}$');
            if (!phoneRegex.hasMatch(value)) {
              return 'Please enter a valid phone number';
            }
            return null;
          },
    );
  }
}

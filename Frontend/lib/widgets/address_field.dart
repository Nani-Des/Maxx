import 'package:flutter/material.dart';

// A custom address field widget for user input
class AddressField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;

  // Constructor to initialize the address field with a controller and optional validator
  const AddressField({
    super.key,
    required this.controller,
    this.validator,
  });

  // Factory constructor to create an AddressField with a default controller.
  // This widget builds a text field for address input with validation.
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      // Controller to manage the text input
      controller: controller,
      decoration: InputDecoration(
        hintText: 'Enter your delivery address', // Placeholder text
        prefixIcon: Icon(Icons.location_on_outlined, color: Colors.blue[800]),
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
    
      // Validator to check if the input is valid
      validator: validator ??
          (value) {
            if (value == null || value.isEmpty) {
              return 'Address is required';
            }
            return null;
          },
    );
  }
}

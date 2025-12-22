// lib/widgets/employeeformfields.dart

import 'package:flutter/material.dart';
import 'package:optiflow/utils/employee_validators.dart';

//This part of the code defines reusable Email Widget for the Employee Login and Signup screens.
// It can be imported into any screen that requires an email input field.
class EmailField extends StatelessWidget {
  final TextEditingController controller;

  const EmailField({ 
    super.key,
    required this.controller,
  });

   @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'Enter your email',
            prefixIcon: const Icon(Icons.email_outlined),
            labelText: 'Email',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          validator: Validators.validateEmail,
        ),
      ),
    );
  }
}
 
/// Reusable Password Field Widget

class PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggleVisibility;

  const PasswordField({
    super.key,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        child: TextFormField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: 'Create a Password',
            prefixIcon: const Icon(Icons.lock_outline),
            labelText: 'Password',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: onToggleVisibility,
            ),
          ),
          validator: Validators.validatePassword,
        ),
      ),
    );
  }
}

/// Reusable Code for Confirm Password Field Widget
class ConfirmPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final TextEditingController passwordController;
  final bool obscureText;
  final VoidCallback onToggleVisibility;

  const ConfirmPasswordField({
    super.key,
    required this.controller,
    required this.passwordController,
    required this.obscureText,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        child: TextFormField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: 'Confirm your Password',
            prefixIcon: const Icon(Icons.lock_outline),
            labelText: 'Confirm Password',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility : Icons.visibility_off,
              ),
              onPressed: onToggleVisibility,
            ),
          ),
          validator: (value) => Validators.validateConfirmPassword(value, passwordController.text),
        ),
      ),
    );
  }
}

/// Reusable Full Name Field Widget
class NameField extends StatelessWidget {
  final TextEditingController controller;

  const NameField({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Full Name',
            hintText: 'Enter your full name',
            prefixIcon: const Icon(Icons.person_outline),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          validator: Validators.validateName,
        ),
      ),
    );
  }
}

/// Reusable Phone Number Field Widget
class PhoneField extends StatelessWidget {
  final TextEditingController controller;

  const PhoneField({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Phone Number',
            hintText: 'Enter your phone number',
            prefixIcon: const Icon(Icons.phone),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          validator: Validators.validatePhoneNumber,
        ),
      ),
    );
  }
}

///Reusable Widget for Code Generated by Manager for Employee Signup
class ManagerCodeField extends StatelessWidget {
  final TextEditingController controller;

  const ManagerCodeField({
    super.key, 
    required this.controller});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 350),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: "Manager's Code",
            hintText: "Enter the code given by your manager",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            prefixIcon: const Icon(Icons.vpn_key),
            filled: true,
            fillColor: const Color.fromARGB(255, 240, 240, 240),
          ),
          validator: Validators.validateManagerCode,
        ),
      ),
    );
  }
}


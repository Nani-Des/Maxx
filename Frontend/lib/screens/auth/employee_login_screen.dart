import 'package:flutter/material.dart';
import 'package:optiflow/widgets/app_logo.dart';
import 'package:optiflow/widgets/login_form.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/router/routes.dart';

class EmployeeLoginScreen extends StatelessWidget {
  const EmployeeLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: const AppBackButton(
          fallbackRoute: Routes.landing,
          clearStackFallback: true,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            children: [
              const AppLogo(size: 200),
              const SizedBox(height: 20),
              const Text(
                'MAXX Natural Mineral Water',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0066CC),
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'Employee Login',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sign in to your employee account',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 32),
              const LoginForm(
                userType: 'EMPLOYEE',
              ), // Using the separated LoginForm widget
            ],
          ),
        ),
      ),
    );
  }
}

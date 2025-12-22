// lib/screens/auth/customer_signup_screen.dart
import 'package:flutter/material.dart';
import 'package:optiflow/widgets/app_logo.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/widgets/signup_form.dart';

/// Simple wrapper screen that shows the extracted `SignupForm` widget.
class CustomerSignUpScreen extends StatelessWidget {
  const CustomerSignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: const AppBackButton(
          fallbackRoute: Routes.authCustomerLogin,
          clearStackFallback: true,
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: const [
            AppLogo(size: 60),
            SizedBox(width: 10),
            Text(
              "MAXX Natural Mineral Water",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
                fontSize: 24,
              ),
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: SignupForm(),
      ),
    );
  }
}

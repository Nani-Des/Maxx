import 'package:flutter/material.dart';
import 'package:optiflow/services/token_service.dart';

class AuthGuard extends StatelessWidget {
  final Widget child;
  final String requiredRole; // 'EMPLOYEE', 'MANAGER', 'CUSTOMER'

  const AuthGuard({super.key, required this.child, required this.requiredRole});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkAuthentication(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || !snapshot.data!) {
          // Not authenticated, redirect to login
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacementNamed(
              context,
              '/${requiredRole.toLowerCase()}/login',
            );
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Check role
        return FutureBuilder<String?>(
          future: TokenService.getUserRole(),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final userRole = roleSnapshot.data;
            if (userRole != requiredRole) {
              // Wrong role, redirect to appropriate login
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Navigator.pushReplacementNamed(
                  context,
                  '/${userRole?.toLowerCase() ?? 'customer'}/login',
                );
              });
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            return child;
          },
        );
      },
    );
  }

  Future<bool> _checkAuthentication() async {
    return await TokenService.isAuthenticated();
  }
}

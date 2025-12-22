/**
 * Wrapping context.go('/some/path') calls into static helper methods.

This simply means that:
All navigation paths are centralized in one place (which is good for consistency).
Paths can be changed in one place if it ever changes.
 */
///
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:optiflow/router/routes.dart';
import 'package:provider/provider.dart';
import 'package:optiflow/services/auth_state.dart';
import 'package:optiflow/services/token_service.dart';

class NavigationHelper {
  // Auth navigation
  static void goToCustomerLogin(BuildContext context) {
    context.go(Routes.authCustomerLogin);
  }

  static void goToEmployeeLogin(BuildContext context) {
    context.go(Routes.authEmployeeLogin);
  }

  static void goToManagerLogin(BuildContext context) {
    context.go(Routes.authManagerLogin);
  }

  static void gotoSupervisorLogin(BuildContext context) {
    context.go(Routes.authSupervisorLogin);
  }

  static void goToCustomerRegister(BuildContext context) {
    context.go(Routes.authCustomerRegister);
  }

  static void goToEmployeeRegister(BuildContext context) {
    context.go(Routes.authEmployeeRegister);
  }

  static void goToManagerRegister(BuildContext context) {
    context.go(Routes.authManagerRegister);
  }

  static void goToSupervisorRegister(BuildContext context) {
    context.go(Routes.authSupervisorRegister);
  }

  // Forgot password navigation
  static void goToForgotPasswordEmail(BuildContext context) {
    context.go(Routes.forgotPasswordEmail);
  }

  static void goToForgotPasswordCode(BuildContext context, String email) {
    context.go('${Routes.forgotPasswordCode}/$email');
  }

  static void goToForgotPasswordNew(
    BuildContext context,
    String email,
    String otp,
    String userType,
  ) {
    context.go(
      '${Routes.forgotPasswordNew}?email=$email&otp=$otp&userType=$userType',
    );
  }

  // Dashboard navigation
  static void goToCustomerDashboard(BuildContext context) {
    context.go(Routes.customerDashboard);
  }

  static void goToEmployeeDashboard(BuildContext context) {
    context.go(Routes.employeeDashboard);
  }

  static void goToManagerDashboard(BuildContext context) {
    context.go(Routes.managerDashboard);
  }

  static void pushtoDriverDashboard(BuildContext context, {Object? extra}) {
    // Using context.go for dashboard navigation so login page is replaced.
    context.push(Routes.driverDashboard);
  }

  static void gotoSupervisorDashboard(BuildContext context) {
    context.go(Routes.supervisorDashboard);
  }

  // Profiles Navigation
  static void pushtoEmployeeProfile(BuildContext context) {
    context.push(Routes.employeeProfile);
  }

  // Navigate to the employee edit profile screen, passing the existing profile in `extra`.
  // Returns the value passed when the edit screen pops (if any).
  static Future<T?> goToEmployeeEditProfile<T>(
    BuildContext context,
    Map<String, dynamic> profile,
  ) {
    return context.push<T?>(Routes.employeeEditProfile, extra: profile);
  }

  // Landing
  static void goToLanding(BuildContext context) {
    context.go(Routes.landing);
  }

  // Info pages
  static void goToServices(BuildContext context) {
    context.go(Routes.services);
  }

  static void goToAbout(BuildContext context) {
    context.push(Routes.about);
  }

  static void goToContact(BuildContext context) {
    context.push(Routes.contact);
  }

  // Logout - clears navigation stack and goes to landing
  static void logout(BuildContext context) {
    // history for web/desktop. This avoids using Navigator named routes.
    // Clear auth state first so the router redirect won't immediately send
    // the user back to a protected page.
    try {
      Provider.of<AuthState>(context, listen: false).logout();
    } catch (_) {}
    context.go(Routes.newLanding);
  }

  // Employee logout - redirects to mod.myadmo.com (for Manager, Employee, Supervisor)
  static void logoutEmployee(BuildContext context) {
    try {
      Provider.of<AuthState>(context, listen: false).logout();
    } catch (_) {}

    // Clear known localStorage keys and token to avoid stale state when redirecting

    // Clear token via TokenService (SharedPreferences wrapper)
    try {
      TokenService.clearToken();
    } catch (_) {}

    // Navigate to the app landing route
    try {
      context.go(Routes.landing);
    } catch (_) {
      // Fallback: use the legacy newLanding if routing fails
      context.go(Routes.newLanding);
    }
    // Also try to clear token via TokenService (SharedPreferences wrapper)
    try {
      TokenService.clearToken();
    } catch (_) {}

    // Navigate to the app landing route (WebViewHomeScreen)
    try {
      context.go(Routes.landing);
    } catch (_) {
      // Fallback: use the legacy newLanding if routing fails
      context.go(Routes.newLanding);
    }
  }

  // Customer logout - redirects to max.myadmo.com
  static void logoutCustomer(BuildContext context) {
    try {
      Provider.of<AuthState>(context, listen: false).logout();
    } catch (_) {}

    // Clear token via TokenService (SharedPreferences wrapper)
    try {
      TokenService.clearToken();
    } catch (_) {}

    // Fallback for all platforms: go to landing or external URL if needed
    context.go(Routes.newLanding);
  }

  // Clear-stack helpers to navigate to specific login screens
  static void goToCustomerLoginClear(BuildContext context) {
    // Use go_router to navigate to login. context.go replaces the current
    // location under go_router's API.
    context.go(Routes.authCustomerLogin);
  }

  static void goToEmployeeLoginClear(BuildContext context) {
    context.go(Routes.authEmployeeLogin);
  }

  static void goToManagerLoginClear(BuildContext context) {
    context.go(Routes.authManagerLogin);
  }

  // Settings navigation
  static void pushToSettings(BuildContext context) {
    context.push(Routes.settings);
  }

  // Go back to login (used after account deletion)
  static void goToLogin(BuildContext context) {
    try {
      Provider.of<AuthState>(context, listen: false).logout();
    } catch (_) {}
    context.go(Routes.landing);
  }

  // Forgot Password navigation that preserves navigation stack. This is used if you want to be able to go back but don't have a fallback route.
  static void pushToForgotPassword(BuildContext context) {
    context.push(Routes.forgotPasswordEmail);
  }

  //======== MANAGER=======
  static void pushToMyTasks(BuildContext context) {
    context.push(Routes.myTasks);
  }

  // Employee Tasks dispatcher - navigates to a department-specific task screen.
  // Returns true/false or any result from the pushed screen.
  static Future<T?> goToEmployeeTasks<T>(
    BuildContext context,
    String? department,
  ) {
    if (department == null) return context.push<T?>(Routes.employeeTasks);

    final key = department.toLowerCase().trim();

    // Redirect Palleter to the basic tasks screen, but send Driver's Assistant to the assistant task screen
    if (key == 'palleter' || key == 'palletter' || key == 'operator') {
      return context.push<T?>(Routes.employeeTasks);
    }
    if (key == "driver's assistant" ||
        key == 'drivers assistant' ||
        key == 'driver assistant') {
      return context.push<T?>(Routes.assistantTasks);
    }

    // Handle other departments
    switch (key) {
      case 'driver':
        return context.push<T?>(Routes.driverTasks);
      case 'baggers':
      case 'bagger':
        return context.push<T?>(Routes.baggerTasks);
      // case 'operator':
      //   return context.push<T?>(Routes.operatorTasks);
      default:
        return context.push<T?>(Routes.employeeTasks);
    }
  }
}

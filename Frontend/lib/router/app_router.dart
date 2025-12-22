// This file helps to define routes and makes the router reactive when 'authState' changes.
// 'authState' is initialized in the main.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:optiflow/screens/auth/supervisor_login_screen.dart';
import 'package:optiflow/screens/auth/supervisor_signup_screen.dart';
import 'package:optiflow/screens/dashboard/supervisor_dashboard_screen.dart';
import 'package:optiflow/screens/employee/widgets/employee_edit_profile_screen.dart';
import 'package:optiflow/screens/employee/widgets/employee_profile_screen.dart';
import 'package:optiflow/screens/employee/widgets/tasks/bagger_tasks_screen.dart';
import 'package:optiflow/screens/services_screen.dart';
import 'package:optiflow/screens/about_screen.dart';
import 'package:optiflow/screens/contact_screen.dart';
import 'package:optiflow/screens/access_denied_screen.dart';
import 'package:optiflow/screens/manager/manager_tasks_screen.dart';
import 'package:optiflow/services/auth_state.dart';
import 'package:optiflow/router/routes.dart';

// Import your screens
import 'package:optiflow/screens/webview_home_screen.dart';
import 'package:optiflow/screens/auth/customer_login_screen.dart';
import 'package:optiflow/screens/auth/employee_login_screen.dart';
import 'package:optiflow/screens/auth/manager_login_screen.dart';
import 'package:optiflow/screens/auth/customer_signup_screen.dart';
import 'package:optiflow/screens/auth/employee_signup_screen.dart';
import 'package:optiflow/screens/auth/manager_signup_screen.dart';
import 'package:optiflow/screens/customer_home_screen.dart';
import 'package:optiflow/screens/supervisor/driver_dashboard_screen.dart';
import 'package:optiflow/screens/supervisor/backlog_request_screen.dart';
import 'package:optiflow/screens/manager_dashboard_screen.dart';
import 'package:optiflow/screens/manager/backlog_review_screen.dart';
// Task screens
import 'package:optiflow/screens/employee/widgets/tasks/employee_tasks_screen.dart';
import 'package:optiflow/screens/employee/widgets/tasks/driver_tasks_screen.dart';
import 'package:optiflow/screens/employee/widgets/tasks/palleter_tasks_screen.dart';
import 'package:optiflow/screens/employee/widgets/tasks/operator_tasks_screen.dart';
import 'package:optiflow/screens/employee/assistant_tasks_screen.dart';
import 'package:optiflow/screens/forgot_password/enter_email_screen.dart';
import 'package:optiflow/screens/forgot_password/enter_code_screen.dart';
import 'package:optiflow/screens/forgot_password/new_password_screen.dart';
import 'package:optiflow/screens/settings_screen.dart';
import 'package:optiflow/screens/employee/employee_dashboard_screen.dart';

class AppRouter {
  static GoRouter createRouter(AuthState authState) {
    return GoRouter(
      // Ensure GoRouter re-evaluates redirects when AuthState changes.
      // This avoids recreating the router on every auth change and prevents
      // the router from resetting navigation back to the landing page.
      refreshListenable: authState,
      initialLocation: Routes.landing,
      redirect: (context, state) {
        final isAuthenticated = authState.isAuthenticated;
        final isLoggingIn = state.matchedLocation.startsWith('/auth/');
        final isForgotPassword = state.matchedLocation.startsWith(
          '/forgot-password',
        );
        final isLanding = state.matchedLocation == '/';
        final isPublicRoute = [
          Routes.services,
          Routes.about,
          Routes.contact,
        ].contains(state.matchedLocation);

        // Allow access to public routes without authentication
        if (isPublicRoute) return null;

        // If user is not authenticated and trying to access protected routes
        if (!isAuthenticated &&
            !isLoggingIn &&
            !isForgotPassword &&
            !isLanding) {
          return '/';
        }

        // If user is authenticated and trying to access a protected dashboard
        // ensure the user's role matches the dashboard being requested. If
        // not, send them to the access denied page.
        if (isAuthenticated) {
          final protectedDashboardRoutes = {
            // Dashboards
            Routes.customerDashboard: 'customer',
            Routes.employeeDashboard: 'employee',
            Routes.managerDashboard: 'manager',
            Routes.supervisorDashboard: 'supervisor',
            // Allow both manager and supervisor to access the driver dashboard
            Routes.driverDashboard: ['supervisor', 'manager'],
            // Employee profiles
            Routes.employeeProfile: 'employee',
            Routes.employeeEditProfile: 'employee',

            // Employee task screens
            Routes.employeeTasks: 'employee',
            Routes.driverTasks: 'employee',
            Routes.baggerTasks: 'employee',
            Routes.palleterTasks: 'employee',
            Routes.operatorTasks: 'employee',
            Routes.assistantTasks: 'employee',

            // Manager specific
            Routes.myTasks: 'manager',

            // Backlog / Backfill permission flows
            Routes.supervisorBacklogRequest: 'supervisor',
            Routes.managerBacklogReview: 'manager',
          };

          final requiredRole = protectedDashboardRoutes[state.matchedLocation];
          if (requiredRole != null) {
            final userRole = authState.userRole?.toLowerCase();
            // requiredRole can be a String or a List<String>
            if (requiredRole is String) {
              if (userRole != requiredRole) return Routes.accessDenied;
            } else if (requiredRole is List) {
              final lowered =
                  requiredRole.map((r) => r.toString().toLowerCase()).toList();
              if (!lowered.contains(userRole)) return Routes.accessDenied;
            } else {
              // unexpected type - deny access by default
              return Routes.accessDenied;
            }
          }
        }

        // No redirect needed
        return null;
      },
      routes: [
        // Landing page (public) - used WebViewHomeScreen as the new landing
        GoRoute(
          path: Routes.landing,
          builder: (context, state) => const WebViewHomeScreen(),
        ),

        // Info pages (public)
        GoRoute(
          path: Routes.services,
          builder: (context, state) => const ServicesScreen(),
        ),
        GoRoute(
          path: Routes.about,
          builder: (context, state) => const AboutScreen(),
        ),
        GoRoute(
          path: Routes.contact,
          builder: (context, state) => const ContactScreen(),
        ),

        // Access denied (shown when authenticated users try to access pages
        // they don't have permission for)
        GoRoute(
          path: Routes.accessDenied,
          builder: (context, state) => const AccessDeniedScreen(),
        ),

        // Auth routes (public)
        GoRoute(
          path: Routes.authCustomerLogin,
          builder: (context, state) => CustomerLoginScreen(),
        ),
        GoRoute(
          path: Routes.authEmployeeLogin,
          builder: (context, state) => EmployeeLoginScreen(),
        ),
        GoRoute(
          path: Routes.authManagerLogin,
          builder: (context, state) => ManagerLoginScreen(),
        ),
        GoRoute(
          path: Routes.authSupervisorLogin,
          builder: (context, state) => SupervisorLoginScreen(),
        ),
        GoRoute(
          path: Routes.authCustomerRegister,
          builder: (context, state) => CustomerSignUpScreen(),
        ),
        GoRoute(
          path: Routes.authEmployeeRegister,
          builder: (context, state) => EmployeeRegistrationScreen(),
        ),
        GoRoute(
          path: Routes.authManagerRegister,
          builder: (context, state) => ManagerSignupScreen(),
        ),
        GoRoute(
          path: Routes.authSupervisorRegister,
          builder: (context, state) => SupervisorRegistrationScreen(),
        ),

        // Forgot password routes (public)
        GoRoute(
          path: Routes.forgotPasswordEmail,
          builder: (context, state) => EnterEmailScreen(),
        ),
        GoRoute(
          path: '${Routes.forgotPasswordCode}/:email',
          builder: (context, state) {
            final email = state.pathParameters['email']!;
            return EnterCodeScreen(email: email);
          },
        ),
        GoRoute(
          path: Routes.forgotPasswordNew,
          builder: (context, state) {
            final uri = Uri.parse(state.uri.toString());
            final queryParams = uri.queryParameters;
            return NewPasswordScreen(
              email: queryParams['email']!,
              otp: queryParams['otp']!,
              userType: queryParams['userType']!,
            );
          },
        ),

        // Protected dashboard routes
        GoRoute(
          path: Routes.customerDashboard,
          builder: (context, state) => CustomerHomeScreen(),
        ),
        GoRoute(
          path: Routes.employeeDashboard,
          builder: (context, state) => EmployeeDashboardScreen(),
        ),
        GoRoute(
          path: Routes.managerDashboard,
          builder: (context, state) => ManagerDashboardScreen(),
        ),
        GoRoute(
          path: Routes.driverDashboard,
          builder: (context, state) => DriverDashboardScreen(),
        ),
        GoRoute(
          path: Routes.supervisorDashboard,
          builder: (context, state) => SupervisorDashboardScreen(),
        ),
        // Supervisor backlog request
        GoRoute(
          path: Routes.supervisorBacklogRequest,
          builder: (context, state) => const BacklogRequestScreen(),
        ),

        // Employee Profiles
        GoRoute(
          path: Routes.employeeProfile,
          builder: (context, state) => EmployeeProfileScreen(),
        ),
        // Employee tasks (department specific)
        GoRoute(
          path: Routes.employeeTasks,
          builder: (context, state) => const EmployeeTasksScreen(),
        ),
        GoRoute(
          path: Routes.assistantTasks,
          builder: (context, state) => const AssistantTasksScreen(),
        ),
        GoRoute(
          path: Routes.driverTasks,
          builder: (context, state) => const DriverTasksScreen(),
        ),
        GoRoute(
          path: Routes.baggerTasks,
          builder: (context, state) => const BaggerTasksScreen(),
        ),
        GoRoute(
          path: Routes.palleterTasks,
          builder: (context, state) => const PalleterTasksScreen(),
        ),
        GoRoute(
          path: Routes.operatorTasks,
          builder: (context, state) => const OperatorTasksScreen(),
        ),
        GoRoute(
          path: Routes.employeeEditProfile,
          builder: (context, state) {
            final extra = state.extra;
            final profile =
                extra is Map<String, dynamic> ? extra : <String, dynamic>{};
            return EmployeeEditProfileScreen(employeeProfile: profile);
          },
        ),

        //=========MANAGER=========
        GoRoute(
          path: Routes.myTasks,
          builder: (context, state) => ManagerTasksScreen(),
        ),
        // Manager backlog review
        GoRoute(
          path: Routes.managerBacklogReview,
          builder: (context, state) => const ManagerBacklogReviewScreen(),
        ),

        // Settings route (protected)
        GoRoute(
          path: Routes.settings,
          builder: (context, state) => SettingsScreen(),
        ),
      ],
      errorBuilder:
          (context, state) => Scaffold(
            appBar: AppBar(title: const Text('Page Not Found')),
            body: const Center(child: Text('404 - Page Not Found')),
          ),
    );
  }

  // Helper method to get dashboard route based on user role
  static String getDashboardRoute(String? userRole) {
    switch (userRole?.toLowerCase()) {
      case 'customer':
        return Routes.customerDashboard;
      case 'employee':
        return Routes.employeeDashboard;
      case 'manager':
        return Routes.managerDashboard;
      case 'supervisor':
        return Routes.supervisorDashboard;
      default:
        return Routes.landing;
    }
  }
}

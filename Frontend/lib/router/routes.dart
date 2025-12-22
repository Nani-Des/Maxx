// lib/router/routes.dart

/// Central route constants to avoid hard-coded strings across the app.
class Routes {
  // Landing
  static const String landing = '/';
  static const String newLanding = 'https://mod.myadmo.com';

  // Info pages
  static const String services = '/services';
  static const String about = '/about';
  static const String contact = '/contact';

  // Auth
  static const String authCustomerLogin = '/auth/customer/login';
  static const String authEmployeeLogin = '/auth/employee/login';
  static const String authManagerLogin = '/auth/manager/login';
  static const String authSupervisorLogin = '/auth/supervisor/login';

  static const String authCustomerRegister = '/auth/customer/register';
  static const String authEmployeeRegister = '/auth/employee/register';
  static const String authManagerRegister = '/auth/manager/register';
  static const String authSupervisorRegister = '/auth/supervisor/register';

  // Forgot password
  static const String forgotPasswordEmail = '/forgot-password/email';
  static const String forgotPasswordCode =
      '/forgot-password/code'; // append /:email
  static const String forgotPasswordNew = '/forgot-password/new';

  // Dashboards
  static const String customerDashboard = '/customer/dashboard';
  static const String employeeDashboard = '/employee/dashboard';
  static const String managerDashboard = '/manager/dashboard';
  static const String driverDashboard = '/driver/dashboard';
  static const String supervisorDashboard = '/supervisor/dashboard';

  // Employee Profiles
  static const String employeeProfile =
      '/employee/dashboard/profile'; // Viewing the full profile
  static const String employeeEditProfile =
      '/employee/dashboard/edit-profile'; // Editing the employee profile

  // Employee Tasks (department specific)
  static const String employeeTasks = '/employee/tasks';
  static const String driverTasks = '/employee/tasks/driver';
  static const String baggerTasks = '/employee/tasks/bagger';
  static const String palleterTasks = '/employee/tasks/palleter';
  static const String operatorTasks = '/employee/tasks/operator';
  static const String assistantTasks = '/employee/tasks/assistant';

  //======== MANAGER========
  static const String myTasks = '/manager/dashboard/my-tasks';

  // Settings
  static const String settings = '/settings';

  // Backlog / Backfill permission flows
  static const String supervisorBacklogRequest = '/supervisor/backlog/request';
  static const String managerBacklogReview = '/manager/backlog/review';

  // Access denied
  static const String accessDenied = '/access-denied';
}

// Employee Dashboard model to load the data from the backend and match them to the employee dashboard

class EmployeeDashboard {
  final String name; // from the User Model
  final String email; // also from the User Model
  final String? employeeId; // From the EmployeeProfile Model
  final String? department; // From the EmployeeProfile
  final String? phone; // Same
  final double?
  salary; // optional as it needs to be generated (latest generated salary)
  final int? loads; // driver only
  final int? sales; // driver only
  final double? debts; // driver only
  final String? announcement; // Company-wide messages

  EmployeeDashboard({
    required this.name,
    required this.email,
    this.employeeId,
    this.department,
    this.phone,
    this.salary,
    this.loads,
    this.sales,
    this.debts,
    this.announcement,
  });

  factory EmployeeDashboard.fromJson(Map<String, dynamic> json) {
    return EmployeeDashboard(
      name: json['name'] ?? "",
      email: json['email'] ?? "",
      employeeId: json['employeeProfile']?['employeeId'],
      department: json['employeeProfile']?['department'],
      phone: json['employeeProfile']?['phone'],
      salary: json['salary'] != null ? (json['salary']).toDouble() : null,
      //loads: json['loads'],
      // sales: json['sales'],
      // debts: json['debts'] != null ? (json['debts']).toDouble() : null,
      announcement: json['announcements'] ?? "No Announcements",
    );
  }
}

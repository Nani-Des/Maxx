import 'package:flutter/material.dart';
import 'package:optiflow/services/employee_services.dart';
import 'package:optiflow/services/announcement_service.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/widgets/announcement_detail_dialog.dart';
import 'package:optiflow/screens/employee/employee_salary_screen.dart';

class EmployeeDashboardScreen extends StatefulWidget {
  const EmployeeDashboardScreen({super.key});

  @override
  State<EmployeeDashboardScreen> createState() =>
      _EmployeeDashboardScreenState();
}

class _EmployeeDashboardScreenState extends State<EmployeeDashboardScreen> {
  // State variables to hold data and loading/error states
  Map<String, dynamic>? employeeProfile; //profile data fetched from backend
  bool isLoading = true; // loading indicator
  String? errorMessage; // to store any error messages
  List<Map<String, dynamic>> _announcements = [];
  bool _loadingAnnouncements = false;

  // Runs immediately the screen opens
  @override
  void initState() {
    super.initState();
    // As soon as this screen is opened, fetch employee profile
    fetchProfile();
    _fetchAnnouncements();
  }

  Future<void> _fetchAnnouncements() async {
    if (!mounted) return;
    setState(() => _loadingAnnouncements = true);
    try {
      final body = await AnnouncementService.getAnnouncements(
        audience: 'EMPLOYEE',
      );
      final items =
          (body['data'] is List)
              ? List<Map<String, dynamic>>.from(body['data'])
              : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _announcements = items;
        _loadingAnnouncements = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _announcements = [];
        _loadingAnnouncements = false;
      });
    }
  }

  // Function to call the service and get profile data
  Future<void> fetchProfile() async {
    if (!mounted) return;
    try {
      // Call the EmployeeServices method (already written is)
      final data = await EmployeeServices.getEmployeeProfile();

      // Update state to show the data on screen
      if (!mounted) return;
      setState(() {
        employeeProfile = data;
        isLoading = false;
      });
    } catch (e) {
      // Catch and display errors
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        title: const Text('Employee Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            icon: const Icon(Icons.refresh),
            color: Colors.white,
            onPressed: () => fetchProfile(),
          ),
          IconButton(
            tooltip: 'Refresh announcements',
            color: Colors.white,
            icon: const Icon(Icons.announcement_outlined),
            onPressed: _fetchAnnouncements,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetchProfile,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child:
              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : (errorMessage != null)
                  ? Center(child: Text('Error: $errorMessage'))
                  : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 20),
                        _buildInfoGrid(context),
                        const SizedBox(height: 20),

                        // Announcements section
                        const Text(
                          'Announcements',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color(0xFF0066CC),
                          ),
                        ),
                        const SizedBox(height: 8),

                        if (_loadingAnnouncements) ...[
                          const SizedBox(
                            height: 120,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ] else if (_announcements.isEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Color.fromRGBO(0, 0, 0, 0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'No announcements yet',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'There are no announcements for your role at the moment. Check back later.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          SizedBox(
                            height: 240,
                            child: ListView.separated(
                              itemCount: _announcements.length,
                              separatorBuilder:
                                  (_, _) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final ann = _announcements[index];
                                final title = ann['title'] ?? '';
                                final content = ann['content'] ?? '';
                                final createdAt = ann['createdAt'];
                                final created =
                                    createdAt != null
                                        ? DateTime.tryParse(
                                              createdAt.toString(),
                                            ) ??
                                            DateTime.now()
                                        : DateTime.now();

                                return ListTile(
                                  onTap:
                                      () => showDialog(
                                        context: context,
                                        builder:
                                            (_) => AnnouncementDetailDialog(
                                              announcement: ann,
                                              showAudiences: false,
                                            ),
                                      ),
                                  title: Text(title),
                                  subtitle: Text(
                                    content,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Text(
                                    '${created.month}/${created.day}/${created.year}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
        ),
      ),
    );
  }

  // Widget that builds the actual dashboard layout
  Widget buildDashboardContent() {
    return const SizedBox.shrink();
  }

  // Helper widget to create each dashboard Info Card
  // Widget buildInfoCard(String title, String value) {
  //   // Keep this helper available for custom grids if needed
  //   return Card(
  //     elevation: 2,
  //     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  //     child: Padding(
  //       padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
  //       child: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //           Text(
  //             title,
  //             style: const TextStyle(
  //               fontSize: 14,
  //               fontWeight: FontWeight.w600,
  //               color: Colors.grey,
  //             ),
  //           ),
  //           const SizedBox(height: 8),
  //           Text(value, style: const TextStyle(fontSize: 16, height: 1.2)),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildHeader(BuildContext context) {
    final name =
        _readField(employeeProfile, ['name', 'fullName', 'firstName']) ??
        'Employee';
    final role = _readField(employeeProfile, ['role']) ?? 'Employee';
    final email = _readField(employeeProfile, ['email', 'emailAddress']) ?? '';
    final dept = _readField(employeeProfile, ['department', 'dept']);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () async {
            final ctx = context;
            final result = await showDialog(
              context: ctx,
              builder:
                  (ctx) => _EmployeeProfileDialog(
                    name: name,
                    role: role,
                    email: email,
                    department: dept,
                  ),
            );

            if (!mounted) return;
            if (result == 'edit') {
              if (!mounted) return;
              final res = await NavigationHelper.goToEmployeeEditProfile(
                // ignore: use_build_context_synchronously
                ctx,
                employeeProfile ?? {},
              );
              if (!mounted) return;
              if (res == true) {
                if (!mounted) return;
                await fetchProfile();
              }
            }
          },
          child: CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xFF0066CC),
            child: Text(
              _initials(name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(role, style: TextStyle(color: Colors.grey[700])),
              const SizedBox(height: 6),
              if (email.isNotEmpty)
                Text(email, style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoGrid(BuildContext context) {
    final dept = _readField(employeeProfile, ['department', 'dept']) ?? 'N/A';
    final role = _readField(employeeProfile, ['role']) ?? 'N/A';
    final email =
        _readField(employeeProfile, ['email', 'emailAddress']) ?? 'N/A';
    final phone =
        _readField(employeeProfile, ['phone', 'phoneNumber']) ?? 'N/A';

    return GridView.count(
      crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _infoTile(Icons.apartment, 'Department', dept),
        _infoTile(Icons.badge, 'Role', role),
        _infoTile(Icons.email_outlined, 'Email', email),
        _infoTile(Icons.phone, 'Phone', phone),
      ],
    );
  }

  Widget _infoTile(IconData icon, String title, String value) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Color.fromARGB((0.04 * 255).round(), 0, 0, 0),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0x110066CC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF0066CC)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  // Utility that tries multiple keys in the profile map and returns the first found value
  String? _readField(Map<String, dynamic>? map, List<String> keys) {
    if (map == null) return null;
    for (final k in keys) {
      final v = map[k];
      if (v != null) return v.toString();
    }
    return null;
  }
}

// Employee Profile Dialog Widget
class _EmployeeProfileDialog extends StatelessWidget {
  final String name;
  final String role;
  final String email;
  final String? department;

  const _EmployeeProfileDialog({
    required this.name,
    required this.role,
    required this.email,
    this.department,
  });

  // Helper to generate initials from name
  String _getInitials(String name) {
    return name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0] : '')
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 2,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Profile Picture Section
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: const Color(0xFF0066CC),
                      child: Text(
                        _getInitials(name),
                        style: const TextStyle(
                          fontSize: 36,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.camera_alt,
                            color: Color(0xFF0066CC),
                            size: 20,
                          ),
                          onPressed: () {
                            // TODO: BACKEND INTEGRATION - Handle profile picture upload
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Profile picture update coming soon!',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Full Name
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0066CC),
                  ),
                ),
                const SizedBox(height: 16),

                // Role/Job Title
                Text(
                  role,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),

                // Email
                Text(
                  email,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),

                const SizedBox(height: 32),

                // Profile Options (adapted for employees)
                _ProfileOption(
                  icon: Icons.person_outline,
                  title: 'View Profile',
                  onTap: () {
                    NavigationHelper.pushtoEmployeeProfile(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.edit_outlined,
                  title: 'Edit Profile',
                  onTap: () {
                    Navigator.pop(context, 'edit');
                  },
                ),
                _ProfileOption(
                  icon: Icons.assignment_outlined,
                  title: 'My Tasks',
                  onTap: () async {
                    Navigator.pop(context);
                    await NavigationHelper.goToEmployeeTasks(
                      context,
                      department,
                    );
                  },
                ),
                _ProfileOption(
                  icon: Icons.attach_money_outlined,
                  title: 'Salary Details',
                  onTap: () {
                    Navigator.pop(context);
                    // Navigate to the dedicated Employee Salary screen
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (ctx) => const EmployeeSalaryScreen(),
                      ),
                    );
                  },
                ),
                _ProfileOption(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  onTap: () {
                    NavigationHelper.pushToForgotPassword(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.settings,
                  title: 'Settings',
                  onTap: () {
                    NavigationHelper.pushToSettings(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  onTap: () {
                    Navigator.pop(context);
                    NavigationHelper.goToContact(context);
                  },
                ),

                const SizedBox(height: 16),

                // Logout Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _showLogoutDialog(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[50],
                      foregroundColor: Colors.red,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Logout'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  NavigationHelper.logoutEmployee(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logged out successfully')),
                  );
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Logout'),
              ),
            ],
          ),
    );
  }
}

// Profile Option Widget
class _ProfileOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF0066CC), size: 20),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

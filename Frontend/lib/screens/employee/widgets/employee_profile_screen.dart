import 'package:flutter/material.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/services/employee_services.dart';

class EmployeeProfileScreen extends StatefulWidget {
  const EmployeeProfileScreen({super.key});

  @override
  State<EmployeeProfileScreen> createState() => _EmployeeProfileScreenState();
}

class _EmployeeProfileScreenState extends State<EmployeeProfileScreen> {
  Map<String, dynamic>? profileData; // Storing Profile data from backend
  bool isLoading = true; // Track loading state
  String? errorMessage; // Store error message (in case something went wrong)

  @override
  void initState() {
    super.initState();
    _fetchProfile(); // Calling API as soon as the screen is opened
  }

  Future<void> _fetchProfile() async {
    try {
      final data = await EmployeeServices.getEmployeeProfile();
      setState(() {
        profileData = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (errorMessage != null) {
      return Scaffold(body: Center(child: Text("Error: $errorMessage")));
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(color: Colors.white),
        title: Text(
          "Employee Profile",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.blue.shade600,
      ),
      body:
          profileData == null
              ? const Center(child: Text("No Profile data found"))
              : SingleChildScrollView(
                child: Column(
                  children: [
                    // Profile Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      color: Colors.blue.shade600,
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            child: Text(
                              (profileData!['name'] ?? 'U')[0].toUpperCase(),
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            profileData!['name'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            profileData!['role'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Details Section
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _buildProfileTile(
                            icon: Icons.email,
                            label: "Email",
                            value: profileData!['email'] ?? 'N/A',
                          ),
                          _buildProfileTile(
                            icon: Icons.business,
                            label: "Department",
                            value: profileData!['department'] ?? 'N/A',
                          ),
                          _buildProfileTile(
                            icon: Icons.phone,
                            label: "Phone Number",
                            value: profileData!['phone'] ?? 'N/A',
                          ),
                          _buildProfileTile(
                            icon: Icons.badge,
                            label: "Employee ID",
                            value: profileData!['id'].toString(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  // Reusable ListTile builder for profile details
  Widget _buildProfileTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 4,
          ),
          leading: Icon(icon, color: Colors.blue.shade600, size: 22),
          title: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          subtitle: Text(value, style: const TextStyle(fontSize: 14)),
        ),
      ),
    );
  }
}

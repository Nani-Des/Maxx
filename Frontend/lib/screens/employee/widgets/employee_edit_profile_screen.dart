import 'package:flutter/material.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/services/employee_services.dart';
import 'package:optiflow/utils/employee_validators.dart';
import 'package:optiflow/widgets/app_back_button.dart';

class EmployeeEditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> employeeProfile;

  // This screen is routed via go_router and receives the existing profile
  // in state.extra when navigated using NavigationHelper.goToEmployeeEditProfile.
  const EmployeeEditProfileScreen({super.key, required this.employeeProfile});

  @override
  State<EmployeeEditProfileScreen> createState() =>
      _EmployeeEditProfileScreenState();
}

class _EmployeeEditProfileScreenState extends State<EmployeeEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _deptController;
  String? _selectedDepartment;

  final List<String> _departments = [
    'Driver',
    'Operator',
    'Palleter',
    'Driver\'s Assistant',
    'Bagger',
  ];

  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.employeeProfile['name'] ?? '',
    );
    _emailController = TextEditingController(
      text: widget.employeeProfile['email'] ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.employeeProfile['phone'] ?? '',
    );
    _deptController = TextEditingController(
      text: widget.employeeProfile['department'] ?? '',
    );

    // Ensure the department value exists in our list
    String? dept = widget.employeeProfile['department'];
    if (dept == 'Baggers') dept = 'Bagger'; // Handle legacy data
    _selectedDepartment = _departments.contains(dept) ? dept : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _deptController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final updatedData = {
        "name": _nameController.text.trim(),
        "email": _emailController.text.trim(),
        "phone": _phoneController.text.trim(),
        "department": (_selectedDepartment ?? _deptController.text).trim(),
      };

      await EmployeeServices.updateEmployeeProfile(updatedData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile updated successfully!")),
      );

      Navigator.of(context).pop(true); // return true to indicate success
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: const Color(0xFF0066CC),
        leading: AppBackButton(
          fallbackRoute: Routes.employeeDashboard,
          color: Colors.black,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 350),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: Validators.validateName,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: Validators.validateEmail,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    keyboardType: TextInputType.phone,
                    validator: Validators.validatePhoneNumber,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDepartment,
                    decoration: const InputDecoration(labelText: 'Department'),
                    items:
                        _departments
                            .map(
                              (d) => DropdownMenuItem(value: d, child: Text(d)),
                            )
                            .toList(),
                    onChanged: (v) => setState(() => _selectedDepartment = v),
                    validator: Validators.validateDepartment,
                  ),
                  const SizedBox(height: 20),
                  isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0066CC),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Save Changes'),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

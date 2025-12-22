import 'package:flutter/material.dart';
import 'package:optiflow/router/routes.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/utils/employee_validators.dart';
import 'package:optiflow/widgets/app_back_button.dart';

class ManagerEditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> managerProfile;

  const ManagerEditProfileScreen({super.key, required this.managerProfile});

  @override
  State<ManagerEditProfileScreen> createState() =>
      _ManagerEditProfileScreenState();
}

class _ManagerEditProfileScreenState extends State<ManagerEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    // Prefer nested user object fields if backend returns { user: { ... } }
    final userMap =
        (widget.managerProfile['user'] is Map)
            ? (widget.managerProfile['user'] as Map<String, dynamic>)
            : null;
    _nameController = TextEditingController(
      text:
          userMap != null
              ? (userMap['name'] ??
                      '${userMap['firstName'] ?? ''} ${userMap['lastName'] ?? ''}')
                  .toString()
                  .trim()
              : (widget.managerProfile['name'] ?? ''),
    );
    _emailController = TextEditingController(
      text:
          userMap != null
              ? (userMap['email'] ?? '')
              : (widget.managerProfile['email'] ?? ''),
    );
    _phoneController = TextEditingController(
      text:
          userMap != null
              ? (userMap['phone'] ?? '')
              : (widget.managerProfile['phone'] ?? ''),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      final updated = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
      };
      await ManagerServices.updateManagerProfile(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated')));
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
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
          fallbackRoute: Routes.managerDashboard,
          color: Colors.white,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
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

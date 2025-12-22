import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/widgets/delete_confirmation_dialog.dart';
import 'package:optiflow/screens/manager/manager_edit_profile_screen.dart';

class ManagerProfileDialog extends StatelessWidget {
  final String name;
  final Map<String, dynamic>? profile;
  final Future<void> Function()? onProfileUpdated;

  const ManagerProfileDialog({
    super.key,
    required this.name,
    this.profile,
    this.onProfileUpdated,
  });

  String _getInitials(String name) {
    return name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0] : '')
        .join()
        .toUpperCase();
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

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => DeleteConfirmationDialog(
            title: 'Delete Manager Account',
            content:
                'Are you sure you want to delete your account?\n\n'
                'This action cannot be undone and you will lose access to all manager features.',
            onConfirm: () async {
              try {
                await ManagerServices.deleteOwnManagerAccount();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Manager account deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
                NavigationHelper.goToLogin(context);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Failed to delete manager account: ${e.toString()}',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(24),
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

            // Full Name with delete option
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0066CC),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Role/Title
            Text(
              'Manager',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            // Profile Options
            _ProfileOption(
              icon: Icons.person_outline,
              title: 'View Profile',
              onTap: () {
                Navigator.pop(context);
                _showProfileDetails(context);
              },
            ),
            _ProfileOption(
              icon: Icons.edit_outlined,
              title: 'Customize Profile',
              onTap: () => _customizeProfile(context),
            ),
            _ProfileOption(
              icon: Icons.assignment_outlined,
              title: 'My Tasks',
              onTap: () {
                Navigator.pop(context);
                NavigationHelper.pushToMyTasks(context);
              },
            ),
            _ProfileOption(
              icon: Icons.delete_forever,
              title: 'Delete Account',
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmation(context);
              },
            ),

            const SizedBox(height: 16),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _showLogoutDialog(context),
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
    );
  }

  void _showProfileDetails(BuildContext context) {
    final prof = profile;
    final userMap =
        (prof != null && prof['user'] is Map)
            ? prof['user'] as Map<String, dynamic>
            : null;
    final displayName = prof?['name'] ?? userMap?['name'] ?? name;
    final userId = prof?['id'] ?? userMap?['id'] ?? 'N/A';

    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Manager Profile'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('User ID: $userId'),
                  const SizedBox(height: 8),
                  Text('Name: $displayName'),
                  const SizedBox(height: 8),
                  Text(
                    'Email: ${prof?['email'] ?? userMap?['email'] ?? 'N/A'}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Phone: ${prof?['phone'] ?? userMap?['phone'] ?? 'N/A'}',
                  ),
                  const SizedBox(height: 8),
                  const Text('Role: Manager'),
                  const SizedBox(height: 8),
                  if ((prof?['notes'] ?? '') != '')
                    Text('Notes: ${prof!['notes']}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Future<void> _customizeProfile(BuildContext context) async {
    Navigator.pop(context);
    // Open the manager edit screen and refresh on success
    final res = await Navigator.push<bool?>(
      context,
      MaterialPageRoute(
        builder: (c) => ManagerEditProfileScreen(managerProfile: profile ?? {}),
      ),
    );
    if (res == true && onProfileUpdated != null) {
      await onProfileUpdated!();
    }
  }
}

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

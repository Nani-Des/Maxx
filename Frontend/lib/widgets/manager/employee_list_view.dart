import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/widgets/delete_confirmation_dialog.dart';

/// Simple reusable employee list view.
/// Expects a list of maps with at least `id`, `name`, `email`, and `employeeProfile`.
class EmployeeListView extends StatefulWidget {
  final List<Map<String, dynamic>> employees;
  final bool loading;
  final VoidCallback? onRefreshNeeded;

  const EmployeeListView({
    super.key,
    required this.employees,
    this.loading = false,
    this.onRefreshNeeded, // Allows to be able to refresh
  });

  @override
  State<EmployeeListView> createState() => _EmployeeListViewState();
}

class _EmployeeListViewState extends State<EmployeeListView> {
  Future<void> _deleteEmployee(Map<String, dynamic> employee) async {
    try {
      await ManagerServices.deleteEmployee(employee['id'].toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${employee['name']} has been deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      widget.onRefreshNeeded
          ?.call(); // Refresh the list after successful deletion
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete employee: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(Map<String, dynamic> employee) {
    final profile =
        employee['employeeProfile'] is Map
            ? employee['employeeProfile'] as Map<String, dynamic>
            : null;

    showDialog(
      context: context,
      builder:
          (context) => DeleteConfirmationDialog(
            title: 'Delete Employee',
            content:
                'Are you sure you want to delete ${employee['name']} (${employee['email']})?\n\n'
                'Department: ${profile?['department'] ?? 'N/A'}\n'
                'Employee ID: ${employee['id']}',
            onConfirm: () => _deleteEmployee(employee),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) return const Center(child: CircularProgressIndicator());
    if (widget.employees.isEmpty) {
      return const Center(child: Text('No employees found'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: widget.employees.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final e = widget.employees[i];
        final profile =
            e['employeeProfile'] is Map
                ? e['employeeProfile'] as Map<String, dynamic>
                : null;
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(e['name'] ?? 'Unknown'),
          subtitle: Text(
            // Show email and department (if available) on one line for quick glance
            '${e['email'] ?? ''}${profile != null && (profile['department'] ?? '').toString().isNotEmpty ? ' • ${profile['department']}' : ''}',
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e['role'] ?? ''),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _showDeleteConfirmation(e),
              ),
            ],
          ),
          onTap: () {
            showDialog(
              context: context,
              builder:
                  (ctx) => AlertDialog(
                    title: Text(e['name'] ?? 'Employee'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Email: ${e['email'] ?? 'N/A'}'),
                        const SizedBox(height: 8),
                        Text('Role: ${e['role'] ?? 'N/A'}'),
                        if (profile != null) ...[
                          const SizedBox(height: 8),
                          Text('Department: ${profile['department'] ?? 'N/A'}'),
                          const SizedBox(height: 8),
                          Text('Phone: ${profile['phone'] ?? 'N/A'}'),
                        ],
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Close'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showDeleteConfirmation(e);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
            );
          },
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/widgets/delete_confirmation_dialog.dart';

/// Simple reusable customer list view.
/// Expects a list of maps with at least `id`, `name`, `email`, and optionally `customerProfile`.
class CustomerListView extends StatefulWidget {
  final List<Map<String, dynamic>> customers;
  final bool loading;
  final VoidCallback? onRefreshNeeded;

  const CustomerListView({
    super.key, 
    required this.customers, 
    this.loading = false,
    this.onRefreshNeeded,
  });

  @override
  State<CustomerListView> createState() => _CustomerListViewState();
}

class _CustomerListViewState extends State<CustomerListView> {
  Future<void> _deleteCustomer(Map<String, dynamic> customer) async {
    try {
      await ManagerServices.deleteCustomer(customer['id'].toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${customer['name']} has been deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      widget.onRefreshNeeded?.call(); // Refresh the list after successful deletion
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete customer: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(Map<String, dynamic> customer) {
    final profile = customer['customerProfile'] is Map ? customer['customerProfile'] as Map<String, dynamic> : null;

    showDialog(
      context: context,
      builder: (context) => DeleteConfirmationDialog(
        title: 'Delete Customer',
        content: 'Are you sure you want to delete ${customer['name']} (${customer['email']})?\n\n'
            'Customer ID: ${customer['id']}\n'
            'Phone: ${profile?['phone'] ?? 'N/A'}\n'
            'Address: ${profile?['address'] ?? 'N/A'}',
        onConfirm: () => _deleteCustomer(customer),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) return const Center(child: CircularProgressIndicator());
    if (widget.customers.isEmpty) return const Center(child: Text('No customers found'));

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: widget.customers.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final c = widget.customers[i];
        final profile = c['customerProfile'] is Map ? c['customerProfile'] as Map<String, dynamic> : null;
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(c['name'] ?? 'Unknown'),
          subtitle: Text(c['email'] ?? ''),
          trailing: IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _showDeleteConfirmation(c),
          ),
          onTap: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(c['name'] ?? 'Customer'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Email: ${c['email'] ?? 'N/A'}'),
                    const SizedBox(height: 8),
                    if (profile != null) ...[
                      Text('Phone: ${profile['phone'] ?? 'N/A'}'),
                      const SizedBox(height: 8),
                      Text('Address: ${profile['address'] ?? 'N/A'}'),
                    ],
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showDeleteConfirmation(c);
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

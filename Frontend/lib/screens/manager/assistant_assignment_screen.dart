import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/services/driver_services.dart';
import 'package:optiflow/widgets/app_back_button.dart';

// Local helpers to derive and render report approval status
String _deriveStatusFrom(Map? m) {
  if (m == null) return 'PENDING';
  try {
    final approved = m['approved'];
    if (approved == null) return 'PENDING';
    if (approved is bool) return approved ? 'APPROVED' : 'REJECTED';
    if (m['status'] != null) return m['status'].toString().toUpperCase();
  } catch (_) {}
  return 'PENDING';
}

Widget _statusChip(String status) {
  Color color;
  switch (status) {
    case 'APPROVED':
      color = Colors.green;
      break;
    case 'REJECTED':
      color = Colors.red;
      break;
    default:
      color = Colors.orange;
  }
  return Chip(
    label: Text(status),
    backgroundColor: color.withAlpha((0.12 * 255).round()),
    labelStyle: TextStyle(color: color),
  );
}

class AssistantAssignmentScreen extends StatefulWidget {
  final Map<String, dynamic> report;

  const AssistantAssignmentScreen({super.key, required this.report});

  @override
  State<AssistantAssignmentScreen> createState() =>
      _AssistantAssignmentScreenState();
}

class _AssistantAssignmentScreenState extends State<AssistantAssignmentScreen> {
  bool _loadingAssistants = false;
  bool _loadingAssigned = false;
  bool _assigning = false;

  List<Map<String, dynamic>> _assistants = [];
  List<Map<String, dynamic>> _assignedAssistants = [];
  Map<String, dynamic>? _selectedAssistant;

  @override
  void initState() {
    super.initState();
    _loadAssistants();
    _loadAssignedAssistants();
  }

  Future<void> _loadAssistants() async {
    setState(() => _loadingAssistants = true);
    try {
      final assistants = await ManagerServices.getAllAssistants();
      if (mounted) setState(() => _assistants = assistants);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load assistants: $e')));
    } finally {
      if (mounted) {
        setState(() => _loadingAssistants = false);
      }
    }
  }

  Future<void> _loadAssignedAssistants() async {
    setState(() => _loadingAssigned = true);
    try {
      final assigned = await ManagerServices.getReportAssistants(
        widget.report['id'],
      );
      if (mounted) setState(() => _assignedAssistants = assigned);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load assigned assistants: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingAssigned = false);
      }
    }
  }

  Future<void> _removeAssignedAssistant(int assistantId) async {
    // Prevent removing if report already approved
    if (widget.report['approved'] == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot remove assistants from an approved report'),
          ),
        );
      }
      return;
    }

    setState(() => _assigning = true);
    try {
      // Prepare new list of assistant ids after removal
      final remaining =
          _assignedAssistants
              .map((a) => a['assistant'] != null ? a['assistant']['id'] : null)
              .where((id) => id != null && id is int && id != assistantId)
              .cast<int>()
              .toList();

      await ManagerServices.updateReportAssistants(
        reportId: widget.report['id'].toString(),
        assistantIds: remaining,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Assistant removed successfully')),
      );

      await _loadAssignedAssistants();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to remove assistant: $e')));
    } finally {
      if (mounted) setState(() => _assigning = false);
    }
  }

  Future<void> _assignAssistant() async {
    if (_selectedAssistant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an assistant')),
      );
      return;
    }

    // Refresh assigned assistants to minimize race conditions
    await _loadAssignedAssistants();

    // Enforce maximum of 2 assistants per report on the client
    if (_assignedAssistants.length >= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot assign more than 2 assistants to this report'),
        ),
      );
      return;
    }

    setState(() => _assigning = true);
    try {
      await ManagerServices.assignAssistantToReport(
        driverReportId: widget.report['id'].toString(),
        assistantId:
            (_selectedAssistant!['id'] is int)
                ? _selectedAssistant!['id'] as int
                : int.parse(_selectedAssistant!['id'].toString()),
      );

      if (!mounted) return;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Assistant assigned successfully')),
        );
      }

      // Refresh the assigned assistants list
      await _loadAssignedAssistants();

      // Clear selection
      if (mounted) setState(() => _selectedAssistant = null);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to assign assistant: $e')));
    } finally {
      if (mounted) {
        setState(() => _assigning = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign Assistant'),
        backgroundColor: const Color(0xFF0066CC),
        foregroundColor: Colors.white,
        leading: AppBackButton(color: Colors.black),
        actions: [
          IconButton(
            tooltip: 'Reject Report',
            icon: const Icon(Icons.cancel, color: Colors.white),
            onPressed: () async {
              // Prompt for reject reason
              final reason = await showDialog<String>(
                context: context,
                builder: (ctx) {
                  String input = '';
                  return AlertDialog(
                    title: const Text('Reject Report'),
                    content: TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Reason (required)',
                      ),
                      onChanged: (v) => input = v,
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          if (input.trim().isEmpty) return;
                          Navigator.of(ctx).pop(input.trim());
                        },
                        child: const Text('Reject'),
                      ),
                    ],
                  );
                },
              );

              if (reason == null || reason.trim().isEmpty) return;

              try {
                await DriverServices.rejectReport(
                  widget.report['id'].toString(),
                  reason,
                );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Report rejected')),
                );
                Navigator.of(context).pop();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Failed to reject: $e')));
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Report Information
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Driver Report Details',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0066CC),
                            ),
                          ),
                        ),
                        _statusChip(_deriveStatusFrom(widget.report)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      'Driver',
                      widget.report['driver']?['name'] ?? 'N/A',
                    ),
                    _buildInfoRow(
                      'Date',
                      _formatDate(widget.report['reportDate']),
                    ),
                    _buildInfoRow(
                      'Quantity Sold',
                      '${widget.report['quantitySold'] ?? 0} bags',
                    ),
                    _buildInfoRow(
                      'Amount Sold',
                      'GH₵${widget.report['amountSold']?.toStringAsFixed(2) ?? '0.00'}',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Assistant Selection
            const Text(
              'Select Assistant',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
            ),
            const SizedBox(height: 12),

            if (_loadingAssistants)
              const Center(child: CircularProgressIndicator())
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DropdownButtonFormField<Map<String, dynamic>>(
                        initialValue: _selectedAssistant,
                        isDense: true,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Choose Assistant',
                          border: OutlineInputBorder(),
                        ),
                        items:
                            _assistants.map((assistant) {
                              final user = assistant['user'] ?? {};
                              return DropdownMenuItem<Map<String, dynamic>>(
                                value: assistant,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${user['name'] ?? 'Unknown'} • ${user['email'] ?? ''}',
                                        style: const TextStyle(fontSize: 14),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      assistant['department'] ?? '',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                        onChanged:
                            (_assigning || _assignedAssistants.length >= 2)
                                ? null
                                : (value) {
                                  setState(() => _selectedAssistant = value);
                                },
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              (_assigning || _assignedAssistants.length >= 2)
                                  ? null
                                  : _assignAssistant,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0066CC),
                            foregroundColor: Colors.white,
                          ),
                          child:
                              _assigning
                                  ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                  : const Text('Assign Assistant'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_assignedAssistants.length >= 2)
                        const Text(
                          'Maximum of 2 assistants already assigned to this report',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // Currently Assigned Assistants
            const Text(
              'Currently Assigned Assistants',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
            ),
            const SizedBox(height: 12),

            if (_loadingAssigned)
              const Center(child: CircularProgressIndicator())
            else if (_assignedAssistants.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No assistants assigned to this report'),
                ),
              )
            else
              SizedBox(
                height: 200, // Fixed height for the list
                child: ListView.builder(
                  itemCount: _assignedAssistants.length,
                  itemBuilder: (context, index) {
                    final assignment = _assignedAssistants[index];
                    final assistant = assignment['assistant'];
                    final user = assistant['user'];

                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.person,
                          color: Color(0xFF0066CC),
                        ),
                        title: Text(user['name'] ?? 'Unknown'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user['email'] ?? ''),
                            Text(assistant['department'] ?? ''),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green),
                            const SizedBox(width: 8),
                            if (widget.report['approved'] != true)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.redAccent,
                                ),
                                tooltip: 'Remove assistant',
                                onPressed:
                                    _assigning
                                        ? null
                                        : () async {
                                          final confirm = await showDialog<
                                            bool
                                          >(
                                            context: context,
                                            builder:
                                                (ctx) => AlertDialog(
                                                  title: const Text(
                                                    'Remove assistant?',
                                                  ),
                                                  content: const Text(
                                                    'Are you sure you want to remove this assistant from the report?',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            ctx,
                                                            false,
                                                          ),
                                                      child: const Text(
                                                        'Cancel',
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            ctx,
                                                            true,
                                                          ),
                                                      child: const Text(
                                                        'Remove',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (confirm == true) {
                                            final id =
                                                assistant['id'] ??
                                                assistant['assistantId'] ??
                                                assistant['assistant']?['id'];
                                            if (id != null) {
                                              await _removeAssignedAssistant(
                                                id is int
                                                    ? id
                                                    : int.parse(id.toString()),
                                              );
                                            }
                                          }
                                        },
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(date.toString());
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } catch (e) {
      return date.toString();
    }
  }
}

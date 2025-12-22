import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/screens/manager/assistant_assignment_screen.dart';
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
    label: Text(status, style: TextStyle(fontSize: 12)),
    backgroundColor: color.withAlpha((0.12 * 255).round()),
    labelStyle: TextStyle(color: color, fontSize: 12),
  );
}

class ManagerTasksScreen extends StatefulWidget {
  const ManagerTasksScreen({super.key});

  @override
  State<ManagerTasksScreen> createState() => _ManagerTasksScreenState();
}

class _ManagerTasksScreenState extends State<ManagerTasksScreen> {
  bool _loadingReports = false;
  List<Map<String, dynamic>> _reports = [];

  @override
  void initState() {
    super.initState();
    _loadDriverReports();
  }

  Future<void> _loadDriverReports() async {
    setState(() => _loadingReports = true);
    try {
      final response = await ManagerServices.getDriverReports(take: 100);
      List<Map<String, dynamic>> reports = [];

      final reportsData = response['reports'];
      if (reportsData is List) {
        reports = List<Map<String, dynamic>>.from(reportsData);
      }

      // Sort by reportDate descending
      reports.sort((a, b) {
        final aDate =
            DateTime.tryParse(a['reportDate']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bDate =
            DateTime.tryParse(b['reportDate']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

      setState(() => _reports = reports);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load driver reports: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loadingReports = false);
      }
    }
  }

  void _navigateToAssistantAssignment(Map<String, dynamic> report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssistantAssignmentScreen(report: report),
      ),
    ).then((_) {
      // Refresh reports when returning from assignment screen
      _loadDriverReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manager Tasks'),
        backgroundColor: const Color(0xFF0066CC),
        foregroundColor: Colors.white,
        leading: AppBackButton(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Driver Reports - Assign Assistants',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0066CC),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select a driver report to assign assistants',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 20),

            if (_loadingReports)
              const Center(child: CircularProgressIndicator())
            else if (_reports.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No driver reports found',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _reports.length,
                  itemBuilder: (context, index) {
                    final report = _reports[index];
                    final driver = report['driver'];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(
                          Icons.assignment,
                          color: Color(0xFF0066CC),
                          size: 32,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                driver?['name'] ?? 'Unknown Driver',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _statusChip(_deriveStatusFrom(report)),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text('Date: ${_formatDate(report['reportDate'])}'),
                            Text(
                              'Quantity Sold: ${report['quantitySold'] ?? 0} bags',
                            ),
                            Text(
                              'Amount: GH₵${report['amountSold']?.toStringAsFixed(2) ?? '0.00'}',
                            ),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.arrow_forward_ios,
                              color: Color(0xFF0066CC),
                              size: 16,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Assign',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                        onTap: () => _navigateToAssistantAssignment(report),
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

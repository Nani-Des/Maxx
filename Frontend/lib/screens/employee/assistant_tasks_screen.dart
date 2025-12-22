import 'package:flutter/material.dart';
import 'package:optiflow/services/assistant_service.dart';
import 'package:intl/intl.dart';
import 'package:optiflow/widgets/app_back_button.dart';

class AssistantTasksScreen extends StatefulWidget {
  const AssistantTasksScreen({super.key});

  @override
  State<AssistantTasksScreen> createState() => _AssistantTasksScreenState();
}

class _AssistantTasksScreenState extends State<AssistantTasksScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _reports = [];
  // Pagination
  int currentPage = 1;
  final int pageSize = 15;

  final DateFormat _fmt = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final reports = await AssistantService.getMyAssignedReports();
      // sort by reportDate descending (most recent first)
      reports.sort((a, b) {
        final da =
            a['reportDate'] != null
                ? DateTime.tryParse(a['reportDate'].toString())
                : null;
        final db =
            b['reportDate'] != null
                ? DateTime.tryParse(b['reportDate'].toString())
                : null;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
      if (!mounted) {
        _loading = false;
        return;
      }
      setState(() {
        currentPage = 1; // reset to first page after reload
        _reports = reports;
      });
    } catch (e) {
      if (!mounted) {
        _loading = false;
        return;
      }
      setState(() => _error = e.toString());
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  Widget _statusChip(dynamic approved) {
    if (approved == null) {
      return const Chip(label: Text('Pending'), backgroundColor: Colors.orange);
    }
    if (approved == true) {
      return const Chip(label: Text('Approved'), backgroundColor: Colors.green);
    }
    return const Chip(label: Text('Rejected'), backgroundColor: Colors.red);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        backgroundColor: const Color(0xFF0066CC),
        leading: AppBackButton(color: Colors.black),
        actions: [
          IconButton(
            onPressed: _loading ? null : () => _load(),
            icon: const Icon(Icons.refresh),
            color: Colors.white,
            tooltip: 'Reload',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child:
            _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text('Error: $_error'))
                : _reports.isEmpty
                ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.task_alt, size: 48),
                      SizedBox(height: 8),
                      Text('No assigned tasks'),
                    ],
                  ),
                )
                : ListView.separated(
                  itemCount: _reports.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final r = _reports[i];
                    final driver = r['driver'] as Map<String, dynamic>?;
                    final approved = r['approved'];
                    final reportDate =
                        r['reportDate'] != null
                            ? DateTime.tryParse(r['reportDate'].toString())
                            : null;

                    return ListTile(
                      title: Text(
                        driver != null
                            ? (driver['name'] ?? 'Driver')
                            : 'Driver',
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (reportDate != null)
                            Text('Date: ${_fmt.format(reportDate)}'),
                          if (r['quantitySold'] != null)
                            Text('Qty sold: ${r['quantitySold']}'),
                          if (r['amountSold'] != null)
                            Text('Amount sold: GHS${r['amountSold']}'),
                        ],
                      ),
                      trailing: _statusChip(approved),
                      onTap: () {
                        // Show detail dialog for the driver assistant
                        showDialog(
                          context: context,
                          builder:
                              (_) => AlertDialog(
                                title: Text(
                                  driver != null
                                      ? (driver['name'] ?? 'Driver')
                                      : 'Report',
                                ),
                                content: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (r['reportId'] != null)
                                        Text('Report ID: ${r['reportId']}'),
                                      if (reportDate != null)
                                        Text(
                                          'Date: ${_fmt.format(reportDate)}',
                                        ),
                                      // If the report is already approved, show minimal monetary/loads view
                                      if (approved == true) ...[
                                        if (r['reportId'] != null)
                                          Text('Report ID: ${r['reportId']}'),
                                        if (reportDate != null)
                                          Text(
                                            'Date: ${_fmt.format(reportDate)}',
                                          ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Price per Bag: GHS${(r['pricePerBag'] is num) ? (r['pricePerBag'] as num).toStringAsFixed(2) : (r['pricePerBag']?.toString() ?? 'N/A')}',
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Number of Loads: ${(r['loads'] as List<dynamic>?)?.length ?? 0}',
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Total Debt Amount: GHS${(r['debtAmount'] is num) ? (r['debtAmount'] as num).toStringAsFixed(2) : (r['debtAmount']?.toString() ?? 'N/A')}',
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Total Debt Paid: GHS${(r['oldDebtPaid'] is num) ? (r['oldDebtPaid'] as num).toStringAsFixed(2) : (r['oldDebtPaid']?.toString() ?? 'N/A')}',
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          'Qty sold: ${r['quantitySold'] ?? 'N/A'}',
                                        ),
                                        Text(
                                          'Amount sold: GHS${r['amountSold'] ?? 'N/A'}',
                                        ),
                                        const SizedBox(height: 8),
                                        // Loads list
                                        if ((r['loads'] as List?)?.isNotEmpty ??
                                            false) ...[
                                          const Text('Loads:'),
                                          const SizedBox(height: 6),
                                          ...((r['loads'] as List).map((l) {
                                            final lt =
                                                l['loadTime'] != null
                                                    ? DateTime.tryParse(
                                                      l['loadTime'].toString(),
                                                    )
                                                    : null;
                                            return Text(
                                              '- ${l['quantity'] ?? 'N/A'} bags${lt != null ? ' @ ${_fmt.format(lt)}' : ''}',
                                            );
                                          }).toList()),
                                          const SizedBox(height: 8),
                                        ],

                                        // Additional fields
                                        if (r['giftQty'] != null)
                                          Text('Gift qty: ${r['giftQty']}'),
                                        if (r['returnedQty'] != null)
                                          Text(
                                            'Returned qty: ${r['returnedQty']}',
                                          ),
                                        if (r['wasteQty'] != null)
                                          Text('Waste qty: ${r['wasteQty']}'),
                                        // show monetary debt amount if present
                                        if (r['debtAmount'] != null)
                                          Text(
                                            'New debt Amount: GHS${(r['debtAmount'] is num) ? (r['debtAmount'] as num).toStringAsFixed(2) : (r['debtAmount']?.toString() ?? 'N/A')}',
                                          ),
                                        if (r['debtAmount'] != null)
                                          Text(
                                            'New debt Amount: GHS${(r['debtAmount'] is num) ? (r['debtAmount'] as num).toStringAsFixed(2) : (r['debtAmount']?.toString() ?? 'N/A')}',
                                          ),
                                        if (r['oldDebtPaid'] != null)
                                          Text(
                                            'Old debt paid: GHS${(r['oldDebtPaid'] is num) ? (r['oldDebtPaid'] as num).toStringAsFixed(2) : (r['oldDebtPaid']?.toString() ?? 'N/A')}',
                                          ),
                                      ],

                                      const SizedBox(height: 8),
                                      Text(
                                        'Status: ${approved == null ? 'Pending' : (approved ? 'Approved' : 'Rejected')}',
                                      ),
                                      if (r['approvalReason'] != null) ...[
                                        const SizedBox(height: 8),
                                        Text('Reason: ${r['approvalReason']}'),
                                      ],
                                    ],
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Close'),
                                  ),
                                ],
                              ),
                        );
                      },
                    );
                  },
                ),
      ),
    );
  }
}

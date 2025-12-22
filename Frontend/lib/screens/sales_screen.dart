import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/services/driver_services.dart';
import 'package:optiflow/widgets/manager/driver_reports_list_view.dart';
import 'package:optiflow/screens/manager/assistant_assignment_screen.dart';
import 'package:optiflow/utils/download_helper.dart';

// Local helpers (copied from manager dashboard) to keep the sales screen self-contained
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

String formatHumanDate(dynamic input) {
  if (input == null) return 'N/A';
  DateTime? dt;
  if (input is DateTime) {
    dt = input;
  } else if (input is int) {
    dt = DateTime.fromMillisecondsSinceEpoch(input);
  } else if (input is String) {
    dt = DateTime.tryParse(input);
    if (dt == null) {
      final asInt = int.tryParse(input);
      if (asInt != null) dt = DateTime.fromMillisecondsSinceEpoch(asInt);
    }
  }
  if (dt == null) return input.toString();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

Widget _statusChip(String status) {
  final s = status.toUpperCase();
  Color bg;
  if (s == 'APPROVED') {
    bg = Colors.green.shade100;
  } else if (s == 'REJECTED') {
    bg = Colors.red.shade100;
  } else {
    bg = Colors.orange.shade100;
  }
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      s,
      style: const TextStyle(
        color: Colors.black87,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    ),
  );
}

class SalesScreen extends StatefulWidget {
  final ValueChanged<Map<String, dynamic>>? onShowReport;
  const SalesScreen({super.key, this.onShowReport});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _filteredReports = [];
  bool _filtersExpanded = false;

  // Filter state
  final TextEditingController _driverFilterController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  String _sortOrder = 'desc'; // 'asc' or 'desc'

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  double _computeTotalSales() {
    double total = 0.0;
    for (final r in _filteredReports) {
      final v = r['amountSold'] ?? r['amount'] ?? r['sold'] ?? 0;
      if (v == null) continue;
      try {
        if (v is num) {
          total += v.toDouble();
        } else {
          total += double.tryParse(v.toString()) ?? 0.0;
        }
      } catch (_) {}
    }
    return total;
  }

  double _computeTotalDebt() {
    double total = 0.0;
    for (final r in _filteredReports) {
      final v = r['debtAmount'] ?? r['debt'] ?? 0;
      if (v == null) continue;
      try {
        if (v is num) {
          total += v.toDouble();
        } else {
          total += double.tryParse(v.toString()) ?? 0.0;
        }
      } catch (_) {}
    }
    return total;
  }

  double _computeTotalOldDebtPaid() {
    double total = 0.0;
    for (final r in _filteredReports) {
      final v = r['oldDebtPaid'] ?? r['oldDebt'] ?? 0;
      if (v == null) continue;
      try {
        if (v is num) {
          total += v.toDouble();
        } else {
          total += double.tryParse(v.toString()) ?? 0.0;
        }
      } catch (_) {}
    }
    return total;
  }

  Future<void> _fetchReports() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final dynamic body = await ManagerServices.getDriverReports(take: 100);
      List<Map<String, dynamic>> reports = [];
      if (body != null && body['reports'] is List) {
        reports = List<Map<String, dynamic>>.from(body['reports']);
      } else if (body is List) {
        reports = List<Map<String, dynamic>>.from(body);
      }
      DateTime parsePreferCreated(Map m) {
        try {
          if (m['createdAt'] != null) {
            return DateTime.parse(m['createdAt'].toString());
          }
        } catch (_) {}
        try {
          if (m['reportDate'] != null) {
            return DateTime.parse(m['reportDate'].toString());
          }
        } catch (_) {}
        try {
          if (m['recordDate'] != null) {
            return DateTime.parse(m['recordDate'].toString());
          }
        } catch (_) {}
        return DateTime.fromMillisecondsSinceEpoch(0);
      }

      reports.sort((a, b) {
        final aDate = parsePreferCreated(a);
        final bDate = parsePreferCreated(b);
        return bDate.compareTo(aDate);
      });
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loading = false;
        _filteredReports = List<Map<String, dynamic>>.from(reports);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reports = [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales / Driver Reports'),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Filters card (collapsible to save vertical space)
            Card(
              elevation: 1,
              child: ExpansionTile(
                title: const Text(
                  'Filters',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                initiallyExpanded: _filtersExpanded,
                onExpansionChanged: (v) => setState(() => _filtersExpanded = v),
                childrenPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                children: [
                  // compact filter content
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: 6,
                      left: 4,
                      right: 4,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _driverFilterController,
                                decoration: const InputDecoration(
                                  labelText: 'Driver name',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // compact date pickers
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(100, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _startDate ?? now,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(now.year + 1),
                                    );
                                    if (picked != null) {
                                      setState(() => _startDate = picked);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.calendar_month,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _startDate == null
                                        ? 'Start'
                                        : formatHumanDate(_startDate),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(100, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _endDate ?? now,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(now.year + 1),
                                    );
                                    if (picked != null) {
                                      setState(() => _endDate = picked);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.calendar_month,
                                    size: 18,
                                  ),
                                  label: Text(
                                    _endDate == null
                                        ? 'End'
                                        : formatHumanDate(_endDate),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'Sort by sales',
                                        style: TextStyle(fontSize: 13),
                                      ),
                                      const SizedBox(width: 8),
                                      ToggleButtons(
                                        isSelected: [
                                          _sortOrder == 'desc',
                                          _sortOrder == 'asc',
                                        ],
                                        onPressed: (index) {
                                          setState(() {
                                            _sortOrder =
                                                index == 0 ? 'desc' : 'asc';
                                          });
                                        },
                                        constraints: const BoxConstraints(
                                          minWidth: 60,
                                          minHeight: 32,
                                        ),
                                        children: const [
                                          Text('Desc'),
                                          Text('Asc'),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // Totals on the left to improve layout
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Total Sales: GHS${_computeTotalSales().toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Total Debt: GHS${_computeTotalDebt().toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Total Old Debts paid: GHS${_computeTotalOldDebtPaid().toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              children: [
                                TextButton(
                                  onPressed: _clearFilters,
                                  child: const Text('Clear'),
                                ),
                                ElevatedButton(
                                  onPressed: _applyFilters,
                                  child: const Text('Apply'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // compact download buttons
            Row(
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(140, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  onPressed:
                      _loading
                          ? null
                          : () async {
                            try {
                              final bytes =
                                  await ManagerServices.downloadDriverReportsExcel(
                                    take: 100,
                                  );
                              final filename =
                                  'driver_reports_${DateTime.now().toIso8601String().split('T').first}.xlsx';
                              final savedPath = await saveBytesToTempFile(
                                bytes,
                                filename,
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Excel downloaded: $savedPath'),
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to download excel: $e'),
                                ),
                              );
                            }
                          },
                  icon: const Icon(Icons.file_download_outlined, size: 18),
                  label: const Text('Excel', style: TextStyle(fontSize: 14)),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(120, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  onPressed:
                      _loading
                          ? null
                          : () async {
                            try {
                              final bytes =
                                  await ManagerServices.downloadDriverReportsPdf(
                                    take: 100,
                                  );
                              final filename =
                                  'driver_reports_${DateTime.now().toIso8601String().split('T').first}.pdf';
                              final savedPath = await saveBytesToTempFile(
                                bytes,
                                filename,
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('PDF downloaded: $savedPath'),
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to download pdf: $e'),
                                ),
                              );
                            }
                          },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('PDF', style: TextStyle(fontSize: 14)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: DriverReportsListView(
                reports: _filteredReports,
                loading: _loading,
                onSelect: (report) {
                  final status = _deriveStatusFrom(report);
                  showDialog(
                    context: context,
                    builder: (ctx) {
                      return AlertDialog(
                        title: const Text('Driver Report'),
                        content: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [_statusChip(status)]),
                              // Backlogged indicator
                              Builder(
                                builder: (ctx) {
                                  try {
                                    final isBacklogged =
                                        report['isBacklogged'] == true;
                                    final bId = report['backlogRequestId'];
                                    if (isBacklogged) {
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.history_toggle_off,
                                                color: Colors.green,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 8),
                                              const Text(
                                                'Backlogged',
                                                style: TextStyle(
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (bId != null) ...[
                                                const SizedBox(width: 8),
                                                Text(
                                                  '(Request #${bId.toString()})',
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      );
                                    }
                                  } catch (_) {}
                                  return const SizedBox.shrink();
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Report ID: ${report['id'] ?? 'N/A'}',
                                style:
                                    Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ) ??
                                    const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Driver: ${report['driver']?['name'] ?? report['driver']?['email'] ?? 'N/A'}',
                                style:
                                    Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ) ??
                                    const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Builder(
                                builder: (c) {
                                  try {
                                    final driverMap = report['driver'];
                                    String phone = '';
                                    if (driverMap is Map) {
                                      phone =
                                          (driverMap['phone']?.toString() ??
                                              driverMap['user']?['phone']
                                                  ?.toString() ??
                                              driverMap['employeeProfile']?['phone']
                                                  ?.toString() ??
                                              '');
                                    }
                                    phone =
                                        phone.isNotEmpty
                                            ? phone
                                            : (report['driverPhone']
                                                    ?.toString() ??
                                                report['phone']?.toString() ??
                                                '');
                                    return Text(
                                      'Driver Phone: ${phone.isNotEmpty ? phone : 'N/A'}',
                                    );
                                  } catch (_) {
                                    return const Text('Driver Phone: N/A');
                                  }
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Date: ${formatHumanDate(report['reportDate'])}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Quantity Sold: ${report['quantitySold'] ?? 'N/A'}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Gift Quantity: ${report['giftQty'] ?? 'N/A'}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Returned Quantity: ${report['returnedQty'] ?? 'N/A'}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Waste Quantity: ${report['wasteQty'] ?? 'N/A'}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Price Per Bag: GHS${(report['pricePerBag'] is num) ? (report['pricePerBag'] as num).toStringAsFixed(2) : (report['pricePerBag']?.toString() ?? 'N/A')}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Amount Sold: GHS${(report['amountSold'] is num) ? (report['amountSold'] as num).toStringAsFixed(2) : (report['amountSold']?.toString() ?? 'N/A')}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Received Amount: GHS${(report['receivedAmount'] is num) ? (report['receivedAmount'] as num).toStringAsFixed(2) : (report['receivedAmount']?.toString() ?? 'N/A')}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Debt Amount: GHS${(report['debtAmount'] is num) ? (report['debtAmount'] as num).toStringAsFixed(2) : (report['debtAmount']?.toString() ?? 'N/A')}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Old Debts Paid: GHS${(report['oldDebtPaid'] is num) ? (report['oldDebtPaid'] as num).toStringAsFixed(2) : (report['oldDebtPaid']?.toString() ?? 'N/A')}',
                              ),

                              // Loads section
                              const SizedBox(height: 12),
                              Builder(
                                builder: (c) {
                                  try {
                                    final List<dynamic> loads =
                                        (report['loads'] is List)
                                            ? List<dynamic>.from(
                                              report['loads'] as List,
                                            )
                                            : <dynamic>[];
                                    if (loads.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Loads:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        ...loads.map((l) {
                                          final qty =
                                              l['quantity']?.toString() ?? '';
                                          final isFirst =
                                              (l['isFirstLoad'] == true) ||
                                              (l['isFirstLoad']?.toString() ==
                                                  'true');
                                          return Text(
                                            '- $qty bags${isFirst ? ' (first load)' : ''}',
                                          );
                                        }),
                                      ],
                                    );
                                  } catch (_) {
                                    return const SizedBox.shrink();
                                  }
                                },
                              ),

                              // Assistants section
                              const SizedBox(height: 12),
                              Builder(
                                builder: (c) {
                                  try {
                                    final List<dynamic> assts =
                                        (report['assistants'] is List)
                                            ? List<dynamic>.from(
                                              report['assistants'] as List,
                                            )
                                            : <dynamic>[];
                                    if (assts.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Assistants:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        ...assts.map((a) {
                                          final assistant = a['assistant'] ?? a;
                                          final name =
                                              assistant?['user']?['name'] ??
                                              assistant?['user']?['email'] ??
                                              'N/A';
                                          final email =
                                              assistant?['user']?['email'] ??
                                              '';
                                          final phone =
                                              assistant?['phone'] ?? '';
                                          final dept =
                                              assistant?['department'] ?? '';
                                          return Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text('- $name'),
                                              if (email.isNotEmpty ||
                                                  phone.isNotEmpty ||
                                                  dept.isNotEmpty)
                                                Text(
                                                  '${email.isNotEmpty ? email : ''}${(email.isNotEmpty && phone.isNotEmpty) ? ' • ' : ''}${phone.isNotEmpty ? phone : ''}${(dept.isNotEmpty && (email.isNotEmpty || phone.isNotEmpty)) ? ' • ' : ''}${dept.isNotEmpty ? dept : ''}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                              const SizedBox(height: 6),
                                            ],
                                          );
                                        }),
                                      ],
                                    );
                                  } catch (_) {
                                    return const SizedBox.shrink();
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                          if (status != 'APPROVED')
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder:
                                        (navCtx) => AssistantAssignmentScreen(
                                          report: report,
                                        ),
                                  ),
                                );
                              },
                              child: const Text('Assign Assistant'),
                            ),
                          TextButton(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              final reason = await showDialog<String>(
                                context: context,
                                builder: (dCtx) {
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
                                        onPressed:
                                            () => Navigator.of(dCtx).pop(),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () {
                                          if (input.trim().isEmpty) return;
                                          Navigator.of(dCtx).pop(input.trim());
                                        },
                                        child: const Text('Reject'),
                                      ),
                                    ],
                                  );
                                },
                              );

                              if (reason == null || reason.trim().isEmpty) {
                                return;
                              }

                              try {
                                await DriverServices.rejectReport(
                                  report['id'].toString(),
                                  reason,
                                );
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Report rejected'),
                                  ),
                                );
                                _fetchReports();
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to reject: $e'),
                                  ),
                                );
                              }
                            },
                            child: const Text(
                              'Reject',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _applyFilters() {
    final nameFilter = _driverFilterController.text.trim().toLowerCase();

    List<Map<String, dynamic>> result = [];
    for (final r in _reports) {
      // driver name
      String driverName = '';
      try {
        if (r['driver'] is Map) {
          driverName =
              (r['driver']['name'] ?? r['driver']['email'] ?? '').toString();
        } else {
          driverName = (r['driver']?.toString() ?? '');
        }
      } catch (_) {
        driverName = '';
      }
      final driverNameLower = driverName.toLowerCase();

      if (nameFilter.isNotEmpty && !driverNameLower.contains(nameFilter)) {
        continue;
      }

      // date
      if (_startDate != null || _endDate != null) {
        DateTime dt = DateTime.fromMillisecondsSinceEpoch(0);
        try {
          if (r['reportDate'] != null) {
            dt = DateTime.parse(r['reportDate'].toString());
          }
        } catch (_) {}
        if (_startDate != null &&
            dt.isBefore(
              DateTime(_startDate!.year, _startDate!.month, _startDate!.day),
            )) {
          continue;
        }
        if (_endDate != null &&
            dt.isAfter(
              DateTime(_endDate!.year, _endDate!.month, _endDate!.day)
                  .add(const Duration(days: 1))
                  .subtract(const Duration(seconds: 1)),
            )) {
          continue;
        }
      }

      result.add(r);
    }

    result.sort((a, b) {
      double aVal = 0;
      double bVal = 0;
      try {
        final av = a['amountSold'];
        if (av is num) {
          aVal = av.toDouble();
        } else if (av is String) {
          aVal = double.tryParse(av) ?? 0;
        }
      } catch (_) {}
      try {
        final bv = b['amountSold'];
        if (bv is num) {
          bVal = bv.toDouble();
        } else if (bv is String) {
          bVal = double.tryParse(bv) ?? 0;
        }
      } catch (_) {}
      if (_sortOrder == 'asc') return aVal.compareTo(bVal);
      return bVal.compareTo(aVal);
    });

    setState(() {
      _filteredReports = result;
    });
  }

  void _clearFilters() {
    _driverFilterController.clear();
    _startDate = null;
    _endDate = null;
    _sortOrder = 'desc';
    setState(() {
      _filteredReports = List<Map<String, dynamic>>.from(_reports);
    });
  }
}

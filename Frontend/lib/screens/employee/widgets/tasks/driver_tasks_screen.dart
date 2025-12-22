import 'package:flutter/material.dart';
import 'package:optiflow/services/driver_services.dart';

class DriverTasksScreen extends StatelessWidget {
  const DriverTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DriverTasksBody();
  }
}

class DriverTasksBody extends StatefulWidget {
  const DriverTasksBody({super.key});

  @override
  State<DriverTasksBody> createState() => _DriverTasksBodyState();
}

class _DriverTasksBodyState extends State<DriverTasksBody> {
  final List<Map<String, dynamic>> _items = [];
  int _page = 1;
  final int _limit = 12;
  int _total = 0;
  bool _loading = false;
  bool _hasMore = true;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _loadPage();
  }

  Future<void> _loadPage({bool refresh = false}) async {
    if (_loading) return;
    setState(() => _loading = true);

    final nextPage = refresh ? 1 : _page;
    try {
      // If date filters are active, fetch a large page so we can filter client-side
      if (_startDate != null || _endDate != null) {
        final res = await DriverServices.fetchReports(page: 1, limit: 10000);
        final allItems = (res['items'] as List).cast<Map<String, dynamic>>();
        // client-side parse
        DateTime? parseDate(dynamic v) {
          if (v == null) return null;
          if (v is DateTime) return v;
          try {
            return DateTime.parse(v.toString());
          } catch (_) {
            return null;
          }
        }

        final start =
            _startDate != null
                ? DateTime(_startDate!.year, _startDate!.month, _startDate!.day)
                : null;
        final end =
            _endDate != null
                ? DateTime(
                  _endDate!.year,
                  _endDate!.month,
                  _endDate!.day,
                  23,
                  59,
                  59,
                )
                : null;
        final filtered =
            allItems.where((it) {
              final raw = it['reportDate'] ?? it['date'] ?? it['createdAt'];
              final dt = parseDate(raw);
              if (dt == null) return false;
              if (start != null && dt.isBefore(start)) return false;
              if (end != null && dt.isAfter(end)) return false;
              return true;
            }).toList();

        setState(() {
          _items.clear();
          _items.addAll(filtered);
          _page = 1;
          _total = filtered.length;
          _hasMore = false;
        });
      } else {
        final res = await DriverServices.fetchReports(
          page: nextPage,
          limit: _limit,
        );
        final items = (res['items'] as List).cast<Map<String, dynamic>>();
        final total = res['total'] as int? ?? 0;

        setState(() {
          if (refresh) {
            _items.clear();
            _page = 2;
          } else {
            _page = nextPage + 1;
          }
          _items.addAll(items);
          _total = total;
          _hasMore = _items.length < _total;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load reports: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime(now.year, now.month, 1),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
      await _loadPage(refresh: true);
    }
  }

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
      await _loadPage(refresh: true);
    }
  }

  int _computeTotalSold() {
    int total = 0;
    for (final it in _items) {
      final q = it['quantitySold'] ?? it['quantity'] ?? it['sold'] ?? 0;
      if (q == null) continue;
      try {
        if (q is int) {
          total += q;
        } else if (q is double) {
          total += q.toInt();
        } else {
          total += int.tryParse(q.toString()) ?? 0;
        }
      } catch (_) {}
    }
    return total;
  }

  double _computeTotalDebt() {
    double total = 0.0;
    for (final it in _items) {
      final v = it['debtAmount'] ?? it['debt'] ?? 0;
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
    for (final it in _items) {
      final v = it['oldDebtPaid'] ?? it['oldDebt'] ?? 0;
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

  String _formatDate(dynamic d) {
    if (d == null) return 'N/A';
    DateTime dt;
    if (d is DateTime) {
      dt = d;
    } else {
      try {
        dt = DateTime.parse(d.toString());
      } catch (_) {
        return d.toString();
      }
    }

    final local = dt.toLocal();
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
    final month = months[local.month - 1];
    final day = local.day;
    final year = local.year;
    var hour = local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final ampm = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12 == 0 ? 12 : hour % 12;
    return '$month $day, $year • $hour:$minute $ampm';
  }

  Widget _buildItem(Map<String, dynamic> it) {
    final dateRaw = it['reportDate'] ?? it['date'] ?? it['createdAt'];
    final dateStr = _formatDate(dateRaw);
    final qty = it['quantitySold'] ?? it['quantity'] ?? it['sold'] ?? 0;
    // Determine status
    final approved = it['approved'];
    Widget statusChip;
    if (approved == true) {
      statusChip = const Chip(
        label: Text('Approved', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.green,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    } else if (approved == false) {
      statusChip = const Chip(
        label: Text('Rejected', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.red,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    } else {
      statusChip = Chip(
        label: const Text('Pending', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.blue[600],
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: statusChip,
        title: Text('Sold: $qty'),
        subtitle: Text(dateStr),
        trailing: IconButton(
          icon: const Icon(Icons.open_in_new),
          onPressed: () => _showReportDetails(it),
        ),
      ),
    );
  }

  void _showReportDetails(Map<String, dynamic> it) {
    showDialog(
      context: context,
      builder: (_) {
        final approved = it['approved'];
        final isPending = approved == null;
        final alreadyApproved = approved == true;
        return AlertDialog(
          title: Text('Report ${it['id'] ?? ''}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (alreadyApproved) ...[
                  // Minimal details for approved reports
                  Text('Report ID: ${it['id'] ?? 'N/A'}'),
                  const SizedBox(height: 8),
                  Text(
                    'Report Date: ${_formatDate(it['reportDate'] ?? it['date'] ?? it['createdAt'])}',
                  ),
                  const SizedBox(height: 8),
                  Text('Price per Bag: GHS${it['pricePerBag'] ?? 'N/A'}'),
                  const SizedBox(height: 8),
                  Text(
                    'Number of Loads: ${(it['loads'] as List<dynamic>?)?.length ?? 0}',
                  ),
                  const SizedBox(height: 8),
                  // Show debt quantity (bags)
                  Text('Total Debt Amount: GHS${it['debtAmount'] ?? 'N/A'}'),
                  const SizedBox(height: 8),
                  Text('Total Debt Paid: GHS${it['oldDebtPaid'] ?? 'N/A'}'),
                ] else ...[
                  // Full details for non-approved reports (existing UI)
                  // Render assistants list (each entry contains assistant -> user)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assistants Assigned:',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ) ??
                            const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                      ),
                      const SizedBox(height: 6),
                      ...((it['assistants'] as List<dynamic>?) ?? <dynamic>[]).map((
                        a,
                      ) {
                        // a is expected to be DriverReportAssistant object: { id, driverReportId, assistantId, assistant: { ... } }
                        Map<String, dynamic>? assistantWrapper;
                        if (a is Map<String, dynamic>) assistantWrapper = a;

                        final Map<String, dynamic>? assistantMap =
                            (assistantWrapper != null &&
                                    assistantWrapper['assistant']
                                        is Map<String, dynamic>)
                                ? (assistantWrapper['assistant']
                                    as Map<String, dynamic>)
                                : assistantWrapper;

                        final Map<String, dynamic>? userMap =
                            (assistantMap != null &&
                                    assistantMap['user']
                                        is Map<String, dynamic>)
                                ? (assistantMap['user'] as Map<String, dynamic>)
                                : null;

                        final String name =
                            userMap?['name']?.toString() ??
                            assistantMap?['name']?.toString() ??
                            'N/A';
                        final String email =
                            userMap?['email']?.toString() ??
                            assistantMap?['email']?.toString() ??
                            'N/A';
                        final String phone =
                            assistantMap?['phone']?.toString() ??
                            userMap?['phone']?.toString() ??
                            'N/A';
                        final String department =
                            assistantMap?['department']?.toString() ?? 'N/A';

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('• Name: $name'),
                              const SizedBox(height: 4),
                              Text('  Email: $email'),
                              const SizedBox(height: 4),
                              Text('  Phone: $phone'),
                              const SizedBox(height: 4),
                              Text('  Department: $department'),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 6),
                    ],
                  ),

                  Text(
                    'Report Date: ${_formatDate(it['reportDate'] ?? it['date'] ?? it['createdAt'])}',
                    style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ) ??
                        const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text('Quantity Sold: ${it['quantitySold'] ?? 'N/A'}'),
                  Text('Gift Quantity: ${it['giftQty'] ?? 'N/A'}'),
                  Text('Returned Quantity: ${it['returnedQty'] ?? 'N/A'}'),
                  Text('Quantity as waste: ${it['wasteQty'] ?? 'N/A'}'),
                  const SizedBox(height: 5),
                  Text(
                    'Debt Amount/Amount Owed: GHS${it['debtAmount'] ?? 'N/A'}',
                  ),
                  Text('Old Debts paid: GHS${it['oldDebtPaid'] ?? 'N/A'}'),
                  Text('Price per Bag: GHS${it['pricePerBag'] ?? 'N/A'}'),
                  Text('Amount Sold: GHS${it['amountSold'] ?? 'N/A'}'),
                  Text('Received Amount: GHS${it['receivedAmount'] ?? 'N/A'}'),
                  const SizedBox(height: 8),
                  Text(
                    'Loads:',
                    style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ) ??
                        const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                  ),
                  const SizedBox(height: 6),
                  ...(it['loads'] as List<dynamic>?)
                          ?.map(
                            (l) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('• Quantity: ${l['quantity'] ?? 'N/A'}'),
                                Text(
                                  '  First load: ${l['isFirstLoad'] ?? false}',
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          )
                          .toList() ??
                      [Text('No loads')],
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (isPending) ...[
              // If no assistants assigned, don't allow approve/reject
              if ((it['assistants'] as List<dynamic>?) == null ||
                  ((it['assistants'] as List<dynamic>?)?.isEmpty ?? true))
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 8.0,
                  ),
                  child: Text(
                    'Assistant not assigned yet',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                )
              else ...[
                TextButton(
                  onPressed: () async {
                    try {
                      // call approve
                      await DriverServices.approveReport(it['id'].toString());
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Report approved')),
                      );
                      await _loadPage(refresh: true);
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to approve: $e')),
                      );
                    }
                  },
                  child: const Text(
                    'Approve',
                    style: TextStyle(color: Colors.green),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    // prompt for reason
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
                                if (input.trim().isEmpty) {
                                  return; // keep dialog open
                                }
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
                        it['id'].toString(),
                        reason,
                      );
                      if (!mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Report rejected')),
                      );
                      await _loadPage(refresh: true);
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to reject: $e')),
                      );
                    }
                  },
                  child: const Text(
                    'Reject',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Driver Reports')),
      body: RefreshIndicator(
        onRefresh: () async => await _loadPage(refresh: true),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              // Date filters + total sold summary
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickStart,
                      child: Text(
                        _startDate == null
                            ? 'Start Date'
                            : _formatDate(_startDate),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickEnd,
                      child: Text(
                        _endDate == null ? 'End Date' : _formatDate(_endDate),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () async {
                      setState(() {
                        _startDate = null;
                        _endDate = null;
                      });
                      await _loadPage(refresh: true);
                    },
                    icon: const Icon(Icons.clear),
                    tooltip: 'Clear dates',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Sold: ${_computeTotalSold()}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total Debt: GHS${_computeTotalDebt().toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Total Old Debts paid: GHS${_computeTotalOldDebtPaid().toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_items.isEmpty && _loading)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_items.isEmpty)
                Expanded(child: Center(child: Text('No reports yet.')))
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: _items.length + (_hasMore ? 1 : 0),
                    itemBuilder: (context, idx) {
                      if (idx < _items.length) return _buildItem(_items[idx]);
                      // load more button
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Center(
                          child:
                              _loading
                                  ? const CircularProgressIndicator()
                                  : OutlinedButton(
                                    onPressed: _loadPage,
                                    child: const Text('Load more'),
                                  ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:optiflow/services/employee_services.dart';
import 'package:optiflow/widgets/app_back_button.dart';

class BaggerTasksScreen extends StatefulWidget {
  const BaggerTasksScreen({super.key});

  @override
  State<BaggerTasksScreen> createState() => _BaggerTasksScreenState();
}

class _BaggerTasksScreenState extends State<BaggerTasksScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = false;
  bool _hasMore =
      false; // bagger individual list usually small; no pagination for now
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final items = await EmployeeServices.getMyBaggingRecords();
      if (!mounted) return;
      // Client-side filter by selected date range (if any)
      List<Map<String, dynamic>> filtered = List<Map<String, dynamic>>.from(
        items,
      );
      DateTime? parseDate(dynamic v) {
        if (v == null) return null;
        try {
          if (v is DateTime) return v;
          return DateTime.parse(v.toString());
        } catch (_) {
          return null;
        }
      }

      if (_startDate != null || _endDate != null) {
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
        filtered =
            filtered.where((it) {
              final raw = it['recordDate'] ?? it['createdAt'];
              final dt = parseDate(raw);
              if (dt == null) return false;
              if (start != null && dt.isBefore(start)) return false;
              if (end != null && dt.isAfter(end)) return false;
              return true;
            }).toList();
      }
      setState(() {
        _items = filtered;
        _hasMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load bagging records: $e')),
      );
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
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
      await _load();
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
      await _load();
    }
  }

  int _computeTotalBags() {
    int total = 0;
    for (final it in _items) {
      final bagsRaw = it['bagsCount'] ?? it['bags'] ?? it['quantity'];
      if (bagsRaw == null) continue;
      try {
        if (bagsRaw is int) {
          total += bagsRaw;
        } else if (bagsRaw is double) {
          total += bagsRaw.toInt();
        } else {
          total += int.tryParse(bagsRaw.toString()) ?? 0;
        }
      } catch (_) {}
    }
    return total;
  }

  String _formatDate(dynamic d) {
    if (d == null) return 'N/A';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return d.toString();
    }
  }

  Widget _buildItem(Map<String, dynamic> it) {
    final dateRaw = it['recordDate'] ?? it['createdAt'];
    final dateStr = _formatDate(dateRaw);
    final bags = it['bagsCount'] ?? it['bags'] ?? it['quantity'] ?? 'N/A';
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
        title: Text('Bags: $bags'),
        subtitle: Text(dateStr),
        trailing: IconButton(
          icon: const Icon(Icons.open_in_new),
          onPressed: () => _showDetails(it),
        ),
      ),
    );
  }

  void _showDetails(Map<String, dynamic> it) {
    showDialog(
      context: context,
      builder: (_) {
        final approved = it['approved'];
        final isPending = approved == null;
        return AlertDialog(
          title: Text('Bagging ${it['id'] ?? ''}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bagger: ${it['baggerName'] ?? (it['bagger'] is Map ? (it['bagger']['name'] ?? it['bagger']['email']) : it['bagger'] ?? 'You')}',
                ),
                const SizedBox(height: 8),
                Text('Bags Count: ${it['bagsCount'] ?? it['bags'] ?? 'N/A'}'),
                const SizedBox(height: 8),
                Text(
                  'Date: ${_formatDate(it['recordDate'] ?? it['createdAt'])}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (isPending) ...[
              TextButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  try {
                    await EmployeeServices.approveBaggingRecord(
                      it['id'].toString(),
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Record approved')),
                    );
                    await _load();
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
                  // prompt for rejection reason
                  final reason = await showDialog<String>(
                    context: context,
                    builder: (ctx) {
                      String input = '';
                      return AlertDialog(
                        title: const Text('Reject Record'),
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
                  Navigator.of(context).pop();
                  try {
                    await EmployeeServices.rejectBaggingRecord(
                      it['id'].toString(),
                      reason,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Record rejected')),
                    );
                    await _load();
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bagger Tasks'),
        backgroundColor: const Color(0xFF0066CC),
        leading: const AppBackButton(color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              // Date filters + total bags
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
                      await _load();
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
                  child: Text(
                    'Total Bags: ${_computeTotalBags()}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child:
                    _loading
                        ? const Center(child: CircularProgressIndicator())
                        : (_items.isEmpty)
                        ? const Center(child: Text('No bagging records yet.'))
                        : ListView.builder(
                          itemCount: _items.length + (_hasMore ? 1 : 0),
                          itemBuilder: (context, idx) {
                            if (idx < _items.length) {
                              return _buildItem(_items[idx]);
                            }
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: Center(
                                child: OutlinedButton(
                                  onPressed: _load,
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

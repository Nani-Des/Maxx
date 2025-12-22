import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';

class SalaryAdvancesScreen extends StatefulWidget {
  const SalaryAdvancesScreen({super.key});

  @override
  State<SalaryAdvancesScreen> createState() => _SalaryAdvancesScreenState();
}

class _SalaryAdvancesScreenState extends State<SalaryAdvancesScreen> {
  bool loading = false;
  List<Map<String, dynamic>> _advances = [];
  List<Map<String, dynamic>> _employees = [];
  String? _selectedEmployeeId;
  DateTime? _startDate;
  DateTime? _endDate;
  Map<String, dynamic>? _summary;

  String? _formatDate(dynamic v) {
    if (v == null) return null;
    DateTime? dt;
    if (v is DateTime) {
      dt = v;
    } else {
      dt = DateTime.tryParse(v.toString());
    }
    if (dt == null) return null;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  @override
  void initState() {
    super.initState();
    _loadEmployees();
    _loadAdvances();
  }

  Future<void> _loadEmployees() async {
    try {
      final list = await ManagerServices.getAllEmployees();
      setState(() => _employees = List<Map<String, dynamic>>.from(list));
    } catch (_) {}
  }

  Future<void> _loadAdvances({bool useFilters = false}) async {
    setState(() => loading = true);
    try {
      dynamic res;
      if (useFilters) {
        res = await ManagerServices.getSalaryAdvances(
          employeeId: _selectedEmployeeId,
          startDate: _startDate?.toIso8601String(),
          endDate: _endDate?.toIso8601String(),
        );
      } else {
        res = await ManagerServices.getSalaryAdvances();
      }

      // Response may be: Map with { summary, data } OR a bare List
      List<Map<String, dynamic>> list;
      if (res is Map && res['data'] is List) {
        list = List<Map<String, dynamic>>.from(res['data']);
        _summary =
            res['summary'] is Map
                ? Map<String, dynamic>.from(res['summary'])
                : null;
      } else if (res is List) {
        list = List<Map<String, dynamic>>.from(res);
        _summary = null;
      } else {
        // Fallback: try converting object to list if possible
        list = [];
      }
      list.sort((a, b) {
        DateTime aDate =
            DateTime.tryParse(
              a['dateIssued']?.toString() ?? a['createdAt']?.toString() ?? '',
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        DateTime bDate =
            DateTime.tryParse(
              b['dateIssued']?.toString() ?? b['createdAt']?.toString() ?? '',
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      setState(() {
        _advances = list;
      });
    } catch (e) {
      setState(() => _advances = []);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load advances: $e')));
    } finally {
      setState(() => loading = false);
    }
  }

  Widget _buildTile(Map<String, dynamic> s) {
    final emp = s['employee'] ?? {};
    final user = emp['user'] ?? {};
    final name = user['name'] ?? s['userName'] ?? 'User';
    final dept = emp['department'] ?? s['department'] ?? 'N/A';
    final email = user['email'] ?? 'N/A';
    final phone = emp['phone'] ?? 'N/A';
    final amount = s['amount'] ?? 0;
    final remaining = s['remainingAmount'] ?? s['remaining'] ?? amount;
    final cleared = s['cleared'] ?? false;
    final issued = _formatDate(s['dateIssued'] ?? s['dateIssuedAt']);
    final clearedAt = _formatDate(s['clearedAt'] ?? s['dateCleared']);
    return ListTile(
      title: Text(name),
      subtitle: Text(
        'Dept: $dept\n$email • $phone\nIssued: ${issued ?? 'N/A'}${clearedAt != null ? '\nCleared: $clearedAt' : ''}',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('Amt: $amount'),
          Text('Remaining: $remaining'),
          if (cleared == true)
            const Text('Cleared', style: TextStyle(color: Colors.green)),
        ],
      ),
      isThreeLine: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Salary Advances')),
      body: RefreshIndicator(
        onRefresh: _loadAdvances,
        child:
            loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Filters',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue: _selectedEmployeeId,
                                    hint: const Text(
                                      'Select employee (optional)',
                                    ),
                                    items:
                                        _employees.map((e) {
                                          // Try various name fields
                                          String name = 'Employee';
                                          if (e['user'] is Map) {
                                            name =
                                                e['user']['name'] ??
                                                e['user']['email'] ??
                                                name;
                                          } else {
                                            name =
                                                e['name'] ??
                                                e['userName'] ??
                                                name;
                                          }
                                          final id =
                                              (e['id'] ??
                                                      e['user']?['id'] ??
                                                      e['userId'])
                                                  ?.toString();
                                          return DropdownMenuItem(
                                            value: id,
                                            child: Text(name),
                                          );
                                        }).toList(),
                                    onChanged:
                                        (v) => setState(
                                          () => _selectedEmployeeId = v,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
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
                                  icon: const Icon(Icons.calendar_month),
                                  label: Text(
                                    _startDate == null
                                        ? 'Start'
                                        : _formatDate(_startDate) ?? 'Start',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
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
                                  icon: const Icon(Icons.calendar_month),
                                  label: Text(
                                    _endDate == null
                                        ? 'End'
                                        : _formatDate(_endDate) ?? 'End',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                ElevatedButton(
                                  onPressed:
                                      () async =>
                                          await _loadAdvances(useFilters: true),
                                  child: const Text('Apply'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () async {
                                    setState(() {
                                      _selectedEmployeeId = null;
                                      _startDate = null;
                                      _endDate = null;
                                      _summary = null;
                                    });
                                    await _loadAdvances();
                                  },
                                  child: const Text('Clear'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_summary != null) ...[
                              Text(
                                'Total Advances: GHS${(_summary!['totalAdvances'] ?? 0).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text('Count: ${_summary!['totalCount'] ?? 0}'),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _advances.isEmpty
                        ? const Center(child: Text('No salary advances found'))
                        : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _advances.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (_, i) => _buildTile(_advances[i]),
                        ),
                  ],
                ),
      ),
    );
  }
}

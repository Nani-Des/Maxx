import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/services/salary_service.dart';

class GenerateVariableSalariesScreen extends StatefulWidget {
  const GenerateVariableSalariesScreen({super.key});

  @override
  State<GenerateVariableSalariesScreen> createState() =>
      _GenerateVariableSalariesScreenState();
}

class _GenerateVariableSalariesScreenState
    extends State<GenerateVariableSalariesScreen> {
  String _target = 'Driver';
  final List<String> _targets = ['Driver', 'Bagger', "Driver's Assistant"];
  List<Map<String, dynamic>> _employees = [];
  String? _selectedUserId;
  DateTime? _startDate;
  DateTime? _endDate;
  bool loading = false;
  Map<String, dynamic>? _result;
  List<Map<String, dynamic>> _assistantResults = [];
  List<Map<String, dynamic>> _salaries = [];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() => loading = true);
    try {
      final list = await ManagerServices.getAllEmployees();
      if (!mounted) return;
      setState(() => _employees = list);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load employees: $e')));
    } finally {
      setState(() => loading = false);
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
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      // Restrict end date to today (no future dates selectable)
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  Future<void> _generate() async {
    if (_target != "Driver's Assistant" &&
        (_selectedUserId == null || _selectedUserId!.isEmpty)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select an employee')));
      return;
    }

    setState(() {
      loading = true;
      _result = null;
      _assistantResults = [];
    });

    final String? start = _startDate?.toIso8601String();
    final String? end = _endDate?.toIso8601String();

    try {
      if (_target == 'Driver') {
        final payload = {
          'driverId': _selectedUserId,
          if (start != null) 'startDate': start,
          if (end != null) 'endDate': end,
        };
        final res = await ManagerServices.generateDriverSalary(payload);
        if (!mounted) return;
        setState(() => _result = res);
      } else if (_target == 'Bagger') {
        final payload = {
          'userId': _selectedUserId,
          if (start != null) 'startDate': start,
          if (end != null) 'endDate': end,
        };
        final res = await ManagerServices.generateBaggerSalary(payload);
        if (!mounted) return;
        setState(() => _result = res);
      } else {
        // Driver's Assistant - fetch assistant salary report (no generate endpoint)
        final res = await ManagerServices.getAssistantSalaries(
          startDate: start,
          endDate: end,
        );
        if (!mounted) return;
        if (res['assistants'] is List) {
          setState(
            () =>
                _assistantResults = List<Map<String, dynamic>>.from(
                  res['assistants'],
                ),
          );
        } else if (res['data'] is List) {
          setState(
            () =>
                _assistantResults = List<Map<String, dynamic>>.from(
                  res['data'],
                ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Operation failed: $e')));
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _viewSalaries() async {
    setState(() {
      loading = true;
      _salaries = [];
      _result = null;
      _assistantResults = [];
    });

    final String? start = _startDate?.toIso8601String();
    final String? end = _endDate?.toIso8601String();

    try {
      if (_target == 'Driver') {
        final res = await SalaryService.getDriverSalaries(
          startDate: start,
          endDate: end,
        );
        if (!mounted) return;
        setState(() => _salaries = _sortSalariesMostRecentFirst(res));
      } else if (_target == 'Bagger') {
        final res = await SalaryService.getBaggerSalaries(
          startDate: start,
          endDate: end,
        );
        if (!mounted) return;
        setState(() => _salaries = _sortSalariesMostRecentFirst(res));
      } else {
        // Driver's Assistant requires both dates
        if (start == null || end == null) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please select start and end dates to view assistant salaries',
              ),
            ),
          );
          return;
        }
        final res = await SalaryService.getAssistantSalaries(
          startDate: start,
          endDate: end,
        );
        if (!mounted) return;
        setState(() => _salaries = _sortSalariesMostRecentFirst(res));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to fetch salaries: $e')));
    } finally {
      setState(() => loading = false);
    }
  }

  String _formatDate(dynamic d) {
    if (d == null) return 'N/A';
    try {
      if (d is String) return d.split('T').first;
      if (d is DateTime) return d.toIso8601String().split('T').first;
      return d.toString();
    } catch (_) {
      return d.toString();
    }
  }

  // Sort salary list with most-recent-generated first.
  // Preferred fields: createdAt / created_at, fallback to startDate/start, then id.
  List<Map<String, dynamic>> _sortSalariesMostRecentFirst(dynamic arr) {
    try {
      final list = List<Map<String, dynamic>>.from(arr ?? []);
      DateTime? parseDate(dynamic v) {
        if (v == null) return null;
        if (v is DateTime) return v;
        if (v is int) {
          // assume epoch millis
          try {
            return DateTime.fromMillisecondsSinceEpoch(v);
          } catch (_) {
            return null;
          }
        }
        try {
          return DateTime.parse(v.toString());
        } catch (_) {
          return null;
        }
      }

      int comparator(Map<String, dynamic> a, Map<String, dynamic> b) {
        // Prefer an explicit server-provided timestamp when available.
        final aVal = a['generatedAt'] ??
            a['generated_at'] ??
            a['createdAt'] ??
            a['created_at'] ??
            a['startDate'] ??
            a['start'] ??
            a['date'];
        final bVal = b['generatedAt'] ??
            b['generated_at'] ??
            b['createdAt'] ??
            b['created_at'] ??
            b['startDate'] ??
            b['start'] ??
            b['date'];
        final da = parseDate(aVal);
        final db = parseDate(bVal);
        if (da != null && db != null) return db.compareTo(da); // newest first
        if (da != null && db == null) return -1; // a is newer
        if (da == null && db != null) return 1; // b is newer

        // Fallback to id comparison (string compare; assumes increasing ids)
        final aId = (a['id'] ?? '').toString();
        final bId = (b['id'] ?? '').toString();
        return bId.compareTo(aId);
      }

      list.sort(comparator);
      return list;
    } catch (_) {
      return (arr is List)
          ? List<Map<String, dynamic>>.from(arr)
          : <Map<String, dynamic>>[];
    }
  }

  Widget _salaryTile(Map<String, dynamic> s) {
    final emp = s['employee'] ?? {};
    final user = emp is Map ? emp['user'] ?? {} : {};
    final name =
        (user is Map && (user['name'] != null))
            ? user['name']
            : (s['employeeName'] ??
                s['assistant']?['assistantName'] ??
                s['assistantName'] ??
                'Unnamed');
    final start =
        s['startDate'] ??
        s['start'] ??
        s['assistant']?['startDate'] ??
        s['assistant']?['start'];
    final end =
        s['endDate'] ??
        s['end'] ??
        s['assistant']?['endDate'] ??
        s['assistant']?['end'];
    final gross = s['grossAmount'] ?? s['total'] ?? s['totalEarned'] ?? 0;
    final advances = s['advances'] ?? 0;
    final net = s['netAmount'] ?? (gross - (advances ?? 0));
    final totalDebt = s['totalDebt'] ?? 0;
    final totalOldDebtPaid = s['totalOldDebtPaid'] ?? 0;
    final driverDebtShare = s['driverDebtShare'] ?? 0;
    final assistantCombinedDebtShare = s['assistantCombinedDebtShare'] ?? 0;

    return Card(
      child: ExpansionTile(
        title: Text(name.toString()),
        subtitle: Text('${_formatDate(start)} → ${_formatDate(end)}'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gross: GHS$gross'),
                Text('Advances: GHS$advances'),
                Text('Net: GHS$net'),
                const SizedBox(height: 8),
                Text('Total Debt: GHS$totalDebt'),
                Text('Old Debt Paid: GHS$totalOldDebtPaid'),
                Text('Driver Debt Share: GHS$driverDebtShare'),
                Text('Assistant Combined Debt: GHS$assistantCombinedDebtShare'),
              ],
            ),
          ),
          // per-report breakdown when available
          if (s['details'] != null &&
              s['details']['perReportBreakdown'] != null)
            ...((s['details']['perReportBreakdown'] as List<dynamic>).map((pr) {
              final rawDate = pr['reportDate'];
              final date =
                  rawDate == null ? '' : rawDate.toString().split('T').first;
              return ListTile(
                dense: true,
                title: Text('Report: ${pr['reportId'] ?? ''} • $date'),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Amount Sold: GHS${pr['amountSold'] ?? 0}'),
                    Text('Debt: GHS${pr['debtAmount'] ?? 0}'),
                    Text('Old Debt Paid: GHS${pr['oldDebtPaid'] ?? 0}'),
                    Text('Report Net Debt: GHS${pr['reportNetDebt'] ?? 0}'),
                    Text('Driver Share: GHS${pr['driverShare'] ?? 0}'),
                    Text(
                      'Assistant per person: GHS${pr['assistantSharePerAssistant'] ?? 0} • Count: ${pr['assistantCount'] ?? 0}',
                    ),
                  ],
                ),
              );
            }).toList()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Helper: compute filtered employees based on selected target.
    // Use exact matches for Driver/Bagger (department or role equals),
    // and broader assistant matching for Driver's Assistant.
    List<Map<String, dynamic>> filteredEmployeesForTarget() {
      final term = _target.toLowerCase();
      return _employees.where((e) {
        final deptRaw = e['employeeProfile']?['department'] ?? '';
        final dept = deptRaw?.toString().toLowerCase() ?? '';
        final roleRaw = e['role'] ?? '';
        final role = roleRaw?.toString().toLowerCase() ?? '';

        if (term == 'driver') {
          // exact match only
          if (dept == 'driver') return true;
          if (role == 'driver') return true;
          return false;
        }

        if (term == 'bagger') {
          if (dept == 'bagger') return true;
          if (role == 'bagger') return true;
          return false;
        }

        // Driver's Assistant: match departments/roles that mention assistant
        if (term.contains('assistant')) {
          if (dept.contains('assistant')) return true;
          if (role.contains('assistant')) return true;
          // some teams use 'driver assistant' or "driver's assistant"
          if (dept.contains("driver") && dept.contains('assistant')) {
            return true;
          }
          if (role.contains("driver") && role.contains('assistant')) {
            return true;
          }
          return false;
        }

        // Fallback (shouldn't normally happen): include nothing
        return false;
      }).toList();
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          const Text(
            'Generate Variable Salaries',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _target,
                    items:
                        _targets
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(),
                    onChanged:
                        (v) => setState(() {
                          _target = v ?? 'Driver';
                          _selectedUserId =
                              null; // clear selection when target changes
                        }),
                    decoration: const InputDecoration(labelText: 'Target'),
                  ),
                  const SizedBox(height: 8),
                  // Show employee selector only for Driver and Bagger targets.
                  if (_target != "Driver's Assistant")
                    Builder(
                      builder: (ctx) {
                        final filtered = filteredEmployeesForTarget();
                        // Filter out any entries that don't have a usable id
                        final items = filtered.where((e) => e['id'] != null).toList();

                        // If nothing to show, display a clear message and allow reload
                        if (items.isEmpty) {
                          return InputDecorator(
                            decoration: const InputDecoration(labelText: 'Employee'),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'No employees for selected department',
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ),
                                TextButton(
                                  onPressed: loading ? null : _loadEmployees,
                                  child: const Text('Reload'),
                                ),
                              ],
                            ),
                          );
                        }

                        return DropdownButtonFormField<String>(
                          initialValue: _selectedUserId,
                          decoration: const InputDecoration(
                            labelText: 'Employee',
                          ),
                          items: items
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e['id']?.toString(),
                                  child: Text(
                                    '${e['name'] ?? e['email'] ?? 'Unnamed'} (${e['employeeProfile']?['department'] ?? e['role'] ?? ''})',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _selectedUserId = v),
                        );
                      },
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickStart,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Start Date',
                            ),
                            child: Text(
                              _startDate == null
                                  ? 'Any'
                                  : _startDate!
                                      .toIso8601String()
                                      .split('T')
                                      .first,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: _pickEnd,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'End Date',
                            ),
                            child: Text(
                              _endDate == null
                                  ? 'Any'
                                  : _endDate!
                                      .toIso8601String()
                                      .split('T')
                                      .first,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: loading ? null : _generate,
                          child:
                              loading
                                  ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Text('Generate'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: loading ? null : _viewSalaries,
                        child: const Text('View Salaries'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          if (_result != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Result: ${_result?['message'] ?? 'OK'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ..._result!.entries.map(
                      (e) => Text('${e.key}: ${e.value}'),
                    ),
                  ],
                ),
              ),
            ),

          if (_assistantResults.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const Text(
                      'Assistants',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ..._assistantResults.map((a) {
                      final name = a['assistantName'] ?? a['name'] ?? 'Unnamed';
                      final total = a['totalEarned'] ?? a['total'] ?? 0;
                      final details = a['details'];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            title: Text(name),
                            subtitle: Text('Total Earned: $total'),
                          ),
                          if (details != null && details['perReportBreakdown'] != null)
                            ExpansionTile(
                              title: const Text('Per-report breakdown'),
                              children: (details['perReportBreakdown'] as List<dynamic>)
                                  .map<Widget>((pr) {
                                final rawDate = pr['reportDate'];
                                final date = rawDate == null ? '' : rawDate.toString().split('T').first;
                                return ListTile(
                                  dense: true,
                                  title: Text('Report: ${pr['reportId'] ?? ''} • $date'),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Earned: GHS${pr['amountSold'] ?? 0}'),
                                      Text('Deduction: GHS${pr['reportNetDebt'] ?? 0}'),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),
          if (_salaries.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Salaries',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ..._salaries.map((s) => _salaryTile(s)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

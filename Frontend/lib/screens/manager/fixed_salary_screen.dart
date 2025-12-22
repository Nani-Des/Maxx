import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';

class FixedSalaryScreen extends StatefulWidget {
  const FixedSalaryScreen({super.key});

  @override
  State<FixedSalaryScreen> createState() => _FixedSalaryScreenState();
}

class _FixedSalaryScreenState extends State<FixedSalaryScreen> {
  bool loading = false;
  bool savingFixed = false;
  String? _selectedDepartment;
  final List<String> _departments = [
    // Only fixed departments
    'Operator',
    'Palleter',
    'Manager',
    'Supervisor',
  ];
  final _fixedAmountController = TextEditingController();
  List<Map<String, dynamic>> _fixedSalarySettings = [];
  List<Map<String, dynamic>> _salaryRecords = [];
  DateTime? _startDate;
  DateTime? _endDate;
  bool _generating = false;
  Map<String, dynamic>? _generateSummary;

  @override
  void initState() {
    super.initState();
    _loadFixedSalarySettings();
    _loadSalaryRecords();
  }

  @override
  void dispose() {
    _fixedAmountController.dispose();
    super.dispose();
  }

  Future<void> _loadFixedSalaries() async {
    // kept for backward compatibility: populate _fixedSalaries primarily from settings
    await _loadFixedSalarySettings();
  }

  Future<void> _loadFixedSalarySettings() async {
    setState(() => loading = true);
    try {
      final settings = await ManagerServices.getFixedSalarySettings();
      // Normalize and strictly keep only fixedSalarySetting entries
      final fixed = ['Operator', 'Palleter', 'Manager', 'Supervisor'];
      final normalized = <Map<String, dynamic>>[];
      for (final raw in settings) {
        final deptRaw = raw['department'] ?? raw['role'] ?? raw['dept'] ?? '';
        final dept = deptRaw?.toString().trim() ?? '';
        final amountRaw = raw['amount'] ?? raw['salary'] ?? raw['value'] ?? 0;
        final amount =
            double.tryParse(amountRaw?.toString() ?? '') ??
            double.tryParse((amountRaw ?? '').toString());
        // manager name may be nested
        final manager =
            raw['createdBy'] ?? raw['creator'] ?? raw['manager'] ?? {};
        final managerName =
            manager is Map
                ? (manager['name'] ?? manager['fullName'] ?? '')
                : '';

        // Only include true fixed settings: known fixed department and a numeric amount
        if (dept.isNotEmpty && fixed.contains(dept) && amount != null) {
          normalized.add({
            'department': dept,
            'amount': amount,
            'managerName': managerName,
            ...raw,
          });
        }
      }

      if (!mounted) return;
      setState(() {
        _fixedSalarySettings = normalized;
      });
    } catch (e) {
      setState(() => _fixedSalarySettings = []);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load fixed salary settings: $e')),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _loadSalaryRecords() async {
    setState(() => loading = true);
    try {
      final sd = _startDate?.toIso8601String().split('T').first;
      final ed = _endDate?.toIso8601String().split('T').first;
      final records = await ManagerServices.getFixedSalaries(
        startDate: sd,
        endDate: ed,
      );
      // normalize records
      final normalized =
          records.map((s) {
            final emp =
                s['employee'] ??
                s['employeeProfile'] ??
                s['employeeData'] ??
                {};
            final empName =
                emp is Map
                    ? (emp['user']?['name'] ??
                        emp['name'] ??
                        emp['fullName'] ??
                        emp['email'] ??
                        '')
                    : (emp?.toString() ?? '');
            return {...s, 'employeeName': empName};
          }).toList();
      // Filter salary records to fixed departments only
      final fixed = ['Operator', 'Palleter', 'Manager', 'Supervisor'];
      if (!mounted) return;
      setState(
        () =>
            _salaryRecords =
                normalized
                    .where(
                      (s) => fixed.contains(
                        (s['role'] ?? s['department'] ?? '').toString(),
                      ),
                    )
                    .cast<Map<String, dynamic>>()
                    .toList(),
      );
    } catch (e) {
      setState(() => _salaryRecords = []);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load salary records: $e')),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _saveFixedSalary() async {
    final dept = _selectedDepartment?.trim() ?? '';
    final amount = double.tryParse(_fixedAmountController.text);
    if (dept.isEmpty || amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid department and amount')),
      );
      return;
    }
    setState(() {
      savingFixed = true;
      loading = true;
    });
    try {
      await ManagerServices.setFixedSalary(dept, amount);
      await _loadFixedSalaries();
      setState(() {
        _selectedDepartment = null;
        _fixedAmountController.clear();
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Fixed salary set')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to set fixed salary: $e')));
    } finally {
      setState(() {
        savingFixed = false;
        loading = false;
      });
    }
  }

  String? _isoDate(DateTime? d) => d?.toIso8601String().split('T').first;

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      if (!mounted) return;
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      if (!mounted) return;
      setState(() => _endDate = picked);
    }
  }

  Future<void> _generateAllFixedSalaries() async {
    setState(() {
      _generating = true;
      _generateSummary = null;
    });
    try {
      final res = await ManagerServices.generateAllFixedSalaries(
        startDate: _isoDate(_startDate),
        endDate: _isoDate(_endDate),
      );
      if (!mounted) return;
      setState(() {
        _generateSummary = res['summary'] ?? res;
      });
      // reload salary records to reflect newly created salary records
      await _loadSalaryRecords();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Generated fixed salaries')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to generate: $e')));
    } finally {
      setState(() => _generating = false);
    }
  }

  // Removed generation helper; generation will be handled on a dedicated screen later.

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Fixed Salaries'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Settings'), Tab(text: 'Salary Records')],
          ),
        ),
        body: TabBarView(
          children: [
            // Settings tab
            RefreshIndicator(
              onRefresh: () async {
                await _loadFixedSalarySettings();
              },
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: _selectedDepartment,
                            decoration: const InputDecoration(
                              labelText: 'Department',
                            ),
                            items:
                                _departments
                                    .map(
                                      (d) => DropdownMenuItem(
                                        value: d,
                                        child: Text(d),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (v) => setState(() => _selectedDepartment = v),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _fixedAmountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Amount',
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: savingFixed ? null : _saveFixedSalary,
                            child:
                                savingFixed
                                    ? const SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                    : const Text('Set Fixed Salary'),
                          ),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          Text(
                            'Generate Fixed Salaries for Departments',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _pickStartDate,
                                  child: Text(
                                    _startDate == null
                                        ? 'Start Date'
                                        : _isoDate(_startDate)!,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _pickEndDate,
                                  child: Text(
                                    _endDate == null
                                        ? 'End Date'
                                        : _isoDate(_endDate)!,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed:
                                    _generating
                                        ? null
                                        : _generateAllFixedSalaries,
                                child:
                                    _generating
                                        ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : const Text('Generate All'),
                              ),
                            ],
                          ),
                          if (_generateSummary != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Summary: Attempted: ${_generateSummary!['attempted'] ?? 0}, Created: ${_generateSummary!['created'] ?? 0}, Errors: ${_generateSummary!['errors'] ?? 0}',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Fixed salary settings',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (loading) const Center(child: CircularProgressIndicator()),
                  if (!loading && _fixedSalarySettings.isEmpty)
                    const Center(child: Text('No fixed salary settings found')),
                  if (_fixedSalarySettings.isNotEmpty)
                    ..._fixedSalarySettings.map((f) {
                      final dept = f['department'] ?? 'Dept';
                      final amount = f['amount'] ?? '';
                      final managerName = f['managerName'] ?? '';
                      return ListTile(
                        title: Text(dept),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Amount: $amount'),
                            if (managerName != null &&
                                managerName.toString().isNotEmpty)
                              Text(
                                'Set by: $managerName',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            // Salary Records tab
            RefreshIndicator(
              onRefresh: () async {
                await _loadSalaryRecords();
              },
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _pickStartDate,
                            child: Text(
                              _startDate == null
                                  ? 'Start Date'
                                  : _isoDate(_startDate)!,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _pickEndDate,
                            child: Text(
                              _endDate == null
                                  ? 'End Date'
                                  : _isoDate(_endDate)!,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _loadSalaryRecords,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                  if (loading) const Center(child: CircularProgressIndicator()),
                  if (!loading && _salaryRecords.isEmpty)
                    const Center(
                      child: Text(
                        'No salary records found for the selected range',
                      ),
                    ),
                  if (_salaryRecords.isNotEmpty)
                    ..._salaryRecords.map((s) {
                      // Robust extraction of employee fields from several possible shapes
                      String empName = '';
                      String empEmail = '';
                      String empPhone = '';
                      final emp =
                          s['employee'] ??
                          s['employeeProfile'] ??
                          s['employeeData'] ??
                          {};
                      if (emp is Map) {
                        // nested user object
                        final user = emp['user'] ?? emp['userData'] ?? emp;
                        if (user is Map) {
                          empName =
                              (user['name'] ??
                                      user['fullName'] ??
                                      emp['name'] ??
                                      '')
                                  .toString();
                          empEmail =
                              (user['email'] ?? emp['email'] ?? '').toString();
                          empPhone =
                              (user['phone'] ?? emp['phone'] ?? '').toString();
                        } else {
                          empName =
                              (emp['name'] ?? emp['fullName'] ?? '').toString();
                          empEmail = (emp['email'] ?? '').toString();
                          empPhone = (emp['phone'] ?? '').toString();
                        }
                      } else {
                        empName =
                            s['employeeName']?.toString() ??
                            s['employee']?.toString() ??
                            'Employee';
                      }

                      final start =
                          s['startDate'] != null
                              ? s['startDate'].toString().split('T').first
                              : 'N/A';
                      final end =
                          s['endDate'] != null
                              ? s['endDate'].toString().split('T').first
                              : 'N/A';
                      final details = s['details'];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            title: Text(empName.isNotEmpty ? empName : 'Employee'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${s['role'] ?? s['department'] ?? 'Fixed'} • $start → $end',
                                ),
                                const SizedBox(height: 6),
                                if (empEmail.isNotEmpty) Text('Email: $empEmail'),
                                if (empPhone.isNotEmpty) Text('Phone: $empPhone'),
                              ],
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Gross: GHS${s['grossAmount'] ?? s['amount'] ?? '-'}',
                                ),
                                Text(
                                  'Advances: GHS${s['advances'] ?? s['appliedAdvances'] ?? 0}',
                                ),
                                Text('Net: GHS${s['netAmount'] ?? '-'}'),
                                const SizedBox(height: 4),
                                // Persisted totals (may be zero for fixed departments)
                                Text('Total Debt: GHS${s['totalDebt'] ?? 0}'),
                                Text('Old Debt Paid: GHS${s['totalOldDebtPaid'] ?? 0}'),
                                Text('Driver Debt Share: GHS${s['driverDebtShare'] ?? 0}'),
                              ],
                            ),
                          ),
                          if (details != null && details['perReportBreakdown'] != null)
                            Padding(
                              padding: const EdgeInsets.only(left: 16.0, right: 16.0),
                              child: ExpansionTile(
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
                                        Text('Amount Sold: GHS${pr['amountSold'] ?? 0}'),
                                        Text('Debt: GHS${pr['debtAmount'] ?? 0}'),
                                        Text('Old Debt Paid: GHS${pr['oldDebtPaid'] ?? 0}'),
                                        Text('Driver Share: GHS${pr['driverShare'] ?? 0}'),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

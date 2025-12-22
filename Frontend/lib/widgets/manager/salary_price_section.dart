//UI to set price & commission, set fixed salaries, create salary advances, view assistant salaries, and list fixed salaries/advances

import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/screens/manager/salary_advances_screen.dart';

class SalaryPriceSection extends StatefulWidget {
  const SalaryPriceSection({super.key});

  @override
  State<SalaryPriceSection> createState() => SalaryPriceSectionState();
}

class SalaryPriceSectionState extends State<SalaryPriceSection> {
  bool loading = false;
  bool savingFixed = false;
  bool _creatingAdvance = false;

  // Price setting fields
  final _priceController = TextEditingController();
  final _commissionController = TextEditingController();
  final _driverShareController = TextEditingController();
  final _assistantShareController = TextEditingController();
  final _baggerRateController = TextEditingController();

  // Fixed salary fields
  String? _selectedDepartment;
  final List<String> departments = [
    'Driver',
    'Operator',
    'Palleter',
    'Supervisor',
    "Driver's Assistant",
    'Baggers',
    'Manager',
  ];
  final _fixedAmountController = TextEditingController();

  // Salary advance fields
  String? _selectedEmployeeId;
  final _advanceAmountController = TextEditingController();
  final _advanceFormKey = GlobalKey<FormState>();

  // Employees for selection
  List<Map<String, dynamic>> _employees = [];

  List<Map<String, dynamic>> fixedSalaries = [];
  // advances are shown on a dedicated screen now
  Map<String, dynamic>? _latestPrice;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _priceController.dispose();
    _commissionController.dispose();
    _driverShareController.dispose();
    _assistantShareController.dispose();
    _baggerRateController.dispose();
    _fixedAmountController.dispose();
    _advanceAmountController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() => loading = true);
    try {
      final latest = await ManagerServices.getLatestPriceSetting();
      // Manager fixed salary settings which include creator (manager) info
      final fixed = await ManagerServices.getFixedSalarySettings();
      final employees = await ManagerServices.getAllEmployees();

      // Normalize fixed salary items to have { department, amount }
      final normalizedFixed =
          fixed.map((f) {
            final dept =
                f['department'] ??
                f['role'] ??
                f['dept'] ??
                f['employeeProfile']?['department'] ??
                '';
            final amount = f['amount'] ?? f['grossAmount'] ?? f['salary'] ?? 0;
            // normalize manager info to a common 'manager' map
            final manager =
                f['createdBy'] ??
                f['creator'] ??
                f['createdByUser'] ??
                f['manager'] ??
                {};
            final managerName =
                manager is Map
                    ? (manager['name'] ??
                        manager['fullName'] ??
                        manager['email'] ??
                        '')
                    : '';
            return {
              'department': dept,
              'amount': amount,
              'managerName': managerName,
              ...f,
            };
          }).toList();

      if (!mounted) return;
      setState(() {
        _latestPrice = latest;
        fixedSalaries = normalizedFixed;
        _employees = employees;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _employees = [];
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadEmployees() async {
    setState(() => loading = true);
    try {
      final employees = await ManagerServices.getAllEmployees();
      if (!mounted) return;
      setState(() => _employees = employees);
    } catch (e) {
      if (!mounted) return;
      setState(() => _employees = []);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load employees: $e')));
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _savePriceSetting() async {
    final price = double.tryParse(_priceController.text);
    final commission = double.tryParse(_commissionController.text);
    final driverShare = double.tryParse(_driverShareController.text);
    final assistantShare = double.tryParse(_assistantShareController.text);
    final baggerRate = double.tryParse(_baggerRateController.text);
    // Allow partial updates: require at least one numeric non-negative value
    final providedValues = <double?>[
      price,
      commission,
      driverShare,
      assistantShare,
      baggerRate,
    ];
    final hasValid = providedValues.any((v) => v != null && v >= 0);
    if (!hasValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter at least one non-negative number to update price settings',
          ),
        ),
      );
      return;
    }
    // Ensure provided values are non-negative
    if (providedValues.any((v) => v != null && v < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Values must be non-negative')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      final payload = {
        if (price != null) 'pricePerBag': price,
        if (commission != null) 'commissionPerBag': commission,
        if (driverShare != null) 'driverShare': driverShare,
        if (assistantShare != null) 'assistantShare': assistantShare,
        if (baggerRate != null) 'baggerRatePer100': baggerRate,
      };
      final res = await ManagerServices.setPriceSetting(payload);
      if (!mounted) return;
      setState(() => _latestPrice = res['data'] ?? res);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Price setting saved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save price: $e')));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveFixedSalary() async {
    final dept = _selectedDepartment?.trim() ?? '';
    final amount = double.tryParse(_fixedAmountController.text);
    if (dept.isEmpty || amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid department and amount')),
      );
      return;
    }
    setState(() {
      loading = true;
      savingFixed = true;
    });
    try {
      await ManagerServices.setFixedSalary(dept, amount);
      // refresh list
      // Try to use the response from the POST (managerServices.setFixedSalary) - some endpoints return { salary: {...} }
      // But also refresh the manager fixed salary settings which include creator info
      final fixed = await ManagerServices.getFixedSalarySettings();
      final normalizedFixed =
          fixed.map((f) {
            final dept =
                f['department'] ??
                f['role'] ??
                f['dept'] ??
                f['employeeProfile']?['department'] ??
                '';
            final amount = f['amount'] ?? f['grossAmount'] ?? f['salary'] ?? 0;
            final manager =
                f['createdBy'] ??
                f['creator'] ??
                f['createdByUser'] ??
                f['manager'] ??
                {};
            final managerName =
                manager is Map
                    ? (manager['name'] ??
                        manager['fullName'] ??
                        manager['email'] ??
                        '')
                    : '';
            return {
              'department': dept,
              'amount': amount,
              'managerName': managerName,
              ...f,
            };
          }).toList();
      if (!mounted) return;
      setState(() {
        fixedSalaries = normalizedFixed;
        _selectedDepartment = null;
        _fixedAmountController.clear();
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Fixed salary set')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to set fixed salary: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          savingFixed = false;
        });
      }
    }
  }

  Future<void> _createSalaryAdvance() async {
    final userId = _selectedEmployeeId;
    final amount = double.tryParse(_advanceAmountController.text);
    if (userId == null || userId.isEmpty || amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid user id and amount')),
      );
      return;
    }
    setState(() {
      loading = true;
      _creatingAdvance = true;
    });
    try {
      final payload = {'employeeId': userId, 'amount': amount};
      await ManagerServices.createSalaryAdvance(payload);
      if (!mounted) return;
      setState(() {
        _advanceAmountController.clear();
        _selectedEmployeeId = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Salary advance created')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create salary advance: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          _creatingAdvance = false;
        });
      }
    }
  }

  Future<void> fetchAssistantSalaries() async {
    setState(() => loading = true);
    try {
      final res = await ManagerServices.getAssistantSalaries();
      if (res['assistants'] is List) {
        final assistants = List<Map<String, dynamic>>.from(res['assistants']);
        // Show assistants in a dialog
        if (!mounted) return;
        showDialog(
          context: context,
          builder:
              (ctx) => AlertDialog(
                title: const Text('Assistant Salaries'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: ListView(
                    shrinkWrap: true,
                    children:
                        assistants.map((a) {
                          final total = a['totalEarned'] ?? a['total'] ?? 0;
                          return ListTile(
                            title: Text(
                              a['name'] ?? a['assistantName'] ?? 'Unnamed',
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total: GHS$total'),
                                if (a['details'] != null &&
                                    a['details']['perReportBreakdown'] != null)
                                  ExpansionTile(
                                    title: const Text('Per-report breakdown'),
                                    children:
                                        (a['details']['perReportBreakdown']
                                                as List<dynamic>)
                                            .map<Widget>((pr) {
                                              final rawDate = pr['reportDate'];
                                              final date =
                                                  rawDate == null
                                                      ? ''
                                                      : rawDate
                                                          .toString()
                                                          .split('T')
                                                          .first;
                                              return ListTile(
                                                dense: true,
                                                title: Text(
                                                  'Report: ${pr['reportId'] ?? ''} • $date',
                                                ),
                                                subtitle: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Earned: GHS${pr['amountSold'] ?? 0}',
                                                    ),
                                                    Text(
                                                      'Deduction: GHS${pr['reportNetDebt'] ?? 0}',
                                                    ),
                                                  ],
                                                ),
                                              );
                                            })
                                            .toList(),
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ],
              ),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No assistant salary data')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to fetch assistant salaries: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          const Text(
            'Price & Commission',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Price per bag of water',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _commissionController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText:
                          'Commission per bag (eg: 3GHS of the price of a bag of water, for driver salary calculations)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _driverShareController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText:
                          "Driver's share (fraction of the commission per bag e.g. 0.6)",
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _assistantShareController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText:
                          "Assistant's share (fraction of the commission per bag e.g. 0.4)",
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _baggerRateController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText:
                          'Bagger Rate per 100 bags bagged (whole number eg: 50GHS)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _savePriceSetting,
                    child: const Text('Save Price Setting'),
                  ),
                  if (_latestPrice != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Latest: Price -> ${_latestPrice?['pricePerBag'] ?? _latestPrice?['pricePerBag']}, Commission -> ${_latestPrice?['commissionPerBag'] ?? 'N/A'}, Driver Commission Rate -> ${_latestPrice?['driverShare'] ?? 'N/A'}, Assistant Commission Rate -> ${_latestPrice?['assistantShare'] ?? 'N/A'}, Bagger Commission Per 100 bags -> ${_latestPrice?['baggerRatePer100'] ?? 'N/A'}',
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          const SizedBox(height: 16),
          const Text(
            'Salary Advances',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Form(
                    key: _advanceFormKey,
                    child: Column(
                      children: [
                        _employees.isEmpty
                            ? Row(
                              children: [
                                const Expanded(
                                  child: Text('No employees loaded'),
                                ),
                                TextButton(
                                  onPressed: _loadEmployees,
                                  child: const Text('Refresh'),
                                ),
                              ],
                            )
                            : DropdownButtonFormField<String>(
                              initialValue: _selectedEmployeeId,
                              isExpanded: true,
                              isDense: true,
                              decoration: const InputDecoration(
                                labelText: 'Employee',
                              ),
                              items:
                                  _employees
                                      .map(
                                        (e) => DropdownMenuItem(
                                          value:
                                              (e['employeeProfile'] != null &&
                                                      e['employeeProfile']['id'] !=
                                                          null)
                                                  ? e['employeeProfile']['id']
                                                      .toString()
                                                  : e['id']?.toString(),
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 300,
                                            ),
                                            child: Text(
                                              '${e['name'] ?? e['email'] ?? 'Unnamed'} (${e['role'] ?? ''}), (${e['employeeProfile']?['department'] ?? 'No Dept'})',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) =>
                                      setState(() => _selectedEmployeeId = v),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Please select an employee';
                                }
                                return null;
                              },
                            ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _advanceAmountController,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Amount',
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Enter an amount';
                            }
                            final a = double.tryParse(val);
                            if (a == null) return 'Enter a valid number';
                            if (a <= 0) {
                              return 'Amount must be greater than zero';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed:
                              _creatingAdvance
                                  ? null
                                  : () {
                                    if (_advanceFormKey.currentState
                                            ?.validate() ??
                                        false) {
                                      _createSalaryAdvance();
                                    }
                                  },
                          child:
                              _creatingAdvance
                                  ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : const Text('Create Salary Advance'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Navigate to the full advances screen instead of showing the list inline
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SalaryAdvancesScreen(),
                        ),
                      );
                    },
                    child: const Text('View All Salary Advances'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

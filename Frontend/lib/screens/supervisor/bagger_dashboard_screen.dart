import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:optiflow/services/supervisor_services.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:intl/intl.dart';
import 'package:optiflow/services/backlog_service.dart';
import 'package:optiflow/widgets/backlog_allowed_banner.dart';
import 'package:optiflow/widgets/app_back_button.dart';
import 'package:optiflow/widgets/custom_snackbar.dart';

class BaggerDashboardScreen extends StatefulWidget {
  final bool isSupervisor;
  final int? baggerId;

  const BaggerDashboardScreen({
    super.key,
    this.isSupervisor = false,
    this.baggerId,
  });

  @override
  State<BaggerDashboardScreen> createState() => _BaggerDashboardState();
}

class _BaggerDashboardState extends State<BaggerDashboardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bagCountController = TextEditingController();
  bool _isLoading = false;
  List<Map<String, dynamic>> _baggers = [];
  int? _selectedBaggerId;
  DateTime _selectedDate = DateTime.now();
  Map<String, dynamic>? _backlogCheck;
  String? _backlogError;

  @override
  void initState() {
    super.initState();
    _fetchBaggers();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _backlogCheck = null;
        _backlogError = null;
      });
      final today = DateTime.now();
      if (picked.isBefore(DateTime(today.year, today.month, today.day))) {
        try {
          final check = await BacklogService.checkPermissionForDate(
            picked,
            reportType: 'BAGGER',
            forBag: true,
          );
          if (!mounted) return;
          setState(() {
            _backlogCheck = check;
            if (check['allowed'] == true) {
              _backlogError = null;
            } else {
              _backlogError =
                  'You do not have permission to backlog the selected date. Request permission from a manager.';
            }
          });
        } catch (e) {
          if (mounted) {
            setState(
              () =>
                  _backlogError =
                      'Failed to check backlog permission: ${e.toString()}',
            );
            ScaffoldMessenger.of(context).showSnackBar(
              CustomSnackBar(
                message: 'Backlog check failed: ${e.toString()}',
                isError: true,
              ),
            );
          }
        }
      }
    }
  }

  Future<void> _fetchBaggers() async {
    // fetch employees and filter to baggers
    try {
      final employees = await ManagerServices.getAllEmployees();
      final baggers = <Map<String, dynamic>>[];
      for (final e in employees) {
        try {
          final base = Map<String, dynamic>.from(e);
          if (base['employeeProfile'] is Map) {
            base.addAll(
              Map<String, dynamic>.from(base['employeeProfile'] as Map),
            );
          }
          if (base['user'] is Map) {
            final user = Map<String, dynamic>.from(base['user'] as Map);
            if (user['employeeProfile'] is Map) {
              base.addAll(
                Map<String, dynamic>.from(user['employeeProfile'] as Map),
              );
            }
            base['name'] = base['name'] ?? user['name'];
            base['email'] = base['email'] ?? user['email'];
            base['userId'] = base['userId'] ?? user['id'];
          }

          final role = (base['role'] ?? '').toString().toLowerCase();
          final dept = (base['department'] ?? '').toString().toLowerCase();
          final name = (base['name'] ?? '').toString().toLowerCase();

          // heuristics for bagger: role or department or name contains 'bagger'
          final byRole = role == 'bagger' || role.contains('bagger');
          final byDept = dept.contains('bagger');
          final byName = name.contains('bagger');

          if (!(byRole || byDept || byName)) continue;

          final id = (base['userId'] ?? base['id']);
          int? intId;
          if (id is int) {
            intId = id;
          } else if (id != null) {
            intId = int.tryParse(id.toString());
          }
          if (intId == null) continue;

          final displayName =
              (base['name'] is String && base['name'].toString().isNotEmpty)
                  ? base['name'].toString()
                  : (base['email']?.toString() ?? 'Bagger $intId');
          baggers.add({'id': intId, 'name': displayName});
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() => _baggers = baggers);
    } catch (e) {
      // ignore failures; leave _baggers empty
    }
  }

  Future<void> _submitBaggingRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // If supervisor attempted to select a past date, ensure backlog check allowed it
      final today = DateTime.now();
      if (_selectedDate.isBefore(
        DateTime(today.year, today.month, today.day),
      )) {
        if (_backlogCheck == null || _backlogCheck!['allowed'] != true) {
          if (mounted) {
            setState(() => _isLoading = false);
            final msg = _backlogError ?? 'You cannot backlog the selected date';
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(CustomSnackBar(message: msg, isError: true));
          }
          return;
        }
      }
      if (_selectedBaggerId == null && widget.baggerId == null) {
        // require selecting a bagger if none provided via widget
        ScaffoldMessenger.of(context).showSnackBar(
          CustomSnackBar(
            message: 'Please select a bagger before submitting',
            isError: true,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      int? brId;
      if (_backlogCheck != null && _backlogCheck!['allowed'] == true) {
        final br = _backlogCheck!['backlogRequest'];
        if (br != null && br['id'] != null) {
          try {
            brId = br['id'] as int;
          } catch (_) {
            // fallback if id is string
            brId = int.tryParse(br['id'].toString());
          }
        }
      }

      await SupervisorServices.createBaggingRecord(
        numberOfBags: int.parse(_bagCountController.text),
        baggerId: widget.baggerId ?? _selectedBaggerId,
        recordDate: _selectedDate,
        backlogRequestId: brId,
      );

      if (!mounted) return;

      if (!mounted) return;
      // Show success message and clear form
      ScaffoldMessenger.of(context).showSnackBar(
        CustomSnackBar(
          message: 'Bagging record saved successfully!',
          isError: false,
        ),
      );
      _bagCountController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        CustomSnackBar(
          message: 'Error submitting record: ${e.toString()}',
          isError: true,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _bagCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bagger Tasks'),
        backgroundColor: const Color(0xFF0066CC),
        leading: AppBackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Submit Bagging Record',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Date selector (supervisors may backfill)
                        Row(
                          children: [
                            const Icon(Icons.calendar_today),
                            const SizedBox(width: 8),
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8.0,
                                  ),
                                  child: Text(
                                    'Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_backlogError != null)
                          Card(
                            color: Colors.red.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  const Icon(Icons.error, color: Colors.red),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _backlogError!,
                                      style: const TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_backlogCheck != null &&
                            _backlogCheck!['allowed'] == true)
                          BacklogAllowedBanner(
                            backlogRequest:
                                _backlogCheck!['backlogRequest']
                                    as Map<String, dynamic>?,
                            used: _backlogCheck!['used'],
                          ),
                        // Bagger selector (if widget.baggerId is not provided)
                        if (widget.baggerId == null) ...[
                          if (_baggers.isEmpty)
                            const SizedBox()
                          else
                            DropdownButtonFormField<int>(
                              initialValue: _selectedBaggerId,
                              decoration: const InputDecoration(
                                labelText: 'Bagger',
                                border: OutlineInputBorder(),
                              ),
                              items:
                                  _baggers
                                      .map(
                                        (b) => DropdownMenuItem<int>(
                                          value: b['id'] as int,
                                          child: Text(
                                            b['name'] ?? b['id'].toString(),
                                          ),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) => setState(() => _selectedBaggerId = v),
                              validator: (v) {
                                if (v == null) return 'Select a bagger';
                                return null;
                              },
                            ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _bagCountController,
                          decoration: const InputDecoration(
                            labelText: 'Number of Bags',
                            hintText: 'Enter the number of bags bagged',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter the number of bags';
                            }
                            if (int.tryParse(value) == null) {
                              return 'Please enter a valid number';
                            }
                            if (int.parse(value) <= 0) {
                              return 'Number of bags must be greater than 0';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submitBaggingRecord,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0066CC),
                              foregroundColor: Colors.white,
                            ),
                            child:
                                _isLoading
                                    ? const CircularProgressIndicator(
                                      color: Colors.white,
                                    )
                                    : const Text(
                                      'Submit Record',
                                      style: TextStyle(fontSize: 16),
                                    ),
                          ),
                        ),
                        // Recent records removed as requested
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

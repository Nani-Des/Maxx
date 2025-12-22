import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:optiflow/services/driver_services.dart';
import 'package:optiflow/services/backlog_service.dart';
import 'package:optiflow/widgets/backlog_allowed_banner.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:go_router/go_router.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _loadControllers = [
    TextEditingController(),
  ];
  final _soldController = TextEditingController();
  final _giftController = TextEditingController();
  final _returnedController = TextEditingController();
  final _wasteController = TextEditingController();
  final _debtController = TextEditingController();
  final _oldDebtPaidController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  Map<String, dynamic>? _backlogCheck;
  String? _backlogError;

  // fetched lists
  List<Map<String, dynamic>> _drivers = [];
  List<Map<String, dynamic>> _assistants = [];

  bool _loadingLookups = false;
  int? _selectedDriverId;
  List<int> _selectedAssistantIds = [];
  bool _isSubmitting = false;

  @override
  void dispose() {
    for (var c in _loadControllers) {
      c.dispose();
    }
    _soldController.dispose();
    _giftController.dispose();
    _returnedController.dispose();
    _wasteController.dispose();
    _debtController.dispose();
    _oldDebtPaidController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchDriversAndAssistants();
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
      // If picked is before today, check backlog permission
      final today = DateTime.now();
      if (picked.isBefore(DateTime(today.year, today.month, today.day))) {
        try {
          final check = await BacklogService.checkPermissionForDate(
            picked,
            reportType: 'DRIVER',
            forBag: false,
          );
          if (!mounted) return;
          setState(() {
            _backlogCheck = check;
            // If backend explicitly denies permission, show an error to the user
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
              SnackBar(content: Text('Backlog check failed: ${e.toString()}')),
            );
          }
        }
      }
    }
  }

  Future<void> _fetchDriversAndAssistants() async {
    setState(() => _loadingLookups = true);
    try {
      // Try to fetch assistants (manager route allows SUPERVISOR as well)
      final assistants = await ManagerServices.getAllAssistants();
      List<Map<String, dynamic>> drivers = [];

      // Try to fetch employees (manager-only). If permission denied (supervisor),
      // fallback to fetching recent driver reports and extract driver objects.
      try {
        final employees = await ManagerServices.getAllEmployees();
        // Normalize/flatten employee shapes: some endpoints return { employeeProfile: {...}, user: {...} }
        final normalized = <Map<String, dynamic>>[];
        for (final e in employees) {
          try {
            final base = Map<String, dynamic>.from(e);
            // merge nested employeeProfile if present
            if (base['employeeProfile'] is Map) {
              base.addAll(
                Map<String, dynamic>.from(base['employeeProfile'] as Map),
              );
            }
            // merge nested user.employeeProfile
            if (base['user'] is Map) {
              final user = Map<String, dynamic>.from(base['user'] as Map);
              if (user['employeeProfile'] is Map) {
                base.addAll(
                  Map<String, dynamic>.from(user['employeeProfile'] as Map),
                );
              }
              // also prefer top-level name/email from nested user
              base['name'] = base['name'] ?? user['name'];
              base['email'] = base['email'] ?? user['email'];
              base['userId'] = base['userId'] ?? user['id'];
            }
            normalized.add(base);
          } catch (_) {
            // if a single record fails, skip it
          }
        }

        drivers =
            normalized
                .where((e) {
                  final dept = (e['department'] ?? '').toString().toLowerCase();
                  final role = (e['role'] ?? '').toString().toLowerCase();
                  final name = (e['name'] ?? '').toString().toLowerCase();

                  // Prefer explicit driver role
                  final byRole = role == 'driver';
                  // Department that mentions driver but not assistant (avoid "driver's assistant")
                  final byDept =
                      dept.contains('driver') && !dept.contains('assistant');
                  // Sometimes title/name contains driver; ensure we don't match assistants
                  final byName =
                      name.contains('driver') && !name.contains('assistant');

                  return byRole || byDept || byName;
                })
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
      } catch (e) {
        // If fetching employees failed (likely permission), try to get drivers
        // from recent driver reports (manager route allows SUPERVISOR too).
        try {
          final resp = await ManagerServices.getDriverReports(take: 100);
          final items = resp['items'] as List<dynamic>? ?? [];
          final extracted = <Map<String, dynamic>>[];
          for (final it in items) {
            if (it is Map && it['driver'] is Map) {
              extracted.add(Map<String, dynamic>.from(it['driver'] as Map));
            } else if (it is Map && it['driverId'] != null) {
              extracted.add({
                'id': it['driverId'],
                'name': it['driverName'] ?? 'Driver ${it['driverId']}',
              });
            }
          }
          // Deduplicate by id
          final seen = <dynamic>{};
          drivers =
              extracted
                  .where((d) {
                    final id = d['id'];
                    if (id == null) return false;
                    if (seen.contains(id)) return false;
                    seen.add(id);
                    return true;
                  })
                  .map((d) => Map<String, dynamic>.from(d))
                  .toList();
        } catch (_) {
          drivers = [];
        }
      }

      setState(() {
        _assistants = assistants;
        _drivers = List<Map<String, dynamic>>.from(drivers);
        _loadingLookups = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _loadingLookups = false);
      // ignore failures but surface to user
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load drivers/assistants: $err')),
      );
    }
  }

  void _addLoadField() {
    setState(() {
      _loadControllers.add(TextEditingController());
    });
  }

  void _removeLoadField(int index) {
    if (_loadControllers.length > 1) {
      setState(() {
        _loadControllers[index].dispose();
        _loadControllers.removeAt(index);
      });
    }
  }

  void _saveEntry() {
    if (_formKey.currentState!.validate()) {
      if (_isSubmitting) return; // prevent duplicate taps
      setState(() => _isSubmitting = true);
      final loads = _loadControllers.map((c) => c.text.trim()).toList();

      // local entry object (for potential local caching/display)
      // final entry = {
      //   'date': dateStr,
      //   'loads': loads,
      //   'sold': int.tryParse(_soldController.text) ?? 0,
      //   'gift': int.tryParse(_giftController.text) ?? 0,
      //   'returned': int.tryParse(_returnedController.text) ?? 0,
      //   'waste': int.tryParse(_wasteController.text) ?? 0,
      //   'debt': int.tryParse(_debtController.text) ?? 0,
      //   'oldDebtPaid': int.tryParse(_oldDebtPaidController.text) ?? 0,
      // };
      // Submit to backend
      final payload = {
        'loads':
            loads
                .asMap()
                .entries
                .map(
                  (e) => {
                    'quantity': int.tryParse(e.value) ?? 0,
                    'isFirstLoad': e.key == 0,
                  },
                )
                .toList(),
        'quantitySold': int.tryParse(_soldController.text) ?? 0,
        'giftQty': int.tryParse(_giftController.text) ?? 0,
        'returnedQty': int.tryParse(_returnedController.text) ?? 0,
        'wasteQty': int.tryParse(_wasteController.text) ?? 0,
        // Send debtAmount (monetary value in GHS). The backend expects debtAmount now.
        'debtAmount': double.tryParse(_debtController.text) ?? 0.0,
        'oldDebtPaid': int.tryParse(_oldDebtPaidController.text) ?? 0,
      };

      // Client-side validation: ensure loads total matches sum of quantities
      final loadsList = payload['loads'] as List<dynamic>;
      final loadsTotal = loadsList.fold<int>(
        0,
        (s, e) => s + (int.tryParse((e['quantity'] ?? '0').toString()) ?? 0),
      );
      final expectedTotal =
          (payload['quantitySold'] as int? ?? 0) +
          (payload['giftQty'] as int? ?? 0) +
          (payload['returnedQty'] as int? ?? 0) +
          (payload['wasteQty'] as int? ?? 0);
      if (loadsTotal != expectedTotal) {
        final diff = expectedTotal - loadsTotal;
        final note =
            diff > 0
                ? 'There are fewer load bags than the sum of reported quantities (loads total is less).'
                : 'There are more load bags than the sum of reported quantities (loads total is greater).';
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Loads total: $loadsTotal, Expected: $expectedTotal, Difference: $diff. $note',
              ),
            ),
          );
        }
        setState(() => _isSubmitting = false);
        return;
      }

      // Include selected driver and assistants (convert assistants to simple int array)
      if (_selectedDriverId != null) {
        payload['driverId'] = _selectedDriverId as Object;
      }
      if (_selectedAssistantIds.isNotEmpty) {
        payload['assistants'] =
            _selectedAssistantIds.map((e) => e as Object).toList();
      }

      // include reportDate/backlog info if supervisor selected a past date
      final today = DateTime.now();
      final todayOnly = DateTime(today.year, today.month, today.day);
      if (_selectedDate.isBefore(todayOnly)) {
        // prevent submission if backend denied backlog permission
        if (_backlogCheck == null || _backlogCheck!['allowed'] != true) {
          if (mounted) {
            setState(() => _isSubmitting = false);
            final message =
                _backlogError ?? 'You cannot backlog the selected date';
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          }
          return;
        }

        payload['reportDate'] = DateFormat('yyyy-MM-dd').format(_selectedDate);
        if (_backlogCheck != null && _backlogCheck!['allowed'] == true) {
          final br = _backlogCheck!['backlogRequest'];
          if (br != null && br['id'] != null) {
            payload['backlogRequestId'] = br['id'];
          }
        }
      }

      DriverServices.submitReport(payload)
          .then((resp) {
            // Success - clear form and optionally add to local list
            setState(() {
              for (var c in _loadControllers) {
                c.clear();
              }
              _soldController.clear();
              _giftController.clear();
              _returnedController.clear();
              _wasteController.clear();
              _debtController.clear();
              _oldDebtPaidController.clear();
              _isSubmitting = false;
            });
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Report submitted'),
                backgroundColor: Colors.green,
              ),
            );
            // If this screen was pushed via go_router and a caller is awaiting
            // a result (context.push), pop true so the caller can refresh.
            try {
              if (context.mounted) {
                final router = GoRouter.of(context);
                router.pop(true);
              }
            } catch (_) {
              if (Navigator.canPop(context)) Navigator.of(context).pop(true);
            }
            return;
          })
          .catchError((err) async {
            if (!mounted) return;
            //Surface backend validation errors (e.g., missing assistant ids)
            String message = err.toString();
            try {
              // attempt to extract JSON if present
              final jsonStart = message.indexOf('{');
              if (jsonStart >= 0) {
                final jsonStr = message.substring(jsonStart);
                final parsed = jsonDecode(jsonStr);
                if (parsed is Map && parsed['missing'] != null) {
                  final missing = parsed['missing'];
                  message = 'Invalid assistant ids: ${missing.join(', ')}';
                } else if (parsed is Map && parsed['message'] != null) {
                  message = parsed['message'].toString();
                }
              }
            } catch (_) {
              // ignore parse errors and fall back to generic message
            }

            if (mounted) {
              setState(() => _isSubmitting = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to submit report: $message')),
              );
            }
          });
    }
  }

  Widget _buildLoadFields() {
    return Column(
      children: [
        for (int i = 0; i < _loadControllers.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: TextFormField(
                    controller: _loadControllers[i],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 14.0,
                        horizontal: 12.0,
                      ),
                      labelText: i == 0 ? '1st Load' : 'Load ${i + 1}',
                      prefixIcon: const Icon(Icons.local_shipping),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Enter load value';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                  ),
                ),
              ),
              if (_loadControllers.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6.0, left: 8.0),
                  child: IconButton(
                    icon: const Icon(Icons.remove_circle, color: Colors.red),
                    onPressed: () => _removeLoadField(i),
                    tooltip: 'Remove this load',
                  ),
                ),
            ],
          ),
          if (i != _loadControllers.length - 1) const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _addLoadField,
            icon: const Icon(Icons.add, color: Color(0xFF0066CC)),
            label: const Text(
              'Add Load',
              style: TextStyle(color: Color(0xFF0066CC)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        centerTitle: true,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.local_shipping, color: Color(0xFF0066CC), size: 30),
            SizedBox(width: 8),
            Text(
              'Driver Dashboard',
              style: TextStyle(
                color: Color(0xFF0066CC),
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sale Entry Form
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // Date (selectable for supervisors who have been granted ability to backlog reports)
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              color: Color(0xFF0066CC),
                            ),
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
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_backlogCheck != null &&
                            _backlogCheck!['allowed'] == true)
                          BacklogAllowedBanner(
                            backlogRequest:
                                _backlogCheck!['backlogRequest']
                                    as Map<String, dynamic>?,
                            used: _backlogCheck!['used'],
                          ),
                        if (_backlogError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: Card(
                              color: Colors.red[50],
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  _backlogError!,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ),
                          ),
                        // Driver selector
                        if (_loadingLookups)
                          const LinearProgressIndicator()
                        else
                          DropdownButtonFormField<int>(
                            initialValue: _selectedDriverId,
                            decoration: const InputDecoration(
                              labelText: 'Driver',
                              prefixIcon: Icon(Icons.person),
                              border: OutlineInputBorder(),
                            ),
                            items:
                                _drivers.map((d) {
                                  // driver object may have user info nested or top-level name
                                  final name =
                                      d['name'] ??
                                      d['fullName'] ??
                                      (d['user'] is Map
                                          ? d['user']['name']
                                          : null) ??
                                      'Driver ${d['id']}';
                                  return DropdownMenuItem<int>(
                                    value: (d['userId'] ?? d['id']) as int?,
                                    child: Text(name),
                                  );
                                }).toList(),
                            onChanged:
                                (v) => setState(() => _selectedDriverId = v),
                            validator: (v) {
                              if (v == null) return 'Select a driver';
                              return null;
                            },
                          ),
                        const SizedBox(height: 18),
                        // Assistants multi-select
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Assistants',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  for (final id in _selectedAssistantIds)
                                    Chip(
                                      label: Text(
                                        (_assistants.firstWhere(
                                              (a) =>
                                                  (a['id'] ??
                                                      a['assistantId']) ==
                                                  id,
                                              orElse:
                                                  () => {
                                                    'user': {'name': 'Unknown'},
                                                  },
                                            )['user']?['name']) ??
                                            'Unknown',
                                      ),
                                      onDeleted:
                                          () => setState(
                                            () => _selectedAssistantIds.remove(
                                              id,
                                            ),
                                          ),
                                    ),
                                  TextButton.icon(
                                    onPressed: () async {
                                      // show multi-select dialog with local state
                                      final res = await showDialog<List<int>>(
                                        context: context,
                                        builder: (ctx) {
                                          // temp lives in the builder closure so it survives rebuilds
                                          final temp = List<int>.from(
                                            _selectedAssistantIds,
                                          );
                                          return StatefulBuilder(
                                            builder: (ctx, setState) {
                                              return AlertDialog(
                                                title: const Text(
                                                  'Select Assistants',
                                                ),
                                                content: SizedBox(
                                                  width: double.maxFinite,
                                                  child: ListView.builder(
                                                    shrinkWrap: true,
                                                    itemCount:
                                                        _assistants.length,
                                                    itemBuilder: (c, i) {
                                                      final a = _assistants[i];
                                                      // robust id parsing: accept int or numeric string
                                                      final rawId =
                                                          a['id'] ??
                                                          a['assistantId'];
                                                      int? aid;
                                                      if (rawId is int) {
                                                        aid = rawId;
                                                      } else if (rawId !=
                                                          null) {
                                                        aid = int.tryParse(
                                                          rawId.toString(),
                                                        );
                                                      }
                                                      final name =
                                                          a['user'] is Map
                                                              ? a['user']['name']
                                                              : (a['name'] ??
                                                                  'Assistant ${aid ?? i}');
                                                      final selected =
                                                          aid != null &&
                                                          temp.contains(aid);
                                                      return CheckboxListTile(
                                                        value: selected,
                                                        title: Text(
                                                          name ?? 'Unknown',
                                                        ),
                                                        onChanged: (checked) {
                                                          setState(() {
                                                            if (checked ==
                                                                true) {
                                                              if (aid != null &&
                                                                  !temp
                                                                      .contains(
                                                                        aid,
                                                                      )) {
                                                                if (temp.length >=
                                                                    2) {
                                                                  // Prevent selecting more than 2
                                                                  ScaffoldMessenger.of(
                                                                    ctx,
                                                                  ).showSnackBar(
                                                                    const SnackBar(
                                                                      content: Text(
                                                                        'You can select at most 2 assistants',
                                                                      ),
                                                                    ),
                                                                  );
                                                                } else {
                                                                  temp.add(aid);
                                                                }
                                                              }
                                                            } else {
                                                              if (aid != null) {
                                                                temp.remove(
                                                                  aid,
                                                                );
                                                              }
                                                            }
                                                          });
                                                        },
                                                      );
                                                    },
                                                  ),
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () => Navigator.of(
                                                          ctx,
                                                        ).pop(null),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed:
                                                        () => Navigator.of(
                                                          ctx,
                                                        ).pop(
                                                          List<int>.from(temp),
                                                        ),
                                                    child: const Text('OK'),
                                                  ),
                                                ],
                                              );
                                            },
                                          );
                                        },
                                      );

                                      if (res != null) {
                                        setState(
                                          () => _selectedAssistantIds = res,
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.person_add),
                                    label: const Text('Select Assistants'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        // Loads
                        _buildLoadFields(),
                        const SizedBox(height: 12),
                        // Total Sold
                        TextFormField(
                          controller: _soldController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Total Number Sold',
                            prefixIcon: const Icon(Icons.shopping_cart),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter total sold';
                            }
                            if (int.tryParse(value) == null) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        // Gift
                        TextFormField(
                          controller: _giftController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Gift Quantity (bags)',
                            prefixIcon: const Icon(Icons.card_giftcard),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (value) {
                            if (value != null &&
                                value.isNotEmpty &&
                                int.tryParse(value) == null) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        // Returned
                        TextFormField(
                          controller: _returnedController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Returned Quantity (bags)',
                            prefixIcon: const Icon(Icons.undo),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (value) {
                            if (value != null &&
                                value.isNotEmpty &&
                                int.tryParse(value) == null) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        // Waste
                        TextFormField(
                          controller: _wasteController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Waste Quantity (bags)',
                            prefixIcon: const Icon(Icons.delete_outline),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (value) {
                            if (value != null &&
                                value.isNotEmpty &&
                                int.tryParse(value) == null) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        // Debt amount (monetary)
                        TextFormField(
                          controller: _debtController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Debt Amount (GHS)',
                            prefixIcon: const Icon(Icons.money_off),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (value) {
                            if (value != null && value.isNotEmpty) {
                              if (double.tryParse(value) == null) {
                                return 'Enter a valid number';
                              }
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        // Old Debt Paid
                        TextFormField(
                          controller: _oldDebtPaidController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Old Debt Paid (GHS)',
                            prefixIcon: const Icon(Icons.payments_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          validator: (value) {
                            if (value != null &&
                                value.isNotEmpty &&
                                int.tryParse(value) == null) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _saveEntry,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0066CC),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child:
                                _isSubmitting
                                    ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: const [
                                        SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        ),
                                        SizedBox(width: 12),
                                        Text('Saving...'),
                                      ],
                                    )
                                    : const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.save),
                                        SizedBox(width: 8),
                                        Text(
                                          'Save Entry',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

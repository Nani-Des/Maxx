import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/services/driver_services.dart';

/// Supervisor Edit Driver Report Screen
///
/// This screen accepts an optional `prefillReport` map (the same shape the
/// supervisor dialog provides via `raw`) and safely maps fields into local
/// controllers so the user can edit a driver report. On save it returns the
/// edited payload via `Navigator.pop(context, payload)`.
class EditDriverReportScreen extends StatefulWidget {
  final Map<String, dynamic>? prefillReport;

  const EditDriverReportScreen({super.key, this.prefillReport});

  @override
  State<EditDriverReportScreen> createState() => _EditDriverReportScreenState();
}

class _EditDriverReportScreenState extends State<EditDriverReportScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for numeric fields
  final TextEditingController _soldController = TextEditingController();
  final TextEditingController _giftController = TextEditingController();
  final TextEditingController _returnedController = TextEditingController();
  final TextEditingController _wasteController = TextEditingController();
  final TextEditingController _debtController = TextEditingController();
  final TextEditingController _oldDebtPaidController = TextEditingController();

  // Loads controllers (dynamic length)
  List<TextEditingController> _loadControllers = [TextEditingController()];

  // Selected ids
  int? _driverId;
  List<int> _assistantIds = [];

  bool _isSaving = false;
  bool _loadingLookups = false;
  final Map<int, String> _driversById = {};
  final Map<int, String> _assistantsById = {};
  String? _initialPayloadJson;

  @override
  void initState() {
    super.initState();
    _applyPrefill(widget.prefillReport);
    // Capture the initial editable payload so we can detect unsaved changes.
    try {
      _initialPayloadJson = jsonEncode(_buildPayload());
    } catch (_) {
      _initialPayloadJson = null;
    }
    // Kick off lookups to resolve names for driver/assistant ids (if needed)
    _fetchLookups();
  }

  bool _hasChanges() {
    try {
      final current = jsonEncode(_buildPayload());
      return current != (_initialPayloadJson ?? '');
    } catch (_) {
      return false;
    }
  }

  Future<bool> _onWillPop() async {
    // If nothing changed, allow pop
    if (!_hasChanges()) return true;

    final res = await showDialog<String?>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Unsaved changes'),
          content: const Text(
            'You have unsaved changes. What would you like to do?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('cancel'),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('continue'),
              child: const Text('Continue without Saving'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('save'),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (res == 'save') {
      // Attempt to save; _onSave will pop on success. Prevent default pop here.
      await _onSave();
      return false;
    }

    if (res == 'continue') return true;

    // Cancel or dismissed -> do not pop
    return false;
  }

  Future<void> _fetchLookups() async {
    setState(() => _loadingLookups = true);
    try {
      // Fetch assistants first
      try {
        final assistants = await ManagerServices.getAllAssistants();
        for (final a in assistants) {
          try {
            final rawId = a['id'] ?? a['assistantId'];
            int? id;
            if (rawId is int) {
              id = rawId;
            } else if (rawId != null) {
              id = int.tryParse(rawId.toString());
            }
            if (id != null) {
              final name =
                  (a['user'] is Map)
                      ? (a['user']['name']?.toString() ?? a['name']?.toString())
                      : (a['name']?.toString());
              if (name != null) _assistantsById[id] = name;
            }
          } catch (_) {}
        }
      } catch (_) {
        // ignore assistants failure
      }

      // Fetch drivers - prefer manager employees route and filter only drivers
      try {
        final employees = await ManagerServices.getAllEmployees();
        // Normalize and filter employees to drivers (same heuristics as DriverDashboard)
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

            final dept = (base['department'] ?? '').toString().toLowerCase();
            final role = (base['role'] ?? '').toString().toLowerCase();
            final name = (base['name'] ?? '').toString().toLowerCase();

            final byRole = role == 'driver';
            final byDept =
                dept.contains('driver') && !dept.contains('assistant');
            final byName =
                name.contains('driver') && !name.contains('assistant');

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
                    : (base['email']?.toString() ?? 'Driver $intId');
            _driversById[intId] = displayName;
          } catch (_) {}
        }
      } catch (_) {
        // Fallback: try to extract drivers from recent driver reports
        try {
          final resp = await ManagerServices.getDriverReports(take: 100);
          final items = resp['items'] as List<dynamic>? ?? [];
          for (final it in items) {
            if (it is Map) {
              try {
                final driver = it['driver'];
                if (driver is Map && driver['id'] != null) {
                  final id = (driver['id'] as num).toInt();
                  final name =
                      (driver['name']?.toString() ??
                          driver['email']?.toString() ??
                          'Driver $id');
                  _driversById[id] = name;
                } else if (it['driverId'] != null) {
                  final id = (it['driverId'] as num).toInt();
                  final name = it['driverName']?.toString() ?? 'Driver $id';
                  _driversById[id] = name;
                }
              } catch (_) {}
            }
          }
        } catch (_) {
          // ignore
        }
      }

      // After populating maps, ensure UI shows names if ids were present
      if (mounted) setState(() {});
    } finally {
      if (mounted) setState(() => _loadingLookups = false);
    }
  }

  @override
  void dispose() {
    _soldController.dispose();
    _giftController.dispose();
    _returnedController.dispose();
    _wasteController.dispose();
    _debtController.dispose();
    _oldDebtPaidController.dispose();
    for (final c in _loadControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyPrefill(Map<String, dynamic>? prefill) {
    if (prefill == null) return;

    try {
      // numeric fields may have different key names across payloads
      if (prefill['quantitySold'] != null) {
        _soldController.text = prefill['quantitySold'].toString();
      } else if (prefill['quantity'] != null) {
        _soldController.text = prefill['quantity'].toString();
      }

      if (prefill['giftQty'] != null) {
        _giftController.text = prefill['giftQty'].toString();
      } else if (prefill['giftQuantity'] != null) {
        _giftController.text = prefill['giftQuantity'].toString();
      }

      if (prefill['returnedQty'] != null) {
        _returnedController.text = prefill['returnedQty'].toString();
      } else if (prefill['returns'] != null) {
        _returnedController.text = prefill['returns'].toString();
      }

      if (prefill['wasteQty'] != null) {
        _wasteController.text = prefill['wasteQty'].toString();
      } else if (prefill['waste'] != null) {
        _wasteController.text = prefill['waste'].toString();
      }

      // Accept legacy numeric debt values as debtAmount (GHS).
      if (prefill['debtAmount'] != null) {
        _debtController.text = prefill['debtAmount'].toString();
      } else if (prefill['debt'] != null) {
        _debtController.text = prefill['debt'].toString();
      }

      if (prefill['oldDebtPaid'] != null) {
        _oldDebtPaidController.text = prefill['oldDebtPaid'].toString();
      }

      // Driver id
      if (prefill['driver'] is Map && prefill['driver']['id'] != null) {
        _driverId = (prefill['driver']['id'] as num).toInt();
      } else if (prefill['driverId'] != null) {
        _driverId = (prefill['driverId'] as num).toInt();
      }

      // Assistants could be nested or flat; try common shapes
      final a = prefill['assistants'];
      if (a is List) {
        final ids = <int>[];
        for (final item in a) {
          if (item is Map) {
            if (item['assistant'] is Map && item['assistant']['id'] != null) {
              ids.add((item['assistant']['id'] as num).toInt());
            } else if (item['id'] != null) {
              ids.add((item['id'] as num).toInt());
            }
          }
        }
        if (ids.isNotEmpty) _assistantIds = ids;
      }

      // Loads: expect list of objects with 'quantity'
      final loads = prefill['loads'];
      if (loads is List && loads.isNotEmpty) {
        // dispose old controllers
        for (final c in _loadControllers) {
          c.dispose();
        }
        _loadControllers = [];
        for (final l in loads) {
          if (l is Map && l['quantity'] != null) {
            _loadControllers.add(
              TextEditingController(text: l['quantity'].toString()),
            );
          } else if (l != null) {
            _loadControllers.add(TextEditingController(text: l.toString()));
          } else {
            _loadControllers.add(TextEditingController());
          }
        }
      }
    } catch (e) {
      // If any prefill mapping fails, we silently ignore to avoid crashing.
    }
  }

  /// Try to extract an integer report id from nested prefill shapes. Common
  /// locations include top-level 'id'/'reportId' or nested keys like 'raw',
  /// 'data', 'report', or 'payload'. Returns null if no usable id found.
  /// Returns a string id (could be numeric or UUID) or null if not found.
  String? _extractReportIdFromPrefill(Map<String, dynamic> prefill) {
    try {
      // helper to try parse various possible id values
      String? tryParseId(dynamic v) {
        if (v == null) return null;
        if (v is String && v.isNotEmpty) return v;
        if (v is int || v is num) return v.toString();
        return null;
      }

      // check common top-level spots
      final candidates = <dynamic>[prefill['id'], prefill['reportId']];

      // Also inspect common nested wrappers
      for (final key in ['raw', 'data', 'report', 'payload']) {
        if (prefill[key] is Map) {
          final m = Map<String, dynamic>.from(prefill[key] as Map);
          candidates.add(m['id']);
          candidates.add(m['reportId']);
          // sometimes nested deeper
          if (m['data'] is Map) {
            candidates.add((m['data'] as Map)['id']);
            candidates.add((m['data'] as Map)['reportId']);
          }
        }
      }

      for (final c in candidates) {
        final p = tryParseId(c);
        if (p != null && p.isNotEmpty) return p;
      }
    } catch (_) {
      // ignore and return null
    }
    return null;
  }

  void _addLoadField() {
    setState(() {
      _loadControllers.add(TextEditingController());
    });
  }

  void _removeLoadField(int idx) {
    if (_loadControllers.length <= 1) return;
    setState(() {
      _loadControllers[idx].dispose();
      _loadControllers.removeAt(idx);
    });
  }

  List<DropdownMenuItem<int>> _driverDropdownItems() {
    final items = <DropdownMenuItem<int>>[];
    _driversById.forEach((id, name) {
      items.add(DropdownMenuItem<int>(value: id, child: Text(name)));
    });
    return items;
  }

  Future<void> _showAssistantsDialog() async {
    // show a dialog with checkboxes to pick multiple assistants
    final ids = List<int>.from(_assistantIds);
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: const Text('Select Assistants'),
              content: SizedBox(
                width: double.maxFinite,
                child:
                    _assistantsById.isEmpty
                        ? const Text('No assistants available')
                        : ListView(
                          shrinkWrap: true,
                          children:
                              _assistantsById.entries.map((e) {
                                final id = e.key;
                                final name = e.value;
                                final checked = ids.contains(id);
                                return CheckboxListTile(
                                  title: Text(name),
                                  value: checked,
                                  onChanged: (v) {
                                    setStateDialog(() {
                                      if (v == true) {
                                        if (!ids.contains(id)) {
                                          if (ids.length >= 2) {
                                            // show user feedback
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'You can select at most 2 assistants',
                                                ),
                                              ),
                                            );
                                          } else {
                                            ids.add(id);
                                          }
                                        }
                                      } else {
                                        ids.remove(id);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                        ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    // enforce server rule on client too
                    if (ids.length > 2) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('You can select at most 2 assistants'),
                        ),
                      );
                      return;
                    }
                    // apply selection
                    setState(() => _assistantIds = ids);
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Map<String, dynamic> _buildPayload() {
    final loads =
        _loadControllers
            .map(
              (c) => {
                'quantity': int.tryParse(c.text) ?? 0,
                'isFirstLoad': _loadControllers.indexOf(c) == 0,
              },
            )
            .toList();

    return {
      'driverId': _driverId,
      'loads': loads,
      'quantitySold': int.tryParse(_soldController.text) ?? 0,
      'giftQty': int.tryParse(_giftController.text) ?? 0,
      'returnedQty': int.tryParse(_returnedController.text) ?? 0,
      'wasteQty': int.tryParse(_wasteController.text) ?? 0,
      // Send debtAmount (monetary value in GHS). Backend expects debtAmount.
      'debtAmount': double.tryParse(_debtController.text) ?? 0.0,
      'oldDebtPaid': int.tryParse(_oldDebtPaidController.text) ?? 0,
      'assistants': _assistantIds,
    };
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final payload = _buildPayload();

    // Validate loads total vs other totals before submitting
    try {
      final loads = payload['loads'] as List<dynamic>? ?? [];
      final loadsTotal = loads.fold<int>(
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
          await showDialog<void>(
            context: context,
            builder:
                (ctx) => AlertDialog(
                  title: const Text('Totals mismatch'),
                  content: Text(
                    'Loads total: $loadsTotal\nExpected total: $expectedTotal\nDifference: $diff\n$note',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('OK'),
                    ),
                  ],
                ),
          );
        }
        setState(() => _isSaving = false);
        return;
      }
    } catch (_) {
      // If validation fails unexpectedly, continue to attempt submission; server will validate.
    }

    try {
      // If editing an existing report, attempt to update via API
      // Try to determine a report id from the provided prefill. The prefill
      // may use different key names or nesting depending on how it was
      // constructed; be flexible and try several common locations.
      // Resolve a report id (string or numeric) if available. This may be a
      // UUID string (common) or an int. We accept both and pass to the
      // DriverServices which will convert it to string for the URL.
      final dynamic rawId =
          widget.prefillReport != null
              ? (widget.prefillReport!['id'] ??
                  widget.prefillReport!['reportId'])
              : null;

      String? reportIdStr;
      if (rawId != null) {
        if (rawId is String && rawId.isNotEmpty) {
          reportIdStr = rawId;
        } else if (rawId is int || rawId is num) {
          reportIdStr = rawId.toString();
        } else {
          final parsed = rawId.toString();
          if (parsed.isNotEmpty) reportIdStr = parsed;
        }
      }

      if ((reportIdStr == null || reportIdStr.isEmpty) &&
          widget.prefillReport != null) {
        final nested = _extractReportIdFromPrefill(widget.prefillReport!);
        if (nested != null && nested.isNotEmpty) reportIdStr = nested;
      }

      if (reportIdStr != null && reportIdStr.isNotEmpty) {
        try {
          final resp = await DriverServices.supervisorUpdateReport(
            reportIdStr,
            payload,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Report updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, resp);
          return;
        } catch (err) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to update report: ${err.toString()}'),
              ),
            );
            // fall through to return local payload
          }
        }
      }

      // No report id or update failed: return payload locally
      Navigator.pop(context, payload);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // PopScope API has varied across Flutter releases and the callback
    // typing differs between SDK versions. To keep this project working
    // on your current SDK without type errors, fall back to the
    // well-known WillPopScope and suppress the deprecation lint.
    // ignore: deprecated_member_use
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit Driver Report'),
          actions: [
            TextButton(
              onPressed: _isSaving ? null : _onSave,
              child:
                  _isSaving
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Text(
                        'Save',
                        style: TextStyle(color: Colors.white),
                      ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Loads
                const Text(
                  'Loads',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                // Show loading indicator while lookups run
                if (_loadingLookups)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: LinearProgressIndicator(),
                  ),
                // Driver selector and assistants multi-select
                if (!_loadingLookups) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Driver dropdown
                        DropdownButtonFormField<int>(
                          initialValue: _driverId,
                          items: _driverDropdownItems(),
                          decoration: const InputDecoration(
                            labelText: 'Driver',
                          ),
                          onChanged: (v) => setState(() => _driverId = v),
                          validator: (v) {
                            if (v == null) return 'Select a driver';
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        // Assistants selector open dialog
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _assistantIds.isEmpty
                                    ? 'No assistants selected'
                                    : 'Assistants: ${_assistantIds.map((id) => _assistantsById[id] ?? id.toString()).join(', ')}',
                              ),
                            ),
                            TextButton(
                              onPressed:
                                  _assistantsById.isEmpty
                                      ? null
                                      : _showAssistantsDialog,
                              child: const Text('Select Assistants'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                for (int i = 0; i < _loadControllers.length; i++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _loadControllers[i],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: i == 0 ? '1st Load' : 'Load ${i + 1}',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Enter load value';
                            }
                            if (int.tryParse(v) == null) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_loadControllers.length > 1)
                        IconButton(
                          onPressed: () => _removeLoadField(i),
                          icon: const Icon(
                            Icons.remove_circle,
                            color: Colors.red,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                TextButton.icon(
                  onPressed: _addLoadField,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Load'),
                ),

                const SizedBox(height: 12),

                TextFormField(
                  controller: _soldController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity Sold'),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter quantity sold';
                    if (int.tryParse(v) == null) return 'Enter a valid number';
                    return null;
                  },
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _giftController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Gift Quantity'),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _returnedController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Returned Quantity',
                  ),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _wasteController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Waste Quantity',
                  ),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _debtController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Debt Amount (GHS)',
                  ),
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _oldDebtPaidController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Old Debt Paid'),
                ),

                const SizedBox(height: 16),

                // Selected driver/assistants info (readonly here). The actual selection
                // widgets are intentionally omitted to keep this screen focused on
                // prefill + edits. Caller can open selection flows if needed.
                // (Legacy readonly placeholders removed; selection controls above)
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _isSaving ? null : _onSave,
                  child:
                      _isSaving
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Text('Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

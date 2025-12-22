import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:optiflow/services/supervisor_services.dart';
import 'package:optiflow/services/manager_services.dart';

/// Edit Bagger Report Screen
/// This allows a Supervisor to edit a bagging record they previously created.
/// It pre-fills bagsCount and recordDate (if available), warns on unsaved
/// changes, and will call the supervisor update API when saving.
class EditBaggerReportScreen extends StatefulWidget {
  final Map<String, dynamic>? prefillRecord;

  const EditBaggerReportScreen({super.key, this.prefillRecord});

  @override
  State<EditBaggerReportScreen> createState() => _EditBaggerReportScreenState();
}

class _EditBaggerReportScreenState extends State<EditBaggerReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _bagsController = TextEditingController();
  DateTime? _recordDate;
  int? _selectedBaggerId;
  List<Map<String, dynamic>> _baggers = [];
  bool _isSaving = false;
  String? _initialJson;

  @override
  void initState() {
    super.initState();
    _applyPrefill(widget.prefillRecord);
    try {
      _initialJson = jsonEncode(_buildPayload());
    } catch (_) {
      _initialJson = null;
    }
  }

  void _applyPrefill(Map<String, dynamic>? p) {
    if (p == null) return;
    try {
      if (p['bagsCount'] != null) {
        _bagsController.text = p['bagsCount'].toString();
      } else if (p['numberOfBags'] != null) {
        _bagsController.text = p['numberOfBags'].toString();
      }

      // Accept several possible date keys
      final d = p['recordDate'] ?? p['createdAt'] ?? p['date'];
      if (d != null) {
        try {
          _recordDate = d is DateTime ? d : DateTime.parse(d.toString());
        } catch (_) {}
      }
      // preselect bagger if present
      try {
        if (p['bagger'] is Map && p['bagger']['id'] != null) {
          _selectedBaggerId = (p['bagger']['id'] as num).toInt();
        } else if (p['baggerId'] != null) {
          _selectedBaggerId = (p['baggerId'] as num).toInt();
        }
      } catch (_) {}
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load baggers once when the widget is inserted
    _loadBaggers();
  }

  Future<void> _loadBaggers() async {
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

          final byRole = role == 'bagger' || role.contains('bagger');
          final byDept = dept.contains('bagger');
          final byName = name.contains('bagger');

          if (!(byRole || byDept || byName)) continue;

          final id = (base['userId'] ?? base['id']);
          int? intId;
          if (id is int) {
            intId = id;
          } else if (id != null){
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
    } catch (_) {
      // ignore, keep empty
    }
  }

  bool _hasChanges() {
    try {
      final curr = jsonEncode(_buildPayload());
      return curr != (_initialJson ?? '');
    } catch (_) {
      return false;
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges()) return true;
    final res = await showDialog<String?>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Unsaved changes'),
            content: const Text(
              'You have unsaved changes. Save before leaving?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('cancel'),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('discard'),
                child: const Text('Discard'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop('save'),
                child: const Text('Save'),
              ),
            ],
          ),
    );

    if (res == 'save') {
      await _onSave();
      return false;
    }
    if (res == 'discard') return true;
    return false;
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'bagsCount': int.tryParse(_bagsController.text) ?? 0,
      'recordDate': _recordDate?.toIso8601String(),
      if (_selectedBaggerId != null) 'baggerId': _selectedBaggerId,
    };
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final payload = _buildPayload();

    try {
      // Determine record id from prefill
      var rawId =
          widget.prefillRecord != null
              ? (widget.prefillRecord!['id'] ??
                  widget.prefillRecord!['recordId'])
              : null;
      String? idStr;
      if (rawId != null) {
        idStr = rawId.toString();
      }

      if (idStr == null || idStr.isEmpty) {
        // If we cannot determine id, return the payload locally
        Navigator.of(context).pop(payload);
        return;
      }

      final resp = await SupervisorServices.supervisorUpdateBaggingRecord(
        idStr,
        payload,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bagging record updated'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop(resp);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating record: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _bagsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _recordDate ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) setState(() => _recordDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel =
        _recordDate == null
            ? 'Select date'
            : DateFormat('dd MMM yyyy').format(_recordDate!);
    // ignore: deprecated_member_use
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit Bagger Report'),
          actions: [
            TextButton(
              onPressed: _isSaving ? null : _onSave,
              child:
                  _isSaving
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white),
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bagger',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        _baggers.isEmpty
                            ? const SizedBox()
                            : DropdownButtonFormField<int>(
                              initialValue: _selectedBaggerId,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                labelText: 'Select bagger',
                              ),
                              items:
                                  _baggers
                                      .map(
                                        (b) => DropdownMenuItem<int>(
                                          value: b['id'] as int,
                                          child: Text(b['name'].toString()),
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
                        const SizedBox(height: 12),
                        const Text(
                          'Bags Count',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _bagsController,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'Enter number of bags',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Enter number of bags';
                            }
                            final n = int.tryParse(v);
                            if (n == null || n <= 0) {
                              return 'Enter a valid number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Record Date',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: Text(dateLabel)),
                            TextButton(
                              onPressed: _pickDate,
                              child: const Text('Pick'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _isSaving ? null : _onSave,
                  child:
                      _isSaving
                          ? const CircularProgressIndicator(color: Colors.white)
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

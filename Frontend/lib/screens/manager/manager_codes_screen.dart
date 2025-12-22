import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:optiflow/services/manager_services.dart';

class ManagerCodesScreen extends StatefulWidget {
  const ManagerCodesScreen({super.key});

  @override
  State<ManagerCodesScreen> createState() => _ManagerCodesScreenState();
}

class _ManagerCodesScreenState extends State<ManagerCodesScreen> {
  final List<Map<String, dynamic>> _codes = [];
  String _selectedRole = 'EMPLOYEE';
  final TextEditingController _hoursController = TextEditingController(
    text: '24',
  );
  bool _loading = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _loadExistingCodes();
    // update countdowns every 30 seconds
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadExistingCodes() async {
    try {
      final list = await ManagerServices.getScreeningCodes();
      if (mounted) {
        setState(() {
        _codes.clear();
        for (final e in list) {
          _codes.add({
            'id': e['id'],
            'code': '••••••', // raw code not returned by server
            'createdAt': e['createdAt']?.toString() ?? '',
            'expiresAt': e['expiresAt']?.toString() ?? '',
            'targetRole': e['targetRole'],
            'revoked': e['revoked'] ?? false,
          });
        }
        });
      }
    } catch (e) {
      // ignore for now; show user if necessary
    }
  }

  void _generateCode() {
    _generateCodeFromApi();
  }

  Future<void> _generateCodeFromApi() async {
    setState(() => _loading = true);
    try {
      final hours = int.tryParse(_hoursController.text) ?? 24;
      final resp = await ManagerServices.generateScreeningCode(
        expiresInHours: hours,
        targetRole: _selectedRole,
      );

      // resp expected: { message, code, targetRole, expiresAt }
      final raw = resp['code']?.toString() ?? '';
      final expiresAt = resp['expiresAt']?.toString() ?? '';
      final id = resp['id'];

      if (!mounted) return;
      setState(() {
        _codes.insert(0, {
          'id': id,
          'code': raw.isNotEmpty ? raw : '••••••',
          'createdAt': DateTime.now().toIso8601String(),
          'expiresAt': expiresAt,
          'targetRole': resp['targetRole'] ?? _selectedRole,
          'revoked': false,
        });
      });

      // Show dialog with the raw code (since backend only returns raw once)
      if (raw.isNotEmpty) {
        if (!mounted) return;
        await showDialog(
          context: context,
          builder:
              (_) => AlertDialog(
                title: const Text('Screening code generated'),
                content: Text('Code: $raw\nExpires: $expiresAt'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to generate code: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manager Codes'),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
        foregroundColor: const Color(0xFF0066CC),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Generate and view temporary access codes. These codes expire after the specified time.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _loading ? null : _generateCode,
                    icon:
                        _loading
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.add),
                    label: const Text('Generate code'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0066CC),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Total: ${_codes.length}'),
                    Text('Role: $_selectedRole'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                DropdownButton<String>(
                  value: _selectedRole,
                  items: const [
                    DropdownMenuItem(
                      value: 'EMPLOYEE',
                      child: Text('Employee'),
                    ),
                    DropdownMenuItem(
                      value: 'SUPERVISOR',
                      child: Text('Supervisor'),
                    ),
                    DropdownMenuItem(value: 'MANAGER', child: Text('Manager')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedRole = v);
                  },
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _hoursController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Expiry (hrs)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child:
                  _codes.isEmpty
                      ? const Center(child: Text('No codes generated yet.'))
                      : ListView.separated(
                        itemCount: _codes.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, i) {
                          final c = _codes[i];
                          final expiresAt = DateTime.tryParse(
                            c['expiresAt'] ?? '',
                          );
                          final remaining = expiresAt?.difference(
                            DateTime.now(),
                          );
                          final remainingText =
                              (remaining == null)
                                  ? 'Unknown'
                                  : (remaining.isNegative
                                      ? 'Expired'
                                      : '${remaining.inHours}h ${remaining.inMinutes.remainder(60)}m');

                          final bool isRevoked = c['revoked'] == true;
                          final bool isExpired =
                              expiresAt != null &&
                              expiresAt.isBefore(DateTime.now());
                          final bgColor =
                              isRevoked
                                  ? Colors.red.shade50
                                  : isExpired
                                  ? Colors.grey.shade100
                                  : Colors.green.shade50;
                          final statusText =
                              isRevoked
                                  ? 'Revoked'
                                  : (isExpired ? 'Expired' : 'Active');

                          // Only allow visibility toggle and copy for codes with a real raw code
                          final hasRawCode =
                              c['code'] != null &&
                              c['code'] != '••••••' &&
                              c['code'].toString().isNotEmpty;
                          c['_visible'] ??= false;

                          return Container(
                            color: bgColor,
                            child: ListTile(
                              leading: const Icon(
                                Icons.vpn_key,
                                color: Color(0xFF0066CC),
                              ),
                              title:
                                  hasRawCode && c['_visible'] == true
                                      ? Text(c['code'] ?? '')
                                      : Text('••••••'),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${c['targetRole'] ?? ''} • Expires: ${c['expiresAt']?.split('T').first ?? ''} • $remainingText',
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Chip(
                                        label: Text(statusText),
                                        backgroundColor:
                                            isRevoked
                                                ? Colors.red.shade200
                                                : (isExpired
                                                    ? Colors.grey.shade300
                                                    : Colors.green.shade200),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Created: ${c['createdAt']?.split('T').first ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      hasRawCode && c['_visible'] == true
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                    onPressed:
                                        hasRawCode
                                            ? () {
                                              setState(
                                                () =>
                                                    c['_visible'] =
                                                        !(c['_visible'] ==
                                                            true),
                                              );
                                            }
                                            : null,
                                    tooltip:
                                        hasRawCode
                                            ? 'Show/hide code'
                                            : 'Raw code not available',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy),
                                    onPressed:
                                        hasRawCode
                                            ? () async {
                                                final raw = c['code']?.toString() ?? '';
                                                await Clipboard.setData(
                                                  ClipboardData(text: raw),
                                                );
                                                if (!mounted) return;
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Code copied to clipboard',
                                                    ),
                                                  ),
                                                );
                                            }
                                            : null,
                                    tooltip:
                                        hasRawCode
                                            ? 'Copy code'
                                            : 'Raw code not available',
                                  ),
                                  if (c['id'] != null && !isRevoked)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.block,
                                        color: Colors.red,
                                      ),
                                      onPressed: () async {
                                        final confirmed = await showDialog<
                                          bool
                                        >(
                                          context: context,
                                          builder:
                                              (_) => AlertDialog(
                                                title: const Text(
                                                  'Revoke code?',
                                                ),
                                                content: const Text(
                                                  'This will make the code unusable.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed:
                                                        () => Navigator.of(
                                                          context,
                                                        ).pop(false),
                                                    child: const Text('Cancel'),
                                                  ),
                                                  TextButton(
                                                    onPressed:
                                                        () => Navigator.of(
                                                          context,
                                                        ).pop(true),
                                                    child: const Text('Revoke'),
                                                  ),
                                                ],
                                              ),
                                        );
                                        if (confirmed == true) {
                                          try {
                                              await ManagerServices.revokeScreeningCode(
                                                c['id'],
                                              );
                                              if (!mounted) return;
                                              setState(() => c['revoked'] = true);
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text('Code revoked'),
                                                ),
                                              );
                                          } catch (e) {
                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Failed to revoke: $e',
                                                  ),
                                                ),
                                              );
                                          }
                                        }
                                      },
                                    ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_forever,
                                      color: Colors.black54,
                                    ),
                                    onPressed: () async {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder:
                                            (_) => AlertDialog(
                                              title: const Text('Delete code?'),
                                              content: const Text(
                                                'This will permanently delete the code from the system.',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed:
                                                      () => Navigator.of(
                                                        context,
                                                      ).pop(false),
                                                  child: const Text('Cancel'),
                                                ),
                                                TextButton(
                                                  onPressed:
                                                      () => Navigator.of(
                                                        context,
                                                      ).pop(true),
                                                  child: const Text('Delete'),
                                                ),
                                              ],
                                            ),
                                      );
                                      if (confirmed == true) {
                                        try {
                                          await ManagerServices.deleteScreeningCode(
                                            c['id'],
                                          );
                                          if (!mounted) return;
                                          setState(() => _codes.removeAt(i));
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text('Code deleted'),
                                            ),
                                          );
                                        } catch (e) {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Failed to delete: $e',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:optiflow/services/backlog_service.dart';

class ManagerBacklogReviewScreen extends StatefulWidget {
  const ManagerBacklogReviewScreen({super.key});

  @override
  State<ManagerBacklogReviewScreen> createState() =>
      _ManagerBacklogReviewScreenState();
}

class _ManagerBacklogReviewScreenState
    extends State<ManagerBacklogReviewScreen> {
  List<Map<String, dynamic>> _requests = [];
  bool _loading = false;
  // Pagination
  int _page = 1;
  final int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
  final res = await BacklogService.listRequests();
      // Ensure descending order (newest first). Prefer requestedAt, fallback to id.
      res.sort((a, b) {
        final aKey = a['requestedAt'] ?? a['createdAt'] ?? a['id'] ?? 0;
        final bKey = b['requestedAt'] ?? b['createdAt'] ?? b['id'] ?? 0;
        try {
          final aDt =
              aKey is String
                  ? DateTime.parse(aKey)
                  : aKey is int
                  ? DateTime.fromMillisecondsSinceEpoch(aKey)
                  : null;
          final bDt =
              bKey is String
                  ? DateTime.parse(bKey)
                  : bKey is int
                  ? DateTime.fromMillisecondsSinceEpoch(bKey)
                  : null;
          if (aDt != null && bDt != null) return bDt.compareTo(aDt);
        } catch (_) {}
        return (bKey as dynamic).compareTo(aKey as dynamic);
      });

      // Apply client-side pagination
  final start = 0;
  final end = (_page * _pageSize).clamp(0, res.length);
  if (mounted) setState(() => _requests = res.sublist(start, end));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _grant(int id) async {
    final durationController = TextEditingController();
    final maxReportsController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final res = await showDialog<bool?>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Grant Access'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Duration (hours)',
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Enter duration in hours';
                      }
                      if (int.tryParse(v) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 8),
                  TextFormField(
                    controller: maxReportsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max Reports (optional)',
                    ),
                    validator: (v) {
                      if (v != null &&
                          v.isNotEmpty &&
                          int.tryParse(v) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final duration = int.parse(durationController.text);
                  final maxReports =
                      maxReportsController.text.isNotEmpty
                          ? int.parse(maxReportsController.text)
                          : null;
                  try {
                    await BacklogService.grantRequest(
                      id,
                      durationHours: duration,
                      maxReports: maxReports,
                    );
                    Navigator.of(ctx).pop(true);
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to grant: $e')),
                      );
                    }
                  }
                },
                child: const Text('Grant'),
              ),
            ],
          ),
    );

    if (res == true) _fetch();
  }

  Future<void> _reject(int id) async {
    try {
      await BacklogService.rejectRequest(id);
      _fetch();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to reject: $e')));
      }
    }
  }

  Widget _buildRow(Map<String, dynamic> r) {
    final id = r['id'];
    String supervisor = 'Unknown';
    try {
      if (r['supervisor'] != null) {
        final s = r['supervisor'];
        if (s is Map) {
          supervisor = (s['name'] ?? s['email'] ?? 'Unknown').toString();
        } else if (s is String) {
          supervisor = s;
        }
      }
    } catch (err) {
      // Debug: log problematic row
      // ignore: avoid_print
      print(
        'Failed to extract supervisor from backlog request: $err -- row: $r',
      );
    }
    final start =
        r['startDate'] != null
            ? DateFormat('yyyy-MM-dd').format(DateTime.parse(r['startDate']))
            : '-';
    final end =
        r['endDate'] != null
            ? DateFormat('yyyy-MM-dd').format(DateTime.parse(r['endDate']))
            : '-';
    final reportType = (r['reportType'] ?? r['type'] ?? 'N/A').toString();
    final status = r['status'] ?? 'PENDING';
    final note = r['note'] ?? '';

    // Determine status color
    Color statusColor;
    switch (status.toString().toUpperCase()) {
      case 'GRANTED':
        statusColor = Colors.green;
        break;
      case 'REJECTED':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.orange;
    }

    return Card(
      child: ListTile(
        onTap: () => _showDetails(r),
        title: Row(
          children: [
            Expanded(child: Text('Request #$id')),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: (0.12 * 255).toDouble()),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                status.toString().toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Supervisor: $supervisor'),
            Text('Report Type: $reportType'),
            Text('Range: $start → $end'),
            if (note.isNotEmpty) Text('Note: $note'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                Icons.check,
                color:
                    status.toString().toUpperCase() == 'PENDING'
                        ? Colors.green
                        : Colors.grey,
              ),
              onPressed:
                  status.toString().toUpperCase() == 'PENDING'
                      ? () => _grant(id)
                      : null,
              tooltip:
                  status.toString().toUpperCase() == 'PENDING'
                      ? 'Grant'
                      : 'Disabled',
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                color:
                    status.toString().toUpperCase() == 'PENDING'
                        ? Colors.red
                        : Colors.grey,
              ),
              onPressed:
                  status.toString().toUpperCase() == 'PENDING'
                      ? () => _reject(id)
                      : null,
              tooltip:
                  status.toString().toUpperCase() == 'PENDING'
                      ? 'Reject'
                      : 'Disabled',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDetails(Map<String, dynamic> r) async {
    final id = r['id'];
    final supervisor =
        r['supervisor'] is Map
            ? (r['supervisor']['name'] ?? r['supervisor']['email'])
            : r['supervisor'] ?? 'Unknown';
    final start = _formatDate(r['startDate']);
    final end = _formatDate(r['endDate']);
    final reportType = (r['reportType'] ?? r['type'] ?? 'N/A').toString();
    final status = r['status'] ?? 'PENDING';
    final note = r['note'] ?? '';
    final requestedAt = _formatDate(r['requestedAt'] ?? r['createdAt']);

    await showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Request #$id'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Supervisor: $supervisor',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Range: $start → $end'),
                  const SizedBox(height: 6),
                  Text('Type: $reportType'),
                  const SizedBox(height: 6),
                  Text('Status: ${status.toString().toUpperCase()}'),
                  const SizedBox(height: 6),
                  if (note.isNotEmpty) ...[
                    Text('Note: $note'),
                    const SizedBox(height: 3),
                  ],
                  Text('Requested At: $requestedAt'),
                  const SizedBox(height: 10),
                  if (r['manager'] != null)
                    Text(
                      'Manager: ${r['manager']['name'] ?? r['manager']['email'] ?? r['manager']}',
                      style:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ) ??
                          const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                    ),
                  if (r['grantedAt'] != null)
                    Text('Granted At: ${_formatDate(r['grantedAt'])}'),
                  if (r['expiresAt'] != null)
                    Text('Expires At: ${_formatDate(r['expiresAt'])}'),
                  if (r['maxReports'] != null)
                    Text('Max Reports: ${r['maxReports']}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  Widget _buildLoadMore() {
    // Show Load more if there may be more items (we only know by comparing to pageSize)
    if (_requests.length < _page * _pageSize) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: ElevatedButton(
          onPressed: () {
            setState(() => _page += 1);
            _fetch();
          },
          child: const Text('Load more'),
        ),
      ),
    );
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';
    try {
      DateTime dt;
      if (value is DateTime) {
        dt = value;
      } else if (value is int) {
        // assume milliseconds since epoch
        dt = DateTime.fromMillisecondsSinceEpoch(value);
      } else if (value is String) {
        dt = DateTime.parse(value);
      } else {
        return value.toString();
      }
      // If time is midnight, show only date, else show date and time
      final timePart =
          (dt.hour == 0 && dt.minute == 0 && dt.second == 0)
              ? ''
              : ' ${DateFormat.Hm().format(dt)}';
      return DateFormat('MMM d, yyyy').format(dt) + timePart;
    } catch (_) {
      return value.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backlog Requests')),
      body: SafeArea(
        child:
            _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                  onRefresh: _fetch,
                  child: ListView.builder(
                    itemCount: _requests.length + 1,
                    itemBuilder: (c, i) {
                      if (i < _requests.length) return _buildRow(_requests[i]);
                      return _buildLoadMore();
                    },
                  ),
                ),
      ),
    );
  }
}

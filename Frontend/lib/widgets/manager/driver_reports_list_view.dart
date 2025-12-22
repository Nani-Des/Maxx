import 'package:flutter/material.dart';

/// Local helpers for deriving and rendering report approval status.
String _deriveStatusFrom(Map? m) {
  if (m == null) return 'PENDING';
  try {
    final approved = m['approved'];
    if (approved == null) return 'PENDING';
    if (approved is bool) return approved ? 'APPROVED' : 'REJECTED';
    if (m['status'] != null) return m['status'].toString().toUpperCase();
  } catch (_) {}
  return 'PENDING';
}

Widget _statusChip(String status) {
  Color color;
  switch (status) {
    case 'APPROVED':
      color = Colors.green;
      break;
    case 'REJECTED':
      color = Colors.red;
      break;
    default:
      color = Colors.orange;
  }
  return Chip(
    label: Text(status),
    backgroundColor: color.withAlpha((0.12 * 255).round()),
    labelStyle: TextStyle(color: color),
  );
}

/// Renders driver reports list. Each report should at least have: id, reportDate, quantitySold, driver (with name)

/// Renders driver reports list. Each report should at least have: id, reportDate, quantitySold, driver (with name)
class DriverReportsListView extends StatelessWidget {
  final List<Map<String, dynamic>> reports;
  final bool loading;
  final ValueChanged<Map<String, dynamic>>? onSelect; // returns selected report

  const DriverReportsListView({
    super.key,
    required this.reports,
    this.loading = false,
    this.onSelect,
  });

  String _formatDate(String? iso) {
    if (iso == null) return 'Unknown date';
    try {
      final dt = DateTime.parse(iso);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (reports.isEmpty) return const Center(child: Text('No reports found'));

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = reports[i];
        final driver =
            r['driver'] is Map ? r['driver'] as Map<String, dynamic> : null;
        final driverName = driver?['name'] ?? driver?['fullName'] ?? 'Unknown';
        final qty =
            r['quantitySold']?.toString() ?? r['amountSold']?.toString() ?? '0';
        final dateStr = _formatDate(r['reportDate']?.toString());

        final status = _deriveStatusFrom(r);
        return ListTile(
          leading: const Icon(Icons.report, color: Color(0xFF0066CC)),
          title: Row(
            children: [
              Expanded(child: Text('Driver: $driverName')),
              const SizedBox(width: 8),
              _statusChip(status),
            ],
          ),
          subtitle: Text('Sold: $qty • $dateStr'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 14),
          onTap: () {
            // If the caller provided an onSelect callback, prefer that and
            // do NOT show the built-in dialog here (prevents double dialogs).
            if (onSelect != null) {
              onSelect!(r);
              return;
            }

            // Fallback: show the built-in dialog when no onSelect handler is present
            showDialog(
              context: context,
              builder:
                  (ctx) => AlertDialog(
                    title: Text('Report ${r['id'] ?? ''}'),
                    content: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // show status at top of dialog
                          Row(children: [_statusChip(status)]),
                          const SizedBox(height: 8),
                          Text('Driver: $driverName'),
                          const SizedBox(height: 8),
                          Text('Date: $dateStr'),
                          const SizedBox(height: 8),
                          Text('Quantity Sold: $qty'),
                          const SizedBox(height: 8),
                          Text('Gift Qty: ${r['giftQty'] ?? 0}'),
                          const SizedBox(height: 8),
                          Text('Returned: ${r['returnedQty'] ?? 0}'),
                          const SizedBox(height: 8),
                          Text('Waste: ${r['wasteQty'] ?? 0}'),
                          const SizedBox(height: 8),
                          Text(
                            'Debt Amount: GHS${(r['debtAmount'] is num) ? (r['debtAmount'] as num).toStringAsFixed(2) : (r['debtAmount']?.toString() ?? '0.00')}',
                          ),
                          const SizedBox(height: 8),
                          if (r['loads'] is List)
                            Text('Loads: ${(r['loads'] as List).length}'),
                        ],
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
          },
        );
      },
    );
  }
}

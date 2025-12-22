import 'package:flutter/material.dart';

const Color _primaryColor = Color(0xFF0066CC);

/// Renders bagger reports list. Each record should have: id, recordDate, bagsCount, bagger (with name)
class BaggerReportsListView extends StatelessWidget {
  final List<Map<String, dynamic>> reports;
  final bool loading;
  final ValueChanged<Map<String, dynamic>>? onSelect;

  const BaggerReportsListView({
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
    if (reports.isEmpty) {
      return const Center(child: Text('No bagging records found'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = reports[i];
        final bagger =
            r['bagger'] is Map ? r['bagger'] as Map<String, dynamic> : null;
        final baggerName = bagger?['name'] ?? bagger?['fullName'] ?? 'Unknown';
        final bags = r['bagsCount']?.toString() ?? '0';
        final dateStr = _formatDate(r['recordDate']?.toString());

        final status =
            (r['approved'] == null)
                ? 'PENDING'
                : ((r['approved'] == true) ? 'APPROVED' : 'REJECTED');

        return ListTile(
          leading: const Icon(Icons.inventory_2_outlined, color: _primaryColor),
          title: Row(
            children: [
              Expanded(child: Text('Bagger: $baggerName')),
              const SizedBox(width: 8),
              Chip(
                label: Text(status),
                backgroundColor:
                    status == 'APPROVED'
                        ? Colors.green
                        : (status == 'REJECTED' ? Colors.red : Colors.orange),
              ),
            ],
          ),
          subtitle: Text('Bags: $bags • $dateStr'),
          trailing: const Icon(Icons.arrow_forward_ios, size: 14),
          onTap: () {
            if (onSelect != null) {
              onSelect!(r);
              return;
            }

            showDialog(
              context: context,
              builder:
                  (ctx) => AlertDialog(
                    title: Text('Bagging Record ${r['id'] ?? ''}'),
                    content: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Chip(
                                label: Text(status),
                                backgroundColor:
                                    status == 'APPROVED'
                                        ? Colors.green
                                        : (status == 'REJECTED'
                                            ? Colors.red
                                            : Colors.orange),
                              ),
                              if (r['isBacklogged'] == true) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text('Backlogged', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Bagger: $baggerName'),
                          const SizedBox(height: 6),
                          Text('Email: ${bagger?['email']?.toString() ?? 'N/A'}'),
                          const SizedBox(height: 8),
                          Text('Date: $dateStr'),
                          const SizedBox(height: 8),
                          Text('Bags Collected: $bags'),
                          const SizedBox(height: 8),
                          Text(
                            'Created By: ${r['createdBy']?['name'] ?? r['createdById'] ?? 'N/A'}',
                          ),
                          const SizedBox(height: 8),
                          if (r['approvalReason'] != null)
                            Text('Approval Reason: ${r['approvalReason']}'),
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

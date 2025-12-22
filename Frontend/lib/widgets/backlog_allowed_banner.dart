import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BacklogAllowedBanner extends StatelessWidget {
  final Map<String, dynamic>? backlogRequest;
  final dynamic used;
  final EdgeInsetsGeometry padding;

  const BacklogAllowedBanner({
    super.key,
    required this.backlogRequest,
    this.used,
    this.padding = const EdgeInsets.only(bottom: 12.0),
  });

  String _formatDate(dynamic raw) {
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw.toString());
      return DateFormat('yyyy-MM-dd').format(dt);
    } catch (_) {
      return raw.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (backlogRequest == null) return const SizedBox.shrink();
    final id = backlogRequest?['id']?.toString() ?? '';
    final expires = _formatDate(backlogRequest?['expiresAt']);
    final maxReports = backlogRequest?['maxReports']?.toString();
    final usedStr = used?.toString();

    final details = <String>[];
    if (expires.isNotEmpty) details.add('expires $expires');
    if (maxReports != null) details.add('max $maxReports');
    if (usedStr != null) details.add('used $usedStr');

    return Padding(
      padding: padding,
      child: Card(
        color: Colors.green[50],
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Backfill allowed — Request #$id${details.isNotEmpty ? ' (${details.join(', ')})' : ''}',
                  style: const TextStyle(color: Colors.green),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

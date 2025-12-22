import 'package:flutter/material.dart';

class AnnouncementDetailDialog extends StatelessWidget {
  final Map<String, dynamic> announcement;
  final bool showAudiences; // if false, don't render audience chips

  const AnnouncementDetailDialog({super.key, required this.announcement, this.showAudiences = true});

  String _formatDate(String? iso) {
    if (iso == null) return '';
    try {
      final d = DateTime.tryParse(iso) ?? DateTime.now();
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = announcement['title'] ?? '';
    final content = announcement['content'] ?? '';
    final createdAt = _formatDate(announcement['createdAt']?.toString());
    final expiresAt = _formatDate(announcement['expiresAt']?.toString());
    final audiences = (announcement['audiences'] is List)
        ? List<Map<String, dynamic>>.from(announcement['audiences']).map((a) => a['audience']?.toString() ?? '').toList()
        : <String>[];

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
          maxWidth: MediaQuery.of(context).size.width * 0.9,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(content, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 16),
                if (expiresAt.isNotEmpty)
                  Text('Expires: $expiresAt', style: TextStyle(color: Colors.grey[600])),
                const SizedBox(height: 8),
                Text('Posted: $createdAt', style: TextStyle(color: Colors.grey[600])),
                const SizedBox(height: 12),
                if (showAudiences && audiences.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    children: audiences.map((a) => Chip(label: Text(a), backgroundColor: Colors.blue[50])).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

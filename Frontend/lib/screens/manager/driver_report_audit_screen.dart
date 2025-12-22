import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/manager_services.dart';

class DriverReportAuditScreen extends StatefulWidget {
  const DriverReportAuditScreen({super.key});

  @override
  State<DriverReportAuditScreen> createState() => _DriverReportAuditScreenState();
}

class _DriverReportAuditScreenState extends State<DriverReportAuditScreen> {
  final List<Map<String, dynamic>> _items = [];
  bool _loading = false;
  bool _loadingMore = false;
  int _skip = 0;
  final int _take = 25;
  int _totalCount = 0;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() => _loading = true);
    try {
      final body = await ManagerServices.getDriverReportAudits(skip: 0, take: _take);
      setState(() {
        _items.clear();
        final rows = List<Map<String, dynamic>>.from(body['items'] ?? []);
        _items.addAll(rows);
        _totalCount = body['totalCount'] ?? rows.length;
        _skip = _items.length;
      });
    } catch (e) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.showSnackBar(SnackBar(content: Text('Failed to load audits: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _items.length >= _totalCount) return;
    setState(() => _loadingMore = true);
    try {
      final body = await ManagerServices.getDriverReportAudits(skip: _skip, take: _take);
      final rows = List<Map<String, dynamic>>.from(body['items'] ?? []);
      setState(() {
        _items.addAll(rows);
        _skip = _items.length;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load more: $e')));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _showDetails(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (ctx) {
        final createdAt = item['createdAt'];
        final created = createdAt != null ? DateTime.tryParse(createdAt.toString()) : null;
        final when = created != null ? DateFormat.yMd().add_jm().format(created) : 'unknown';
        Widget buildKeyValue(String k, String v) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                      width: 120,
                      child: Text(
                        '$k:',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      )),
                  Expanded(child: Text(v)),
                ],
              ),
            );

        Widget renderMeta(dynamic meta) {
          if (meta == null) return const Text('—');
          if (meta is String) return Text(meta);
          if (meta is List) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: meta.map<Widget>((m) {
                final map = m is Map ? m : {'value': m.toString()};
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: map.entries.map<Widget>((e) {
                        return buildKeyValue(e.key.toString(), e.value?.toString() ?? '');
                      }).toList(),
                    ),
                  ),
                );
              }).toList(),
            );
          }

          if (meta is Map) {
            final children = <Widget>[];
            // Render known keys first
            if (meta.containsKey('driverName')) {
              children.add(buildKeyValue('Driver', meta['driverName']?.toString() ?? ''));
            }
            if (meta.containsKey('performedByRole')) {
              children.add(buildKeyValue('Performed by role', meta['performedByRole']?.toString() ?? ''));
            }
            if (meta.containsKey('approvedAt')) {
              children.add(buildKeyValue('Action time', meta['approvedAt']?.toString() ?? ''));
            }

            // Generic key rendering for remaining keys
            meta.forEach((k, v) {
              if (['driverName', 'performedByRole', 'approvedAt'].contains(k)) return;
              if (k == 'assistants' && v is List) {
                children.add(const SizedBox(height: 8));
                children.add(const Text('Assistants', style: TextStyle(fontWeight: FontWeight.bold)));
                children.add(const SizedBox(height: 6));
                children.add(Column(
                  children: v.map<Widget>((a) {
                    final name = (a is Map) ? (a['name'] ?? 'Unknown') : a.toString();
                    final dept = (a is Map) ? (a['department'] ?? '') : '';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_outline, size: 20),
                      title: Text(name.toString()),
                      subtitle: dept != null && dept.toString().isNotEmpty ? Text(dept.toString()) : null,
                    );
                  }).toList(),
                ));
              } else if (v is Map) {
                children.add(const SizedBox(height: 8));
                children.add(Text(k.toString(), style: const TextStyle(fontWeight: FontWeight.bold)));
                children.add(const SizedBox(height: 6));
                children.add(Column(
                  children: v.entries.map<Widget>((e) => buildKeyValue(e.key.toString(), e.value?.toString() ?? '')).toList(),
                ));
              } else if (v is List) {
                children.add(buildKeyValue(k.toString(), v.map((e) => e.toString()).join(', ')));
              } else {
                children.add(buildKeyValue(k.toString(), v?.toString() ?? ''));
              }
            });

            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
          }

          return Text(meta.toString());
        }

        return AlertDialog(
          title: const Text('Audit details'),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Chip(
                        label: Text(item['action']?.toString() ?? 'N/A'),
                        backgroundColor: Colors.blue.shade50,
                      ),
                      const SizedBox(width: 12),
                      Text('When: $when', style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  buildKeyValue('Performed by', item['performedByUser'] != null ? (item['performedByUser']['name'] ?? item['performedByUser']['email'] ?? 'system') : 'system'),
                  if (item['reason'] != null) ...[
                    const SizedBox(height: 8),
                    Text('Reason', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red.shade700)),
                    const SizedBox(height: 4),
                    Text(item['reason'].toString()),
                  ],
                  const SizedBox(height: 12),
                  const Text('Meta', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  renderMeta(item['meta']),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          ],
        );
      },
    );
  }

  Future<void> _onRefresh() async => _loadInitial();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Report Audit'),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
        foregroundColor: const Color(0xFF0066CC),
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 120),
                      Center(child: Text('No audit records found')),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _items.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      if (index == _items.length) {
                        if (_items.length >= _totalCount) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Center(child: Text('End of records')),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Center(
                            child: _loadingMore
                                ? const CircularProgressIndicator()
                                : ElevatedButton(
                                    onPressed: _loadMore, child: const Text('Load more')),
                          ),
                        );
                      }

                      final item = _items[index];
                      final when = item['createdAt'] != null
                          ? (DateTime.tryParse(item['createdAt'].toString()))
                          : null;
                      final subtitle = when != null ? DateFormat.yMd().add_jm().format(when) : '';

                      return ListTile(
                        title: Text('${item['action'] ?? 'action'}'),
                        subtitle: Text('${item['performedByUser'] != null ? item['performedByUser']['name'] ?? item['performedByUser']['email'] : 'system'} • $subtitle'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showDetails(item),
                      );
                    },
                  ),
      ),
    );
  }
}

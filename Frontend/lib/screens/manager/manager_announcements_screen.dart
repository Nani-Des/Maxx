import 'package:flutter/material.dart';
import 'package:optiflow/services/announcement_service.dart';
import 'package:optiflow/widgets/announcement_detail_dialog.dart';

class ManagerAnnouncementsScreen extends StatefulWidget {
  const ManagerAnnouncementsScreen({super.key});

  @override
  State<ManagerAnnouncementsScreen> createState() =>
      _ManagerAnnouncementsScreenState();
}

class _ManagerAnnouncementsScreenState
    extends State<ManagerAnnouncementsScreen> {
  List<Map<String, dynamic>> _announcements = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAnnouncements();
  }

  Future<void> _fetchAnnouncements() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await AnnouncementService.getAnnouncements();

      if (!mounted) return;

      if (response['status'] == 'Success' || response['status'] == 'success') {
        setState(() {
          _announcements = List<Map<String, dynamic>>.from(
            response['data'] ?? [],
          );
          _isLoading = false;
        });
      } else {
        throw Exception('Failed to load announcements: ${response['message']}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _announcements = [];
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading announcements: $e')),
      );
    }
  }

  Future<void> _deleteAnnouncement(int id) async {
    try {
      await AnnouncementService.deleteAnnouncement(id);
      await _fetchAnnouncements();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting announcement: $e')),
      );
    }
  }

  void _showCreateAnnouncementDialog() {
    showDialog(
      context: context,
      builder: (context) => const AnnouncementDialog(),
    ).then((created) {
      if (created == true) {
        _fetchAnnouncements();
      }
    });
  }

  void _showEditAnnouncementDialog(Map<String, dynamic> announcement) {
    showDialog(
      context: context,
      builder: (context) => AnnouncementDialog(announcement: announcement),
    ).then((updated) {
      if (updated == true) {
        _fetchAnnouncements();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0066CC),
        title: const Text('Announcements'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchAnnouncements,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateAnnouncementDialog,
        backgroundColor: const Color(0xFF0066CC),
        child: const Icon(Icons.add),
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _announcements.isEmpty
              ? const Center(child: Text('No announcements yet'))
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _announcements.length,
                itemBuilder: (context, index) {
                  final announcement = _announcements[index];
                  final audiences =
                      List<Map<String, dynamic>>.from(
                        announcement['audiences'] ?? [],
                      ).map((a) => a['audience'] as String).toList();

                  return GestureDetector(
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AnnouncementDetailDialog(announcement: announcement),
                    ),
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    announcement['title'] ?? '',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _showEditAnnouncementDialog(announcement);
                                    } else if (value == 'delete') {
                                      _deleteAnnouncement(announcement['id']);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit, size: 20),
                                          SizedBox(width: 8),
                                          Text('Edit'),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete,
                                            size: 20,
                                            color: Colors.red,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Delete',
                                            style: TextStyle(
                                              color: Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(announcement['content'] ?? ''),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              children: audiences
                                  .map((audience) => Chip(
                                        label: Text(audience),
                                        backgroundColor: Colors.blue[50],
                                      ))
                                  .toList(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Posted ${_formatDate(DateTime.parse(announcement['createdAt']))}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class AnnouncementDialog extends StatefulWidget {
  final Map<String, dynamic>? announcement;

  const AnnouncementDialog({super.key, this.announcement});

  @override
  State<AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<AnnouncementDialog> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  DateTime? _expiresAt;
  Set<String> _selectedAudiences = {'EMPLOYEE'};

  @override
  void initState() {
    super.initState();
    if (widget.announcement != null) {
      _titleController.text = widget.announcement!['title'] ?? '';
      _contentController.text = widget.announcement!['content'] ?? '';
      _expiresAt =
          widget.announcement!['expiresAt'] != null
              ? DateTime.parse(widget.announcement!['expiresAt'])
              : null;
      _selectedAudiences = Set<String>.from(
        List<Map<String, dynamic>>.from(
          widget.announcement!['audiences'] ?? [],
        ).map((a) => a['audience'] as String),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _selectExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() => _expiresAt = picked);
    }
  }

  Future<void> _saveAnnouncement() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final data = {
        'title': _titleController.text,
        'content': _contentController.text,
        'expiresAt': _expiresAt?.toIso8601String(),
        'audiences': _selectedAudiences.toList(),
      };

      if (widget.announcement != null) {
        await AnnouncementService.updateAnnouncement(
          widget.announcement!['id'],
          data,
        );
      } else {
        await AnnouncementService.createAnnouncement(data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.announcement != null
                ? 'Announcement updated successfully'
                : 'Announcement created successfully',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.announcement != null
                        ? 'Edit Announcement'
                        : 'Create Announcement',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a title';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contentController,
                    decoration: const InputDecoration(
                      labelText: 'Content',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 5,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter content';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Target Audience:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Employees'),
                        selected: _selectedAudiences.contains('EMPLOYEE'),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedAudiences.add('EMPLOYEE');
                            } else if (_selectedAudiences.length > 1) {
                              _selectedAudiences.remove('EMPLOYEE');
                            }
                          });
                        },
                      ),
                      FilterChip(
                        label: const Text('Customers'),
                        selected: _selectedAudiences.contains('CUSTOMER'),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedAudiences.add('CUSTOMER');
                            } else if (_selectedAudiences.length > 1) {
                              _selectedAudiences.remove('CUSTOMER');
                            }
                          });
                        },
                      ),
                      // Supervisors audience
                      FilterChip(
                        label: const Text('Supervisors'),
                        selected: _selectedAudiences.contains('SUPERVISOR'),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedAudiences.add('SUPERVISOR');
                            } else if (_selectedAudiences.length > 1) {
                              _selectedAudiences.remove('SUPERVISOR');
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    title: Text(
                      _expiresAt != null
                          ? 'Expires on: ${_formatDate(_expiresAt!)}'
                          : 'No expiration date',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: _selectExpiryDate,
                        ),
                        if (_expiresAt != null)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _expiresAt = null),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _saveAnnouncement,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0066CC),
                        ),
                        child: Text(
                          widget.announcement != null ? 'Update' : 'Create',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

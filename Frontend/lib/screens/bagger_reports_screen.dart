import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/widgets/manager/bagger_reports_list_view.dart';

// Local UI constants
const Color _primaryColor = Color(0xFF0066CC);

String _formatHumanDate(dynamic input) {
  if (input == null) return 'N/A';
  DateTime? dt;
  if (input is DateTime) {
    dt = input;
  } else if (input is int) {
    dt = DateTime.fromMillisecondsSinceEpoch(input);
  } else if (input is String) {
    dt = DateTime.tryParse(input);
  }
  if (dt == null) return input.toString();
  return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}

class BaggerReportsScreen extends StatefulWidget {
  const BaggerReportsScreen({super.key});

  @override
  State<BaggerReportsScreen> createState() => _BaggerReportsScreenState();
}

class _BaggerReportsScreenState extends State<BaggerReportsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _filteredReports = [];

  // Filters
  final TextEditingController _baggerFilterController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  String _sortOrder = 'desc'; // 'asc' or 'desc'
  bool _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final list = await ManagerServices.getBaggerReports(take: 200);
      if (!mounted) return;
      setState(() {
        _reports = list;
        _filteredReports = List<Map<String, dynamic>>.from(list);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reports = [];
        _filteredReports = [];
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _baggerFilterController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final nameFilter = _baggerFilterController.text.trim().toLowerCase();
    List<Map<String, dynamic>> result = [];
    for (final r in _reports) {
      String baggerName = '';
      try {
        if (r['bagger'] is Map) {
          baggerName =
              (r['bagger']['name'] ?? r['bagger']['email'] ?? '').toString();
        } else {
          baggerName = (r['bagger']?.toString() ?? '');
        }
      } catch (_) {
        baggerName = '';
      }
      if (nameFilter.isNotEmpty &&
          !baggerName.toLowerCase().contains(nameFilter)) {
        continue;
      }

      // date range
      if (_startDate != null || _endDate != null) {
        DateTime dt = DateTime.fromMillisecondsSinceEpoch(0);
        try {
          if (r['recordDate'] != null) {
            dt = DateTime.parse(r['recordDate'].toString());
          }
        } catch (_) {}
        if (_startDate != null &&
            dt.isBefore(
              DateTime(_startDate!.year, _startDate!.month, _startDate!.day),
            )) {
          continue;
        }
        if (_endDate != null &&
            dt.isAfter(
              DateTime(_endDate!.year, _endDate!.month, _endDate!.day)
                  .add(const Duration(days: 1))
                  .subtract(const Duration(seconds: 1)),
            )) {
          continue;
        }
      }

      result.add(r);
    }

    result.sort((a, b) {
      double aVal = 0;
      double bVal = 0;
      try {
        final av = a['bagsCount'];
        if (av is num) {
          aVal = av.toDouble();
        } else if (av is String) {
          aVal = double.tryParse(av) ?? 0;
        }
      } catch (_) {}
      try {
        final bv = b['bagsCount'];
        if (bv is num) {
          bVal = bv.toDouble();
        } else if (bv is String) {
          bVal = double.tryParse(bv) ?? 0;
        }
      } catch (_) {}
      if (_sortOrder == 'asc') return aVal.compareTo(bVal);
      return bVal.compareTo(aVal);
    });

    setState(() => _filteredReports = result);
  }

  void _clearFilters() {
    _baggerFilterController.clear();
    _startDate = null;
    _endDate = null;
    _sortOrder = 'desc';
    setState(
      () => _filteredReports = List<Map<String, dynamic>>.from(_reports),
    );
  }

  void _showDetailsDialog(Map<String, dynamic> r) {
    final status =
        (r['approved'] == null)
            ? 'PENDING'
            : ((r['approved'] == true) ? 'APPROVED' : 'REJECTED');
    showDialog(
      context: context,
      builder: (ctx) {
        final bagger =
            r['bagger'] is Map ? r['bagger'] as Map<String, dynamic> : null;
        final baggerName = bagger?['name'] ?? bagger?['email'] ?? 'N/A';
        final phone =
            (bagger?['phone']?.toString() ??
                bagger?['employeeProfile']?['phone']?.toString() ??
                bagger?['user']?['phone']?.toString() ??
                '');
        final createdMap =
            r['createdBy'] is Map
                ? r['createdBy'] as Map<String, dynamic>
                : null;
        final createdEmail = createdMap?['email']?.toString() ?? '';
        final createdName = createdMap?['name']?.toString() ?? '';
        final createdDept =
            createdMap?['employeeProfile']?['department']?.toString() ?? '';
        final createdPhone =
            createdMap?['employeeProfile']?['phone']?.toString() ??
            createdMap?['phone']?.toString() ??
            '';
        final bags = r['bagsCount']?.toString() ?? '0';
        final recordDate = _formatHumanDate(r['recordDate']);

        return AlertDialog(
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
                              ? Colors.green.shade100
                              : (status == 'REJECTED'
                                  ? Colors.red.shade100
                                  : Colors.orange.shade100),
                    ),
                    if (r['isBacklogged'] == true) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Backlogged',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Bagger: $baggerName',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text('Email: ${bagger?['email']?.toString() ?? 'N/A'}'),
                const SizedBox(height: 6),
                Text('Phone: ${phone.isNotEmpty ? phone : 'N/A'}'),
                const SizedBox(height: 8),
                Text('Bags Collected: $bags'),
                const SizedBox(height: 8),
                Text('Record Date: $recordDate'),
                const SizedBox(height: 12),
                Text(
                  'Created By',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person, size: 16, color: _primaryColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              createdName.isNotEmpty ? createdName : 'N/A',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.email, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              createdEmail.isNotEmpty ? createdEmail : 'N/A',
                              style: TextStyle(color: Colors.grey.shade800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.phone, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(createdPhone.isNotEmpty ? createdPhone : 'N/A'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.apartment, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(createdDept.isNotEmpty ? createdDept : 'N/A'),
                        ],
                      ),
                    ],
                  ),
                ),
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bagging Records'),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: _primaryColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: _primaryColor),
            onPressed: _fetchReports,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 1,
              child: ExpansionTile(
                title: const Text(
                  'Filters',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                initiallyExpanded: _filtersExpanded,
                onExpansionChanged: (v) => setState(() => _filtersExpanded = v),
                childrenPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: 6,
                      left: 4,
                      right: 4,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TextField(
                                    controller: _baggerFilterController,
                                    decoration: const InputDecoration(
                                      labelText: 'Bagger name',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Builder(
                                    builder: (_) {
                                      // Sum of bags in the currently filtered set
                                      int filteredSum = 0;
                                      try {
                                        for (final rr in _filteredReports) {
                                          final bv = rr['bagsCount'];
                                          if (bv is num) {
                                            filteredSum += bv.toInt();
                                          } else if (bv is String) {
                                            filteredSum +=
                                                int.tryParse(bv) ?? 0;
                                          }
                                        }
                                      } catch (_) {}
                                      // Sum of bags across all reports
                                      int totalSum = 0;
                                      try {
                                        for (final rr in _reports) {
                                          final bv = rr['bagsCount'];
                                          if (bv is num) {
                                            totalSum += bv.toInt();
                                          } else if (bv is String) {
                                            totalSum += int.tryParse(bv) ?? 0;
                                          }
                                        }
                                      } catch (_) {}

                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Total bags: $filteredSum',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'All: $totalSum',
                                            style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(100, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _startDate ?? now,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(now.year + 1),
                                    );
                                    if (picked != null) {
                                      setState(() => _startDate = picked);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.calendar_month,
                                    size: 18,
                                    color: _primaryColor,
                                  ),
                                  label: Text(
                                    _startDate == null
                                        ? 'Start'
                                        : _formatHumanDate(_startDate),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(100, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _endDate ?? now,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(now.year + 1),
                                    );
                                    if (picked != null) {
                                      setState(() => _endDate = picked);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.calendar_month,
                                    size: 18,
                                    color: _primaryColor,
                                  ),
                                  label: Text(
                                    _endDate == null
                                        ? 'End'
                                        : _formatHumanDate(_endDate),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Text(
                                    'Sort by bags',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(width: 8),
                                  ToggleButtons(
                                    isSelected: [
                                      _sortOrder == 'desc',
                                      _sortOrder == 'asc',
                                    ],
                                    onPressed: (index) {
                                      setState(() {
                                        _sortOrder =
                                            index == 0 ? 'desc' : 'asc';
                                      });
                                    },
                                    constraints: const BoxConstraints(
                                      minWidth: 60,
                                      minHeight: 32,
                                    ),
                                    children: const [Text('Desc'), Text('Asc')],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: _clearFilters,
                                  child: const Text('Clear'),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: _applyFilters,
                                  child: const Text('Apply'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: BaggerReportsListView(
                reports: _filteredReports,
                loading: _loading,
                onSelect: (r) => _showDetailsDialog(r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

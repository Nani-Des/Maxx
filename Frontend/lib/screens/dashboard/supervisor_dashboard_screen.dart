import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:optiflow/services/auth_state.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/services/supervisor_services.dart';
import 'package:optiflow/services/employee_services.dart';
import 'package:optiflow/screens/employee/employee_salary_screen.dart';
import 'package:optiflow/screens/supervisor/bagger_dashboard_screen.dart';
import 'package:optiflow/screens/manager/bag_deliveries_screen.dart';
import 'package:optiflow/screens/supervisor/edit_driver_report_screen.dart';
import 'package:optiflow/screens/supervisor/backlog_request_screen.dart';
import 'package:optiflow/screens/supervisor/edit_bagger_report_screen.dart';

class SupervisorDashboardScreen extends StatefulWidget {
  final String? supervisorUserId;

  const SupervisorDashboardScreen({super.key, this.supervisorUserId});

  @override
  State<SupervisorDashboardScreen> createState() =>
      _SupervisorDashboardScreenState();
}

class _SupervisorDashboardScreenState extends State<SupervisorDashboardScreen> {
  bool _loading = false;
  List<Map<String, dynamic>> _recentReports = [];
  String _employeeName = '';
  bool loadingProfile = false;
  // Announcements
  List<Map<String, dynamic>> _announcements = [];
  bool _loadingAnnouncements = false;
  String?
  _statusFilter; // 'pending' (approved=null) | 'approved' (approved=true) | 'rejected' (approved=false)
  int _pendingCount = 0;
  int _approvedCount = 0;
  int _rejectedCount = 0;
  String _reportView = 'all'; // 'all' | 'driver' | 'bagger'

  // Recalculate counts based on currently selected view (all/driver/bagger)
  Map<String, int> _computeCountsForView(
    List<Map<String, dynamic>> list,
    String view,
  ) {
    int pending = 0;
    int approved = 0;
    int rejected = 0;

    for (final r in list) {
      final type = (r['type'] ?? 'driver').toString();
      if (view != 'all' && view != type) continue;
      final status = (r['status'] ?? '').toString().toUpperCase();
      if (status == 'PENDING') {
        pending++;
      } else if (status == 'APPROVED') {
        approved++;
      } else if (status == 'REJECTED') {
        rejected++;
      }
    }

    return {'pending': pending, 'approved': approved, 'rejected': rejected};
  }

  // Reusable date formatter for consistent, human-friendly dates across the screen
  String _formatDate(dynamic value) {
    if (value == null) return 'N/A';
    try {
      // Accept DateTime objects or ISO/SQL-style strings
      DateTime dt;
      if (value is DateTime) {
        dt = value;
      } else {
        dt = DateTime.parse(value.toString());
      }

      // Example formats: "23 Sep 2025" or "23 Sep 2025 • 14:05"
      final datePart =
          '${dt.day.toString().padLeft(2, '0')} '
          '${_monthShort(dt.month)} ${dt.year}';
      final timePart =
          '${dt.hour.toString().padLeft(2, '0')}'
          ':${dt.minute.toString().padLeft(2, '0')}';

      return '$datePart • $timePart';
    } catch (_) {
      // Fallback: return the raw toString trimmed
      return value.toString().split('.').first;
    }
  }

  String _monthShort(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    if (m < 1 || m > 12) return m.toString();
    return months[m - 1];
  }

  @override
  void initState() {
    super.initState();
    _loadCounts();
    _loadMockReports();
    _loadAnnouncements();
    _loadMyProfile();
  }

  Future<void> _loadMyProfile() async {
    if (!mounted) return;
    setState(() => loadingProfile = true);
    try {
      final profile = await EmployeeServices.getEmployeeProfile(
        userId: widget.supervisorUserId,
      );
      if (!mounted) return;
      final name =
          (profile['name'] ??
                  profile['fullName'] ??
                  profile['displayName'] ??
                  (profile['user'] is Map ? profile['user']['name'] : null) ??
                  profile['email'])
              ?.toString() ??
          '';
      setState(() => _employeeName = name);
    } catch (_) {
      if (!mounted) return;
      setState(() => _employeeName = '');
    } finally {
      if (mounted) setState(() => loadingProfile = false);
    }
  }

  Future<void> _loadAnnouncements() async {
    if (!mounted) return;
    setState(() => _loadingAnnouncements = true);
    try {
      // Request announcements targeted at supervisors by default
      final items = await SupervisorServices.fetchAnnouncements(
        limit: 8,
        audience: 'SUPERVISOR',
      );
      if (!mounted) return;
      setState(() => _announcements = items);
    } catch (_) {
      if (!mounted) return;
      setState(() => _announcements = []);
    } finally {
      if (mounted) setState(() => _loadingAnnouncements = false);
    }
  }

  Future<void> _loadCounts() async {
    try {
      final pending = await SupervisorServices.fetchSupervisorReports(
        page: 1,
        limit: 1,
        status: 'pending',
        supervisorId: widget.supervisorUserId,
      );
      final approved = await SupervisorServices.fetchSupervisorReports(
        page: 1,
        limit: 1,
        status: 'approved',
        supervisorId: widget.supervisorUserId,
      );
      final rejected = await SupervisorServices.fetchSupervisorReports(
        page: 1,
        limit: 1,
        status: 'rejected',
        supervisorId: widget.supervisorUserId,
      );

      if (!mounted) return;
      setState(() {
        _pendingCount = (pending['total'] is int) ? pending['total'] as int : 0;
        _approvedCount =
            (approved['total'] is int) ? approved['total'] as int : 0;
        _rejectedCount =
            (rejected['total'] is int) ? rejected['total'] as int : 0;
      });
    } catch (err) {
      // ignore and keep zeros on failure
    }
  }

  Future<void> _loadMockReports() async {
    // Use backend service to fetch supervisor reports with optional status filter
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final resp = await SupervisorServices.fetchSupervisorReports(
        page: 1,
        limit: 20,
        status: _statusFilter,
        supervisorId: widget.supervisorUserId,
      );

      if (!mounted) return;

      final raw =
          (resp['items'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          <Map<String, dynamic>>[];

      // Also fetch bagger records and combine them with driver reports.
      List<Map<String, dynamic>> baggerRaw = [];
      try {
        // If backend supports supervisorId for bagger records, pass it through.
        // getSupervisorSubmittedBaggingRecords currently has no param, but will
        // still work. If you later add a param, wire it here.
        baggerRaw =
            await SupervisorServices.getSupervisorSubmittedBaggingRecords();
      } catch (e) {
        baggerRaw = [];
      }

      // Normalize records to ensure string fields and a string status is available
      final normalized = <Map<String, dynamic>>[];

      // Helper to derive status and date
      String deriveStatus(Map m) {
        final approved = m['approved'];
        if (approved == null) return 'PENDING';
        if (approved is bool) return approved ? 'APPROVED' : 'REJECTED';
        return approved.toString().toUpperCase();
      }

      DateTime? extractDate(Map m) {
        try {
          // Prefer createdAt (most reliable timestamp), then reportDate, then recordDate
          if (m['createdAt'] != null) {
            return DateTime.parse(m['createdAt'].toString());
          }
          if (m['reportDate'] != null) {
            return DateTime.parse(m['reportDate'].toString());
          }
          if (m['recordDate'] != null) {
            return DateTime.parse(m['recordDate'].toString());
          }
        } catch (_) {}
        return null;
      }

      // Normalize driver reports
      for (final e in raw) {
        final approved = e['approved'];
        String status;
        if (approved == null) {
          status = 'PENDING';
        } else if (approved is bool) {
          status = approved ? 'APPROVED' : 'REJECTED';
        } else {
          status = approved.toString().toUpperCase();
        }

        // date will be derived via _formatDate when constructing the normalized map

        final driverName =
            (e['driver'] is Map) ? (e['driver']['name']?.toString() ?? '') : '';
        final summary =
            e['summary']?.toString() ??
            (e['quantitySold'] != null
                ? 'Sold: ${e['quantitySold']}'
                : 'Driver report');

        normalized.add({
          'id': e['id']?.toString() ?? 'N/A',
          'date': _formatDate(
            e['reportDate'] ?? e['createdAt'] ?? e['recordDate'],
          ),
          'createdBy':
              driverName.isNotEmpty
                  ? driverName
                  : (e['createdBy']?.toString() ?? 'Supervisor'),
          'status': status,
          'summary': summary,
          'raw': e,
          'type': 'driver',
          'sortDate': extractDate(e)?.toIso8601String() ?? '',
        });
      }

      // Normalize bagger records to same shape
      for (final b in baggerRaw) {
        final Map<String, dynamic> br = Map<String, dynamic>.from(b);
        final dateVal = extractDate(br);
        final String dateStr = _formatDate(
          br['recordDate'] ?? br['createdAt'] ?? br['recordDate'],
        );
        // createdBy - try bagger name or email
        String createdBy = 'Bagger';
        if (br['bagger'] is Map) {
          createdBy =
              (br['bagger']['name'] ?? br['bagger']['email'] ?? createdBy)
                  .toString();
        } else if (br['baggerName'] != null) {
          createdBy = br['baggerName'].toString();
        }
        final String summary =
            (br['bagsCount'] != null)
                ? 'Bags: ${br['bagsCount']}'
                : (br['bags'] != null
                    ? 'Bags: ${br['bags']}'
                    : 'Bagger record');
        final status = deriveStatus(br);
        normalized.add({
          'id': br['id']?.toString() ?? 'N/A',
          'date': dateStr,
          'createdBy': createdBy,
          'status': status,
          'summary': summary,
          'raw': br,
          'type': 'bagger',
          'sortDate': dateVal?.toIso8601String() ?? '',
        });
      }

      // Sort descending by sortDate (newest first). Empty dates go last.
      normalized.sort((a, b) {
        final aDate = a['sortDate']?.toString() ?? '';
        final bDate = b['sortDate']?.toString() ?? '';
        if (aDate.isEmpty && bDate.isEmpty) return 0;
        if (aDate.isEmpty) return 1;
        if (bDate.isEmpty) return -1;
        return bDate.compareTo(aDate);
      });

      if (!mounted) return;
      // Compute counts for the currently selected view so the metrics match the visible reports
      final counts = _computeCountsForView(normalized, _reportView);
      setState(() {
        _recentReports = normalized;
        _pendingCount = counts['pending'] ?? 0;
        _approvedCount = counts['approved'] ?? 0;
        _rejectedCount = counts['rejected'] ?? 0;
      });
    } catch (err) {
      // Fallback to mock data if backend call fails
      if (!mounted) return;
      setState(() {
        _recentReports = List.generate(
          6,
          (i) => {
            'id': 'R-${1000 + i}',
            'date': _formatDate(DateTime.now().subtract(Duration(days: i))),
            'createdBy': 'Supervisor',
            'status':
                i % 3 == 0 ? 'APPROVED' : (i % 3 == 1 ? 'REJECTED' : 'PENDING'),
            'summary': 'Report for ${i + 1} drivers',
          },
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthState>(context, listen: false);
    final userEmail = auth.userEmail ?? 'Unknown';
    final userRole = auth.userRole ?? 'SUPERVISOR';
    // Prepare grouped and filtered lists for display
    final desiredFilter = _statusFilter?.toUpperCase();
    final driverReports =
        _recentReports
            .where(
              (r) =>
                  r['type'] == 'driver' &&
                  (desiredFilter == null || r['status'] == desiredFilter),
            )
            .toList();
    final baggerReports =
        _recentReports
            .where(
              (r) =>
                  r['type'] == 'bagger' &&
                  (desiredFilter == null || r['status'] == desiredFilter),
            )
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supervisor Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Reload reports & announcements',
            onPressed:
                _loading
                    ? null
                    : () async {
                      try {
                        if (!mounted) return;
                        setState(() => _loading = true);
                        // Recalculate counts first, then reload reports and announcements
                        await _loadCounts();
                        await _loadMockReports();
                        await _loadAnnouncements();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Reports and announcements reloaded'),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to reload: ${e.toString()}'),
                          ),
                        );
                      } finally {
                        if (mounted) setState(() => _loading = false);
                      }
                    },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'My Tasks',
            onPressed: () {
              // Navigate to supervisor-specific tasks (reuse employee tasks dispatcher)
              NavigationHelper.goToEmployeeTasks(context, 'driver');
            },
            icon: const Icon(Icons.task),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMockReports,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      // Fetch full profile before showing dialog so edit screen
                      // receives prefilled values.
                      Map<String, dynamic>? profile;
                      try {
                        profile = await EmployeeServices.getEmployeeProfile();
                      } catch (_) {
                        profile = null;
                      }

                      if (!mounted) return;

                      final name =
                          profile != null
                              ? (profile['name'] ??
                                  profile['fullName'] ??
                                  profile['firstName'] ??
                                  userEmail.split('@').first)
                              : userEmail.split('@').first;
                      final role =
                          profile != null
                              ? (profile['role'] ?? userRole)
                              : userRole;
                      final dept =
                          profile != null
                              ? (profile['department'] ?? profile['dept'])
                              : null;
                      final emailToShow =
                          profile != null
                              ? (profile['email'] ??
                                  profile['emailAddress'] ??
                                  userEmail)
                              : userEmail;

                      // Show a profile dialog similar to the employee dialog. Dialog
                      // returns 'edit' when user taps Edit Profile.
                      if (!mounted) return;
                      final result = await showDialog(
                        context: context,
                        builder:
                            (ctx) => _EmployeeProfileDialog(
                              name: name.toString(),
                              role: role?.toString() ?? userRole,
                              email: emailToShow.toString(),
                              department: dept?.toString(),
                            ),
                      );

                      if (!mounted) {
                        return; // avoid using context across async gaps
                      }
                      if (result == 'edit') {
                        // Navigate to the edit profile screen, passing the full profile
                        // when available so fields are pre-filled.
                        try {
                          if (!mounted) return;
                          final res =
                              await NavigationHelper.goToEmployeeEditProfile(
                                context,
                                profile ?? {'email': userEmail},
                              );
                          if (!mounted) return;
                          if (res == true) {
                            await _loadMockReports();
                          }
                        } catch (e) {
                          // Optionally show an error SnackBar here
                        }
                      }
                    },
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: const Color(0xFF0066CC),
                      child: Text(
                        // Prefer employee name when available for initials
                        _initials(
                          _employeeName.isNotEmpty ? _employeeName : userEmail,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome back,',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                        Text(
                          // Show full employee name when loaded, fall back to email
                          _employeeName.isNotEmpty ? _employeeName : userEmail,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          userRole,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Metrics
              _buildMetricsRow(),

              const SizedBox(height: 18),

              // Quick actions
              Text(
                'Quick actions',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _actionCard(
                    Icons.add,
                    'Create Driver Report',
                    Colors.green,
                    () {
                      // go to report creation (placeholder)
                      NavigationHelper.pushtoDriverDashboard(context);
                    },
                  ),
                  _actionCard(
                    Icons.inventory_2_outlined,
                    'Create Bagger Reports',
                    Colors.blue,
                    () {
                      // Navigate to the BaggerTasksScreen so supervisors can create bagger reports
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder:
                              (_) => const BaggerDashboardScreen(
                                isSupervisor: true,
                              ),
                        ),
                      );
                    },
                  ),
                  _actionCard(
                    Icons.add_shopping_cart,
                    'Add Bag Inventory',
                    Colors.orange,
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BagDeliveriesScreen(),
                        ),
                      );
                    },
                  ),
                  _actionCard(
                    Icons.history, // backlog icon
                    'Request Backlog',
                    const Color(0xFF0066CC),
                    () {
                      // Navigate to supervisor backlog request screen
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BacklogRequestScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 20),
              // Announcements
              Text(
                'Announcements',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _loadingAnnouncements
                  ? const Center(child: CircularProgressIndicator())
                  : _announcements.isEmpty
                  ? const Text('No announcements')
                  : Column(
                    children:
                        _announcements.map((a) {
                          final title =
                              a['title']?.toString() ?? 'Announcement';
                          // Prefer the backend's `content` field, fall back to older shapes
                          final body =
                              a['content']?.toString() ??
                              a['body']?.toString() ??
                              a['summary']?.toString() ??
                              '';
                          final date = _formatDate(a['createdAt']);
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: ListTile(
                              title: Text(title),
                              subtitle: Text(
                                body,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                date,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder:
                                      (_) => AlertDialog(
                                        title: Text(title),
                                        content: SingleChildScrollView(
                                          child: Text(body),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed:
                                                () => Navigator.pop(context),
                                            child: const Text('Close'),
                                          ),
                                        ],
                                      ),
                                );
                              },
                            ),
                          );
                        }).toList(),
                  ),

              // Status filters
              Text(
                'Filter by status',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _statusFilter == null,
                    onSelected: (sel) {
                      setState(() => _statusFilter = null);
                      _loadMockReports();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Pending'),
                    selected: _statusFilter == 'pending',
                    onSelected: (sel) {
                      setState(() => _statusFilter = sel ? 'pending' : null);
                      _loadMockReports();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Approved'),
                    selected: _statusFilter == 'approved',
                    onSelected: (sel) {
                      setState(() => _statusFilter = sel ? 'approved' : null);
                      _loadMockReports();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Rejected'),
                    selected: _statusFilter == 'rejected',
                    onSelected: (sel) {
                      setState(() => _statusFilter = sel ? 'rejected' : null);
                      _loadMockReports();
                    },
                  ),
                ],
              ),

              // Recent Reports header + view toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent reports',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      // navigate to full reports screen when implemented
                    },
                    child: const Text('View all'),
                  ),
                ],
              ),

              const SizedBox(height: 8),
              // Toggle to switch visible group
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _reportView == 'all',
                    onSelected: (sel) {
                      setState(() {
                        _reportView = 'all';
                        final counts = _computeCountsForView(
                          _recentReports,
                          _reportView,
                        );
                        _pendingCount = counts['pending'] ?? 0;
                        _approvedCount = counts['approved'] ?? 0;
                        _rejectedCount = counts['rejected'] ?? 0;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Drivers'),
                    selected: _reportView == 'driver',
                    onSelected: (sel) {
                      setState(() {
                        _reportView = sel ? 'driver' : 'all';
                        final counts = _computeCountsForView(
                          _recentReports,
                          _reportView,
                        );
                        _pendingCount = counts['pending'] ?? 0;
                        _approvedCount = counts['approved'] ?? 0;
                        _rejectedCount = counts['rejected'] ?? 0;
                      });
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Baggers'),
                    selected: _reportView == 'bagger',
                    onSelected: (sel) {
                      setState(() {
                        _reportView = sel ? 'bagger' : 'all';
                        final counts = _computeCountsForView(
                          _recentReports,
                          _reportView,
                        );
                        _pendingCount = counts['pending'] ?? 0;
                        _approvedCount = counts['approved'] ?? 0;
                        _rejectedCount = counts['rejected'] ?? 0;
                      });
                    },
                  ),
                ],
              ),

              const SizedBox(height: 8),
              // Quick counts for visibility
              Row(
                children: [
                  Text('Drivers: ${driverReports.length}'),
                  const SizedBox(width: 12),
                  Text('Baggers: ${baggerReports.length}'),
                ],
              ),

              const SizedBox(height: 8),
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_recentReports.isEmpty)
                  ? const Text('No reports yet')
                  : Builder(
                    builder: (ctx) {
                      // Decide which list to show based on _reportView
                      List<Map<String, dynamic>> toShow;
                      if (_reportView == 'driver') {
                        toShow = driverReports;
                      } else if (_reportView == 'bagger') {
                        toShow = baggerReports;
                      } else {
                        // 'all'
                        toShow = _recentReports;
                      }

                      if (toShow.isEmpty) {
                        return const Text('No reports for the selected view');
                      }

                      return Column(
                        children: toShow.map((r) => _reportTile(r)).toList(),
                      );
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsRow() {
    return Row(
      children: [
        Expanded(
          child: _metricCard('Pending', _pendingCount.toString(), Colors.amber),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _metricCard(
            'Approved',
            _approvedCount.toString(),
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _metricCard('Rejected', _rejectedCount.toString(), Colors.red),
        ),
      ],
    );
  }

  Widget _metricCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withAlpha((0.09 * 255).round()),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey[700])),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.04 * 255).round()),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reportTile(Map<String, dynamic> r) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        title: Row(
          children: [
            Expanded(child: Text('${r['id']} — ${r['summary']}')),
            if (r['type'] != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      r['type'] == 'bagger'
                          ? Colors.blue.withAlpha(30)
                          : Colors.brown.withAlpha(30),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  (r['type'] as String).toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    color: r['type'] == 'bagger' ? Colors.blue : Colors.brown,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Text('Date: ${r['date']} • By: ${r['createdBy']}'),
        trailing: _statusChip(r['status']),
        onTap: () => _showReportDialog(r),
      ),
    );
  }

  void _showReportDialog(Map<String, dynamic> report) {
    final raw = report['raw'] as Map<String, dynamic>? ?? report;

    final driver = raw['driver'];
    final driverName =
        driver is Map
            ? (driver['name'] ?? driver['email'])
            : (driver?.toString());

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Report: ${report['id'] ?? ''}'),
          content: SingleChildScrollView(
            child: Builder(
              builder: (_) {
                // If the report is already approved, show only limited fields
                final alreadyApproved =
                    (raw['approved'] == true) ||
                    (report['status']?.toString().toUpperCase() == 'APPROVED');

                if (alreadyApproved) {
                  final pricePerBag =
                      raw['pricePerBag'] ?? raw['price'] ?? 'N/A';
                  final reportDate =
                      raw['reportDate'] ?? raw['createdAt'] ?? raw['date'];
                  final loadsCount =
                      (raw['loads'] as List<dynamic>?)?.length ?? 0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Report ID: ${report['id'] ?? raw['id'] ?? 'N/A'}'),
                      const SizedBox(height: 8),
                      Text('Report Date: ${_formatDate(reportDate)}'),
                      const SizedBox(height: 8),
                      Text('Price per Bag: GHS${pricePerBag ?? 'N/A'}'),
                      const SizedBox(height: 8),
                      Text('Number of Loads: $loadsCount'),
                    ],
                  );
                }

                final isBagger =
                    (report['type']?.toString() ?? '') == 'bagger' ||
                    (raw['bagsCount'] != null ||
                        raw['bags'] != null ||
                        raw['bagger'] != null ||
                        raw['baggerName'] != null);

                if (isBagger) {
                  // Minimal view for bagger reports
                  final baggerName =
                      raw['bagger'] is Map
                          ? (raw['bagger']['name'] ??
                              raw['bagger']['email'] ??
                              '')
                          : (raw['baggerName'] ?? raw['bagger'] ?? 'Bagger');
                  final quantity =
                      raw['bagsCount'] ??
                      raw['bags'] ??
                      raw['quantity'] ??
                      'N/A';
                  final dateStr = _formatDate(
                    raw['recordDate'] ?? raw['createdAt'] ?? raw['recordDate'],
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bagger: ${baggerName.toString()}',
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
                      const SizedBox(height: 8),
                      Text('Quantity: ${quantity.toString()}'),
                      const SizedBox(height: 8),
                      Text('Date: $dateStr'),
                    ],
                  );
                }

                // Fall back to the existing detailed driver report view
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (driverName != null)
                      Text(
                        'Driver: $driverName',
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
                    const SizedBox(height: 8),
                    Text(
                      'Date: ${_formatDate(raw['reportDate'] ?? raw['createdAt'] ?? raw['recordDate'])}',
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
                    const SizedBox(height: 8),
                    Text(
                      'Quantity Sold: ${raw['quantitySold'] ?? raw['quantity'] ?? 'N/A'}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Gift Quantity: ${raw['giftQty'] ?? raw['giftQuantity'] ?? 'N/A'}',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Returned Quantity: ${raw['returns'] ?? raw['returnedQty'] ?? 'N/A'}',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Waste Quantity: ${raw['waste'] ?? raw['wasteQty'] ?? 'N/A'}',
                    ),
                    const SizedBox(height: 6),
                    Text('Price Per Bag: GHS${raw['pricePerBag'] ?? 'N/A'}'),
                    const SizedBox(height: 6),
                    Text(
                      'Amount Sold: GHS${raw['amountSold'] ?? raw['quantitySold'] ?? 'N/A'}',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Amount Received: GHS${raw['amountReceived'] ?? raw['receivedAmount'] ?? 'N/A'}',
                    ),
                    const SizedBox(height: 6),
                    const SizedBox(height: 6),
                    Text(
                      // Show computed monetary debt (debtAmount) formatted as GHS
                      'Debt Amount: GHS${(raw['debtAmount'] is num) ? (raw['debtAmount'] as num).toStringAsFixed(2) : (raw['debtAmount']?.toString() ?? '0.00')}',
                    ),
                    const SizedBox(height: 6),
                    Text('Old Debt Paid: GHS${raw['oldDebtPaid'] ?? 'N/A'}'),
                    const SizedBox(height: 6),
                    // Assistants Assigned (may be nested array)
                    Text(
                      'Assistants Assigned:',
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
                    const SizedBox(height: 8),
                    ...(((raw['assistants'] as List<dynamic>?) ?? <dynamic>[]).map((
                      a,
                    ) {
                      // each 'a' may be a wrapper with assistant key or an assistant map directly
                      Map<String, dynamic>? assist;
                      if (a is Map<String, dynamic> &&
                          a['assistant'] is Map<String, dynamic>) {
                        assist = Map<String, dynamic>.from(
                          a['assistant'] as Map,
                        );
                      } else if (a is Map<String, dynamic>) {
                        assist = Map<String, dynamic>.from(a);
                      }

                      final userMap =
                          (assist != null &&
                                  assist['user'] is Map<String, dynamic>)
                              ? Map<String, dynamic>.from(assist['user'] as Map)
                              : null;

                      final name =
                          userMap?['name']?.toString() ??
                          assist?['name']?.toString() ??
                          'N/A';
                      final email =
                          userMap?['email']?.toString() ??
                          assist?['email']?.toString() ??
                          'N/A';
                      final phone =
                          assist?['phone']?.toString() ??
                          userMap?['phone']?.toString() ??
                          'N/A';
                      final dept = assist?['department']?.toString() ?? 'N/A';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('• Name: $name'),
                            const SizedBox(height: 4),
                            Text('  Email: $email'),
                            const SizedBox(height: 4),
                            Text('  Phone: $phone'),
                            const SizedBox(height: 4),
                            Text('  Department: $dept'),
                          ],
                        ),
                      );
                    })),
                    const SizedBox(height: 8),

                    // Loads
                    Text(
                      'Loads:',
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
                    const SizedBox(height: 6),
                    ...(((raw['loads'] as List<dynamic>?) ?? <dynamic>[]).map((
                      l,
                    ) {
                      final Map<String, dynamic>? load =
                          l is Map<String, dynamic>
                              ? Map<String, dynamic>.from(l)
                              : null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('• Quantity: ${load?['quantity'] ?? 'N/A'}'),
                            Text(
                              '  First load: ${load?['isFirstLoad'] ?? false}',
                            ),
                          ],
                        ),
                      );
                    })),
                    const SizedBox(height: 8),
                    if (raw['notes'] != null) ...[
                      const Text('Notes:'),
                      const SizedBox(height: 6),
                      Text(raw['notes'].toString()),
                    ],
                  ],
                );
              },
            ),
          ),
          actions: [
            // Show Edit for PENDING or REJECTED reports (hide for APPROVED)
            if ((report['status']?.toString().toUpperCase() ?? '') ==
                    'PENDING' ||
                (report['status']?.toString().toUpperCase() ?? '') ==
                    'REJECTED')
              TextButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  // Open dedicated Edit screen with the report prefilled.
                  try {
                    final isBagger =
                        (report['type']?.toString() ?? '') == 'bagger' ||
                        (report['raw'] != null &&
                            (report['raw']['bagsCount'] != null ||
                                report['raw']['bagger'] != null));
                    final res = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder:
                            (_) =>
                                isBagger
                                    ? EditBaggerReportScreen(prefillRecord: raw)
                                    : EditDriverReportScreen(
                                      prefillReport: raw,
                                    ),
                      ),
                    );

                    if (res != null && mounted) {
                      // If server returned a response map, treat as saved and refresh
                      if (res is Map<String, dynamic>) {
                        await _loadMockReports();
                        String msg =
                            res['message']?.toString() ?? 'Record updated';
                        final bg =
                            (res['success'] == true || res['data'] != null)
                                ? Colors.green
                                : null;
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg), backgroundColor: bg),
                          );
                        }
                      } else {
                        // If non-map returned, just refresh
                        await _loadMockReports();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Record updated')),
                          );
                        }
                      }
                    }
                  } catch (e) {
                    // fallback: show error
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Failed to open editor: ${e.toString()}',
                          ),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Edit'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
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

  String _initials(String email) {
    if (email.isEmpty) return 'S';
    final parts = email.split('@').first.split(RegExp(r'[._\-\s]'));
    if (parts.isEmpty) return email.substring(0, 1).toUpperCase();
    final first = parts[0].isNotEmpty ? parts[0][0] : '';
    final second = parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : '';
    return (first + second).toUpperCase();
  }
}

// Employee Profile Dialog copied/adapted for supervisor screen
class _EmployeeProfileDialog extends StatelessWidget {
  final String name;
  final String role;
  final String email;
  final String? department;

  const _EmployeeProfileDialog({
    required this.name,
    required this.role,
    required this.email,
    this.department,
  });

  String _getInitials(String name) {
    return name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0] : '')
        .join()
        .toUpperCase();
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  NavigationHelper.logoutEmployee(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logged out successfully')),
                  );
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Logout'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFF0066CC),
                  child: Text(
                    _getInitials(name),
                    style: const TextStyle(
                      fontSize: 36,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0066CC),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  role,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                Text(
                  email,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 24),
                // Profile Options simplified for supervisor
                _ProfileOption(
                  icon: Icons.person_outline,
                  title: 'View Profile',
                  onTap: () {
                    Navigator.pop(context);
                    NavigationHelper.pushtoEmployeeProfile(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.edit_outlined,
                  title: 'Edit Profile',
                  onTap: () {
                    Navigator.pop(context, 'edit');
                  },
                ),
                _ProfileOption(
                  icon: Icons.assignment_outlined,
                  title: 'My Tasks',
                  onTap: () async {
                    Navigator.pop(context);
                    NavigationHelper.pushToMyTasks(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.attach_money_outlined,
                  title: 'Salary Details',
                  onTap: () {
                    Navigator.pop(context);
                    // Navigate to the dedicated Employee Salary screen
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (ctx) => const EmployeeSalaryScreen(),
                      ),
                    );
                  },
                ),
                _ProfileOption(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  onTap: () {
                    NavigationHelper.pushToForgotPassword(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.settings,
                  title: 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    NavigationHelper.pushToSettings(context);
                  },
                ),
                _ProfileOption(
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  onTap: () {
                    Navigator.pop(context);
                    NavigationHelper.goToContact(context);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _showLogoutDialog(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[50],
                      foregroundColor: Colors.red,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Logout'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Profile Option Widget (used by the profile dialog)
class _ProfileOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF0066CC), size: 20),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}

import 'package:optiflow/utils/download_helper.dart';
import 'package:flutter/material.dart';
import 'package:optiflow/screens/manager_expenses_screen.dart';
import 'package:optiflow/screens/manager/bag_deliveries_screen.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:optiflow/services/driver_services.dart';
import 'package:optiflow/utils/navigation_helper.dart';
import 'package:optiflow/widgets/manager/employee_list_view.dart';
import 'package:optiflow/widgets/manager/customer_list_view.dart';
import 'package:optiflow/widgets/manager/driver_reports_list_view.dart';
import 'package:optiflow/widgets/manager/salary_price_section.dart';
import 'package:optiflow/widgets/manager/bag_inventory_section.dart';
import 'package:optiflow/widgets/manager/manager_profile_dialog.dart';
import 'package:optiflow/screens/manager/manager_announcements_screen.dart';
import 'package:optiflow/screens/manager/manager_codes_screen.dart';
import 'package:optiflow/screens/manager/driver_report_audit_screen.dart';
import 'package:optiflow/screens/manager/bagging_record_audit_screen.dart';
import 'package:optiflow/screens/manager/assistant_assignment_screen.dart';
import 'package:optiflow/screens/manager/generate_variable_salaries_screen.dart';
import 'package:optiflow/screens/manager/fixed_salary_screen.dart';
import 'package:optiflow/screens/manager/backlog_review_screen.dart';
import 'package:optiflow/screens/sales_screen.dart';
import 'package:optiflow/screens/bagger_reports_screen.dart';

// File-local helpers for status derivation and chip rendering showing approval status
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

// Human-friendly date formatting used across this screen. Accepts DateTime, ISO string or epoch millis.
String formatHumanDate(dynamic input) {
  if (input == null) return 'N/A';
  DateTime? dt;
  if (input is DateTime) {
    dt = input;
  } else if (input is int) {
    dt = DateTime.fromMillisecondsSinceEpoch(input);
  } else if (input is String) {
    dt = DateTime.tryParse(input);
    if (dt == null) {
      final asInt = int.tryParse(input);
      if (asInt != null) dt = DateTime.fromMillisecondsSinceEpoch(asInt);
    }
  }
  if (dt == null) return input.toString();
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
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

Widget _statusChip(String status) {
  final s = status.toUpperCase();
  Color bg;
  if (s == 'APPROVED') {
    bg = Colors.green.shade100;
  } else if (s == 'REJECTED') {
    bg = Colors.red.shade100;
  } else {
    bg = Colors.orange.shade100;
  }
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      s,
      style: TextStyle(
        color: Colors.black87,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    ),
  );
}

class ManagerDashboardScreen extends StatefulWidget {
  const ManagerDashboardScreen({super.key});

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  int _selectedIndex = 0;
  final GlobalKey<_ManagerHomeSectionState> _homeKey =
      GlobalKey<_ManagerHomeSectionState>();
  double? commissionPerBag; // Null if not set

  String? managerName;

  // Manager profile (fetched from backend)
  Map<String, dynamic>? managerProfile;
  bool _loadingManagerProfile = true;
  String? _managerProfileError;

  // These would be fetched from backend APIs
  Map<String, dynamic>? dashboardMetrics;
  List<Map<String, dynamic>>? recentActivities;
  List<Map<String, dynamic>>? employees;
  List<Map<String, dynamic>>? customers;

  bool loadingDashboard = false;
  bool _loadingEmployees = false;
  bool _loadingCustomers = false;
  bool _loadingActivities = false;

  @override
  void initState() {
    super.initState();
    _fetchEmployees();
    _fetchCustomers();
    _fetchActivities();
    _fetchManagerProfile();
  }

  Future<void> _fetchCustomers() async {
    if (!mounted) return;
    setState(() => _loadingCustomers = true);
    try {
      final fetched = await ManagerServices.getAllCustomers();
      if (!mounted) return;
      setState(() {
        customers = fetched;
        _loadingCustomers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        customers = [];
        _loadingCustomers = false;
      });
    }
  }

  Future<void> _fetchManagerProfile() async {
    if (!mounted) return;
    setState(() => _loadingManagerProfile = true);
    try {
      final data = await ManagerServices.getManagerProfile();
      if (!mounted) return;
      setState(() {
        managerProfile = data;
        // prefer nested user object fields when available
        final userMap =
            (data['user'] is Map)
                ? (data['user'] as Map<String, dynamic>)
                : null;
        String? nameFromUser;
        if (userMap != null) {
          nameFromUser =
              userMap['name'] as String? ??
              ((userMap['firstName'] != null)
                  ? '${userMap['firstName']} ${userMap['lastName'] ?? ''}'
                      .trim()
                  : null) ??
              userMap['fullName'] as String?;
        }
        managerName = data['name'] ?? data['fullName'] ?? nameFromUser ?? 'N/A';
        _managerProfileError = null;
        _loadingManagerProfile = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _managerProfileError = e.toString();
        _loadingManagerProfile = false;
      });
    }
  }

  Future<void> _fetchEmployees() async {
    if (!mounted) return;
    setState(() => _loadingEmployees = true);
    try {
      final fetched = await ManagerServices.getAllEmployees();
      if (!mounted) return;
      setState(() {
        employees = fetched;
        _loadingEmployees = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        employees = [];
        _loadingEmployees = false;
      });
      // Optionally log or surface error to the user
    }
  }

  Future<void> _fetchActivities() async {
    if (!mounted) return;
    setState(() => _loadingActivities = true);

    // MOCK DATA - Replace with actual API call
    // Example: final response = await ApiService.getRecentActivities();
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() {
      recentActivities = [];
      _loadingActivities = false;
    });
  }

  // Update the _sectionTitles list
  final List<String> _sectionTitles = [
    'Dashboard',
    'Employees',
    'Customers',
    'Sales',
    'Baggers',
    'Generate/View Variable Salaries',
    'Generate/View Fixed Salaries',
    'Driver Report Audit',
    'Bagging Record Audit',
    'Inventory',
    'Bag Deliveries',
    'Salary Advances & Price Setting',
    'Expenses',
    'Codes',
    'Announcements',
    'Backlog Requests',
    'Settings',
  ];

  String _getInitials(String name) {
    return name
        .split(' ')
        .map((n) => n.isNotEmpty ? n[0] : '')
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> sections = [
      _ManagerHomeSection(
        key: _homeKey,
        metrics: dashboardMetrics,
        loading: loadingDashboard,
        activities: recentActivities,
        loadingActivities: _loadingActivities,
        onRefreshRequested: _fetchActivities,
      ),
      _EmployeeSection(
        commissionPerBag: commissionPerBag,
        employees: employees,
        loading: _loadingEmployees,
        onRefreshNeeded: _fetchEmployees,
      ),
      _CustomerSection(
        customers: customers,
        loading: _loadingCustomers,
        onRefreshNeeded: _fetchCustomers,
      ),
      const SalesScreen(),
      const BaggerReportsScreen(),
      const GenerateVariableSalariesScreen(),
      const FixedSalaryScreen(),
      const DriverReportAuditScreen(),
      const BaggingRecordAuditScreen(),
      const BagInventorySection(),
      const BagDeliveriesScreen(),
      const SalaryPriceSection(),
      const ExpensesScreen(),
      const ManagerCodesScreen(),
      const ManagerAnnouncementsScreen(),
      const ManagerBacklogReviewScreen(),
      _SettingsSection(
        commissionPerBag: commissionPerBag,
        onCommissionSet: (value) {
          setState(() => commissionPerBag = value);
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Expanded(
              child: Text(
                _sectionTitles[_selectedIndex],
                style: const TextStyle(
                  color: Color(0xFF0066CC),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (managerName != null)
              GestureDetector(
                onTap: () async {
                  if (!mounted) return;
                  await showDialog(
                    context: context,
                    builder:
                        (context) => ManagerProfileDialog(
                          name: managerName!,
                          profile: managerProfile,
                          onProfileUpdated: () async {
                            if (!mounted) return;
                            await _fetchManagerProfile();
                          },
                        ),
                  );
                },
                child: Tooltip(
                  message:
                      _loadingManagerProfile
                          ? 'Loading profile...'
                          : (_managerProfileError ?? 'Open profile'),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFF0066CC),
                    child: Text(
                      _getInitials(managerName!),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              icon: const Icon(Icons.refresh, color: Color(0xFF0066CC)),
              onPressed: () {
                _homeKey.currentState?.refreshAll();
              },
            ),
          IconButton(
            icon: const Icon(Icons.vpn_key, color: Color(0xFF0066CC)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ManagerCodesScreen()),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF0066CC)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(
                    Icons.admin_panel_settings,
                    color: Colors.white,
                    size: 48,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Manager Dashboard',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ...List.generate(_sectionTitles.length, (i) {
              return ListTile(
                leading: _sectionIcon(i),
                title: Text(_sectionTitles[i]),
                selected: _selectedIndex == i,
                onTap: () {
                  setState(() => _selectedIndex = i);
                  Navigator.of(context).maybePop();
                },
              );
            }),
          ],
        ),
      ),
      body: sections[_selectedIndex],
    );
  }

  Icon _sectionIcon(int i) {
    switch (i) {
      case 0:
        return const Icon(Icons.dashboard_outlined, color: Color(0xFF0066CC));
      case 1:
        return const Icon(Icons.people_outline, color: Color(0xFF0066CC));
      case 2:
        return const Icon(Icons.groups_outlined, color: Color(0xFF0066CC));
      case 3:
        return const Icon(Icons.point_of_sale_outlined, color: Color(0xFF0066CC));
      case 4:
        return const Icon(Icons.person, color: Color(0xFF0066CC)); // Baggers
      case 5:
        return const Icon(Icons.assignment_outlined, color: Color(0xFF0066CC));
      case 6:
        return const Icon(Icons.payment_outlined, color: Color(0xFF0066CC));
      case 7:
        return const Icon(Icons.history_edu_outlined, color: Color(0xFF0066CC));
      case 8:
        return const Icon(Icons.inventory_2_outlined, color: Color(0xFF0066CC));
      case 9:
        return const Icon(Icons.local_shipping_outlined, color: Color(0xFF0066CC));
      case 10:
        return const Icon(Icons.payments_outlined, color: Color(0xFF0066CC));
      case 11:
        return const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF0066CC));
      case 12:
        return const Icon(Icons.vpn_key_outlined, color: Color(0xFF0066CC));
      case 13:
        return const Icon(Icons.campaign_outlined, color: Color(0xFF0066CC));
      case 14:
        return const Icon(Icons.campaign_outlined, color: Color(0xFF0066CC));
      case 15:
        return const Icon(Icons.history_toggle_off, color: Color(0xFF0066CC));
      case 16:
        return const Icon(Icons.settings_outlined, color: Color(0xFF0066CC));
      default:
        return const Icon(Icons.dashboard_outlined, color: Color(0xFF0066CC));
    }
  }
}

// --- Modern, Smaller Metrics Grid with NO Icon ---
class _ManagerHomeSection extends StatefulWidget {
  final Map<String, dynamic>? metrics;
  final bool loading;
  final List<Map<String, dynamic>>? activities;
  final bool loadingActivities;
  final Future<void> Function()? onRefreshRequested;

  const _ManagerHomeSection({
    super.key,
    this.metrics,
    required this.loading,
    this.activities,
    required this.loadingActivities,
    this.onRefreshRequested,
  });

  @override
  State<_ManagerHomeSection> createState() => _ManagerHomeSectionState();
}

class _ManagerHomeSectionState extends State<_ManagerHomeSection> {
  bool _loadingSummary = true;
  Map<String, dynamic>? _summary;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _loadingFallbackReports = false;
  List<Map<String, dynamic>> _fallbackReports = [];

  @override
  void initState() {
    super.initState();
    _fetchSummary();
  }

  Future<void> _fetchSummary() async {
    if (!mounted) return;
    setState(() => _loadingSummary = true);
    try {
      final sd = _startDate?.toIso8601String().split('T').first;
      final ed = _endDate?.toIso8601String().split('T').first;
      final data = await ManagerServices.getManagerSummary(
        startDate: sd,
        endDate: ed,
      );
      if (!mounted) return;
      setState(() {
        _summary = data;
        _loadingSummary = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _summary = null;
        _loadingSummary = false;
      });
    }
  }

  /// Public helper used by the AppBar refresh button to refresh summary and activities
  Future<void> refreshAll() async {
    await Future.wait([
      _fetchSummary(),
      widget.onRefreshRequested?.call() ?? Future.value(),
    ]);
  }

  Future<void> _fetchFallbackReports() async {
    // When there are no today's activities, fetch last 5 reports as fallback
    if (!mounted) return;
    setState(() => _loadingFallbackReports = true);
    try {
      final dynamic body = await ManagerServices.getDriverReports(take: 5);
      List<Map<String, dynamic>> reports = [];
      if (body is Map && body['reports'] is List) {
        reports = List<Map<String, dynamic>>.from(body['reports'] as List);
      } else if (body is List) {
        reports = List<Map<String, dynamic>>.from(body);
      } else if (body is Map) {
        // Some APIs return single object - ignore for list
        reports = [];
      }
      // sort by date desc
      reports.sort((a, b) {
        final aDate =
            DateTime.tryParse(a['reportDate']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bDate =
            DateTime.tryParse(b['reportDate']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      if (!mounted) return;
      setState(() {
        _fallbackReports = reports;
        _loadingFallbackReports = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fallbackReports = [];
        _loadingFallbackReports = false;
      });
    }
  }

  void _showReportDetailsDialog(
    BuildContext context,
    Map<String, dynamic> report,
  ) {
    // Dialog builders compute driver/loads/assistants when rendering; no file-scope locals required here.
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Report: ${report['id'] ?? ''}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Use the Sales dialog design for content (read-only)
                Row(children: [_statusChip(_deriveStatusFrom(report))]),
                // Backlogged indicator (show if the report was created under a backlog request)
                Builder(
                  builder: (ctx) {
                    try {
                      final isBacklogged = report['isBacklogged'] == true;
                      final bId = report['backlogRequestId'];
                      if (isBacklogged) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.history_toggle_off,
                                  color: Colors.green,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Backlogged',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (bId != null) ...[
                                  const SizedBox(width: 8),
                                  Text('(Request #${bId.toString()})'),
                                ],
                              ],
                            ),
                          ],
                        );
                      }
                    } catch (_) {}
                    return const SizedBox.shrink();
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Report ID: ${report['id'] ?? 'N/A'}',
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
                  'Driver: ${report['driver']?['name'] ?? report['driver']?['email'] ?? 'N/A'}',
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
                Builder(
                  builder: (c) {
                    try {
                      final driverMap = report['driver'];
                      String phone = '';
                      if (driverMap is Map) {
                        phone =
                            (driverMap['phone']?.toString() ??
                                driverMap['user']?['phone']?.toString() ??
                                driverMap['employeeProfile']?['phone']
                                    ?.toString() ??
                                '');
                      }
                      phone =
                          phone.isNotEmpty
                              ? phone
                              : (report['driverPhone']?.toString() ??
                                  report['phone']?.toString() ??
                                  '');
                      return Text(
                        'Driver Phone: ${phone.isNotEmpty ? phone : 'N/A'}',
                      );
                    } catch (_) {
                      return const Text('Driver Phone: N/A');
                    }
                  },
                ),
                const SizedBox(height: 8),
                Text('Date: ${formatHumanDate(report['reportDate'])}'),
                const SizedBox(height: 8),
                Text('Quantity Sold: ${report['quantitySold'] ?? 'N/A'}'),
                const SizedBox(height: 8),
                Text('Gift Quantity: ${report['giftQty'] ?? 'N/A'}'),
                const SizedBox(height: 8),
                Text('Returned Quantity: ${report['returnedQty'] ?? 'N/A'}'),
                const SizedBox(height: 8),
                Text('Waste Quantity: ${report['wasteQty'] ?? 'N/A'}'),
                const SizedBox(height: 8),
                Text(
                  'Price Per Bag: GHS${(report['pricePerBag'] is num) ? (report['pricePerBag'] as num).toStringAsFixed(2) : (report['pricePerBag']?.toString() ?? 'N/A')}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Amount Sold: GHS${(report['amountSold'] is num) ? (report['amountSold'] as num).toStringAsFixed(2) : (report['amountSold']?.toString() ?? 'N/A')}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Received Amount: GHS${(report['receivedAmount'] is num) ? (report['receivedAmount'] as num).toStringAsFixed(2) : (report['receivedAmount']?.toString() ?? 'N/A')}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Debt Amount: GHS${(report['debtAmount'] is num) ? (report['debtAmount'] as num).toStringAsFixed(2) : (report['debtAmount']?.toString() ?? 'N/A')}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Old Debts Paid: GHS${(report['oldDebtPaid'] is num) ? (report['oldDebtPaid'] as num).toStringAsFixed(2) : (report['oldDebtPaid']?.toString() ?? 'N/A')}',
                ),
                const SizedBox(height: 12),
                // Loads
                Builder(
                  builder: (c) {
                    try {
                      final List<dynamic> loads =
                          (report['loads'] is List)
                              ? List<dynamic>.from(report['loads'] as List)
                              : <dynamic>[];
                      if (loads.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 6),
                          const Text(
                            'Loads:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...loads.map((l) {
                            final qty = l['quantity']?.toString() ?? '';
                            final isFirst =
                                (l['isFirstLoad'] == true) ||
                                (l['isFirstLoad']?.toString() == 'true');
                            return Text(
                              '- $qty bags${isFirst ? ' (first load)' : ''}',
                            );
                          }),
                        ],
                      );
                    } catch (_) {
                      return const SizedBox.shrink();
                    }
                  },
                ),
                const SizedBox(height: 12),
                // Assistants
                Builder(
                  builder: (c) {
                    try {
                      final List<dynamic> assts =
                          (report['assistants'] is List)
                              ? List<dynamic>.from(report['assistants'] as List)
                              : <dynamic>[];
                      if (assts.isEmpty) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Assistants:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...assts.map((a) {
                            final assistant = a['assistant'] ?? a;
                            final name =
                                assistant?['user']?['name'] ??
                                assistant?['user']?['email'] ??
                                'N/A';
                            final email = assistant?['user']?['email'] ?? '';
                            final phone = assistant?['phone'] ?? '';
                            final dept = assistant?['department'] ?? '';
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('- $name'),
                                if (email.isNotEmpty ||
                                    phone.isNotEmpty ||
                                    dept.isNotEmpty)
                                  Text(
                                    '${email.isNotEmpty ? email : ''}${(email.isNotEmpty && phone.isNotEmpty) ? ' • ' : ''}${phone.isNotEmpty ? phone : ''}${(dept.isNotEmpty && (email.isNotEmpty || phone.isNotEmpty)) ? ' • ' : ''}${dept.isNotEmpty ? dept : ''}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                const SizedBox(height: 6),
                              ],
                            );
                          }),
                        ],
                      );
                    } catch (_) {
                      return const SizedBox.shrink();
                    }
                  },
                ),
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
  void didUpdateWidget(covariant _ManagerHomeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If activities became empty, try loading fallback reports
    if ((widget.activities?.isEmpty ?? true) && !_loadingFallbackReports) {
      _fetchFallbackReports();
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
      await _fetchSummary();
    }
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
      await _fetchSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Extract totals from backend response (shape: { status, dateRange, totals: { ... } })
    final totals =
        _summary != null && _summary!['totals'] is Map
            ? Map<String, dynamic>.from(_summary!['totals'])
            : null;
    final dateRange =
        _summary != null && _summary!['dateRange'] is Map
            ? Map<String, dynamic>.from(_summary!['dateRange'])
            : null;

    final List<_DashboardMetric> metricList = [
      _DashboardMetric(
        title: 'Bags Sold',
        value: totals != null ? (totals['bagsSold']?.toString() ?? '--') : '--',
        color: Colors.green,
        bgGradient: const LinearGradient(
          colors: [Color(0xFF43A047), Color(0xFF81C784)],
        ),
      ),
      _DashboardMetric(
        title: 'Revenue',
        value:
            totals != null
                ? ('GH₵${totals['revenue']?.toString() ?? '--'}')
                : '--',
        color: Colors.teal,
        bgGradient: const LinearGradient(
          colors: [Color(0xFF00897B), Color(0xFF4DB6AC)],
        ),
      ),
      _DashboardMetric(
        title: 'Net Profit',
        value:
            totals != null
                ? ('GH₵${totals['netProfit']?.toString() ?? '--'}')
                : '--',
        color: Colors.indigo,
        bgGradient: const LinearGradient(
          colors: [Color(0xFF3949AB), Color(0xFF5C6BC0)],
        ),
      ),
      _DashboardMetric(
        title: 'Debt',
        value:
            totals != null
                ? ('GH₵${totals['debt']?.toString() ?? '--'}')
                : '--',
        color: Colors.red,
        bgGradient: const LinearGradient(
          colors: [Color(0xFFD32F2F), Color(0xFFE57373)],
        ),
      ),
    ];

    Widget rangeWidget() {
      final start =
          dateRange != null && dateRange['startDate'] != null
              ? formatHumanDate(dateRange['startDate'])
              : (_startDate != null ? formatHumanDate(_startDate) : 'Start');
      final end =
          dateRange != null && dateRange['endDate'] != null
              ? formatHumanDate(dateRange['endDate'])
              : (_endDate != null ? formatHumanDate(_endDate) : 'End');
      return Row(
        children: [
          Expanded(
            child: Text(
              'Range: $start → $end',
              style: const TextStyle(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          TextButton(onPressed: _pickStartDate, child: const Text('Change')),
          const SizedBox(width: 4),
          TextButton(onPressed: _pickEndDate, child: const Text('Change')),
          const SizedBox(width: 4),
          TextButton(
            onPressed: () {
              setState(() {
                _startDate = null;
                _endDate = null;
              });
              _fetchSummary();
            },
            child: const Text('Clear'),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          rangeWidget(),
          const SizedBox(height: 12),
          _loadingSummary || widget.loading
              ? const Center(child: CircularProgressIndicator())
              : totals == null
              ? const Center(child: Text('No dashboard data available.'))
              : LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount =
                      constraints.maxWidth > 800
                          ? 4
                          : (constraints.maxWidth > 600 ? 3 : 2);
                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.2,
                    children:
                        metricList
                            .map((m) => _MetricCardVeteran(metric: m))
                            .toList(),
                  );
                },
              ),
          const SizedBox(height: 20),
          if (totals != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Details',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Color(0xFF0066CC),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _smallDetail('Gifted', totals['giftQty'] ?? 0),
                        _smallDetail('Returns', totals['returns'] ?? 0),
                        _smallDetail('Waste', totals['waste'] ?? 0),
                        _smallDetail(
                          'Old Debt Paid',
                          totals['oldDebtPaid'] ?? 0,
                        ),
                        // Expenses - prefer an expensesTotal field when available
                        _smallDetail(
                          'Expenses',
                          totals['expensesTotal'] ?? totals['expenses'] ?? '--',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          // Recent Activity
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Recent Activity',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF0066CC),
              ),
            ),
          ),
          const SizedBox(height: 8),
          widget.loadingActivities
              ? const Center(child: CircularProgressIndicator())
              : (widget.activities?.isEmpty ?? true)
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'No reports for today — showing the last 5 reports instead.',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  _loadingFallbackReports
                      ? const Center(child: CircularProgressIndicator())
                      : (_fallbackReports.isEmpty
                          ? const Text('No past reports available.')
                          : Column(
                            children:
                                _fallbackReports.map((r) {
                                  final driverName =
                                      r['driver'] is Map
                                          ? (r['driver']['name'] ??
                                              r['driver']['email'])
                                          : (r['driver']?.toString());
                                  return ListTile(
                                    leading: const Icon(
                                      Icons.fiber_manual_record,
                                      size: 12,
                                      color: Color(0xFF0066CC),
                                    ),
                                    title: Text(
                                      driverName?.toString() ??
                                          (r['id']?.toString() ?? 'Report'),
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    subtitle: Text(
                                      formatHumanDate(r['reportDate']),
                                    ),
                                    onTap:
                                        () => _showReportDetailsDialog(
                                          context,
                                          r,
                                        ),
                                  );
                                }).toList(),
                          )),
                ],
              )
              : Column(
                children:
                    widget.activities!.map((a) {
                      // If the activity is a driver report-shaped object, prefer driver name
                      final isReportLike =
                          a.containsKey('driver') ||
                          a.containsKey('reportDate');
                      final driverName =
                          isReportLike
                              ? (a['driver'] is Map
                                  ? (a['driver']['name'] ??
                                      a['driver']['email'])
                                  : (a['driver']?.toString()))
                              : null;
                      return ListTile(
                        leading: const Icon(
                          Icons.fiber_manual_record,
                          size: 12,
                          color: Color(0xFF0066CC),
                        ),
                        title: Text(
                          driverName?.toString() ?? a['description'].toString(),
                          style: const TextStyle(fontSize: 14),
                        ),
                        onTap:
                            isReportLike
                                ? () => _showReportDetailsDialog(context, a)
                                : null,
                      );
                    }).toList(),
              ),
        ],
      ),
    );
  }

  Widget _smallDetail(String title, dynamic value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.grey.shade50,
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 6),
          Text(
            value?.toString() ?? '0',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _DashboardMetric {
  final String title;
  final String value;
  final Color color;
  final Gradient bgGradient;
  _DashboardMetric({
    required this.title,
    required this.value,
    required this.color,
    required this.bgGradient,
  });
}

class _MetricCardVeteran extends StatelessWidget {
  final _DashboardMetric metric;
  const _MetricCardVeteran({required this.metric});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: metric.bgGradient,
        boxShadow: [
          BoxShadow(
            color: metric.color.withValues(alpha: (0.18 * 255).toDouble()),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Glassmorphism overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: Colors.white.withValues(alpha: (0.08 * 255).toDouble()),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // No icon here!
                Text(
                  metric.value,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    letterSpacing: 0.5,
                    shadows: [
                      Shadow(
                        color: metric.color.withValues(
                          alpha: (0.25 * 255).toDouble(),
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  metric.title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Employees Section ---
class _EmployeeSection extends StatelessWidget {
  final double? commissionPerBag;
  final List<Map<String, dynamic>>? employees;
  final bool loading;
  final VoidCallback? onRefreshNeeded;

  const _EmployeeSection({
    this.commissionPerBag,
    this.employees,
    this.loading = false,
    this.onRefreshNeeded,
  });
  @override
  Widget build(BuildContext context) {
    // Employee list is rendered by EmployeeListView which handles loading state
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Employees',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: EmployeeListView(
              employees: employees ?? [],
              loading: loading,
              onRefreshNeeded: onRefreshNeeded,
            ),
          ),
        ],
      ),
    );
  }
}

// --- Customers Section ---
class _CustomerSection extends StatelessWidget {
  final List<Map<String, dynamic>>? customers;
  final bool loading;
  final VoidCallback? onRefreshNeeded;

  const _CustomerSection({
    this.customers,
    this.loading = false,
    this.onRefreshNeeded,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Customers',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: CustomerListView(
              customers: customers ?? [],
              loading: loading,
              onRefreshNeeded: onRefreshNeeded,
            ),
          ),
        ],
      ),
    );
  }
}

// Salary breakdown dialog removed — handled elsewhere or via employee details screen

// --- Placeholder Sections ---
// Sales Section - fetch and display driver reports
class _SalesSection extends StatefulWidget {
  const _SalesSection();
  @override
  State<_SalesSection> createState() => _SalesSectionState();
}

class _SalesSectionState extends State<_SalesSection> {
  bool _loading = true;
  List<Map<String, dynamic>> _reports = [];

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final dynamic body = await ManagerServices.getDriverReports(take: 100);
      List<Map<String, dynamic>> reports = [];
      if (body != null && body['reports'] is List) {
        reports = List<Map<String, dynamic>>.from(body['reports']);
      } else if (body is List) {
        reports = List<Map<String, dynamic>>.from(body);
      }

      // Sort descending by createdAt first, then reportDate, then recordDate
      DateTime parsePreferCreated(Map m) {
        try {
          if (m['createdAt'] != null) {
            return DateTime.parse(m['createdAt'].toString());
          }
        } catch (_) {}
        try {
          if (m['reportDate'] != null) {
            return DateTime.parse(m['reportDate'].toString());
          }
        } catch (_) {}
        try {
          if (m['recordDate'] != null) {
            return DateTime.parse(m['recordDate'].toString());
          }
        } catch (_) {}
        return DateTime.fromMillisecondsSinceEpoch(0);
      }

      reports.sort((a, b) {
        final aDate = parsePreferCreated(a);
        final bDate = parsePreferCreated(b);
        return bDate.compareTo(aDate);
      });

      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reports = [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sales / Driver Reports',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF0066CC),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed:
                    _loading
                        ? null
                        : () async {
                          try {
                            final bytes =
                                await ManagerServices.downloadDriverReportsExcel(
                                  take: 100,
                                );
                            final filename =
                                'driver_reports_${DateTime.now().toIso8601String().split('T').first}.xlsx';
                            final savedPath = await saveBytesToTempFile(
                              bytes,
                              filename,
                            );
                            if (!mounted) return;
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Excel downloaded: $savedPath'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (!mounted) return;
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to download excel: $e'),
                                ),
                              );
                            }
                          }
                        },
                icon: const Icon(Icons.file_download_outlined),
                label: const Text('Download Excel'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed:
                    _loading
                        ? null
                        : () async {
                          try {
                            final bytes =
                                await ManagerServices.downloadDriverReportsPdf(
                                  take: 100,
                                );
                            final filename =
                                'driver_reports_${DateTime.now().toIso8601String().split('T').first}.pdf';
                            final savedPath = await saveBytesToTempFile(
                              bytes,
                              filename,
                            );
                            if (!mounted) return;
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('PDF downloaded: $savedPath'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (!mounted) return;
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to download pdf: $e'),
                                ),
                              );
                            }
                          }
                        },
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Download PDF'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: DriverReportsListView(
              reports: _reports,
              loading: _loading,
              onSelect: (report) {
                final status = _deriveStatusFrom(report);
                // Show a simple details dialog and provide an entry point to assign assistants
                showDialog(
                  context: context,
                  builder: (ctx) {
                    return AlertDialog(
                      title: const Text('Driver Report'),
                      content: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [_statusChip(status)]),
                            // Backlogged indicator (show if the report was created under a backlog request)
                            Builder(
                              builder: (ctx) {
                                try {
                                  final isBacklogged =
                                      report['isBacklogged'] == true;
                                  final bId = report['backlogRequestId'];
                                  if (isBacklogged) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.history_toggle_off,
                                              color: Colors.green,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Backlogged',
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            if (bId != null) ...[
                                              const SizedBox(width: 8),
                                              Text(
                                                '(Request #${bId.toString()})',
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    );
                                  }
                                } catch (_) {}
                                return const SizedBox.shrink();
                              },
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Report ID: ${report['id'] ?? 'N/A'}',
                              style:
                                  Theme.of(
                                    context,
                                  ).textTheme.titleMedium?.copyWith(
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
                              'Driver: ${report['driver']?['name'] ?? report['driver']?['email'] ?? 'N/A'}',
                              style:
                                  Theme.of(
                                    context,
                                  ).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ) ??
                                  const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (c) {
                                try {
                                  final driverMap = report['driver'];
                                  String phone = '';
                                  if (driverMap is Map) {
                                    phone =
                                        (driverMap['phone']?.toString() ??
                                            driverMap['user']?['phone']
                                                ?.toString() ??
                                            driverMap['employeeProfile']?['phone']
                                                ?.toString() ??
                                            '');
                                  }
                                  // fallback top-level fields
                                  phone =
                                      phone.isNotEmpty
                                          ? phone
                                          : (report['driverPhone']
                                                  ?.toString() ??
                                              report['phone']?.toString() ??
                                              '');
                                  return Text(
                                    'Driver Phone: ${phone.isNotEmpty ? phone : 'N/A'}',
                                  );
                                } catch (_) {
                                  return const Text('Driver Phone: N/A');
                                }
                              },
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Date: ${formatHumanDate(report['reportDate'])}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Quantity Sold: ${report['quantitySold'] ?? 'N/A'}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Gift Quantity: ${report['giftQty'] ?? 'N/A'}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Returned Quantity: ${report['returnedQty'] ?? 'N/A'}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Waste Quantity: ${report['wasteQty'] ?? 'N/A'}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Price Per Bag: GHS${(report['pricePerBag'] is num) ? (report['pricePerBag'] as num).toStringAsFixed(2) : (report['pricePerBag']?.toString() ?? 'N/A')}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Amount Sold: GHS${(report['amountSold'] is num) ? (report['amountSold'] as num).toStringAsFixed(2) : (report['amountSold']?.toString() ?? 'N/A')}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Received Amount: GHS${(report['receivedAmount'] is num) ? (report['receivedAmount'] as num).toStringAsFixed(2) : (report['receivedAmount']?.toString() ?? 'N/A')}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Debt Amount: GHS${(report['debtAmount'] is num) ? (report['debtAmount'] as num).toStringAsFixed(2) : (report['debtAmount']?.toString() ?? 'N/A')}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Old Debts Paid: GHS${(report['oldDebtPaid'] is num) ? (report['oldDebtPaid'] as num).toStringAsFixed(2) : (report['oldDebtPaid']?.toString() ?? 'N/A')}',
                            ),

                            // Loads section
                            const SizedBox(height: 12),
                            Builder(
                              builder: (c) {
                                try {
                                  final List<dynamic> loads =
                                      (report['loads'] is List)
                                          ? List<dynamic>.from(
                                            report['loads'] as List,
                                          )
                                          : <dynamic>[];
                                  if (loads.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Loads:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      ...loads.map((l) {
                                        final qty =
                                            l['quantity']?.toString() ?? '';
                                        final isFirst =
                                            (l['isFirstLoad'] == true) ||
                                            (l['isFirstLoad']?.toString() ==
                                                'true');
                                        return Text(
                                          '- $qty bags${isFirst ? ' (first load)' : ''}',
                                        );
                                      }),
                                    ],
                                  );
                                } catch (_) {
                                  return const SizedBox.shrink();
                                }
                              },
                            ),

                            // Assistants section
                            const SizedBox(height: 12),
                            Builder(
                              builder: (c) {
                                try {
                                  final List<dynamic> assts =
                                      (report['assistants'] is List)
                                          ? List<dynamic>.from(
                                            report['assistants'] as List,
                                          )
                                          : <dynamic>[];
                                  if (assts.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Assistants:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      ...assts.map((a) {
                                        final assistant = a['assistant'] ?? a;
                                        final name =
                                            assistant?['user']?['name'] ??
                                            assistant?['user']?['email'] ??
                                            'N/A';
                                        final email =
                                            assistant?['user']?['email'] ?? '';
                                        final phone = assistant?['phone'] ?? '';
                                        final dept =
                                            assistant?['department'] ?? '';
                                        return Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text('- $name'),
                                            if (email.isNotEmpty ||
                                                phone.isNotEmpty ||
                                                dept.isNotEmpty)
                                              Text(
                                                '${email.isNotEmpty ? email : ''}${(email.isNotEmpty && phone.isNotEmpty) ? ' • ' : ''}${phone.isNotEmpty ? phone : ''}${(dept.isNotEmpty && (email.isNotEmpty || phone.isNotEmpty)) ? ' • ' : ''}${dept.isNotEmpty ? dept : ''}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.black54,
                                                ),
                                              ),
                                            const SizedBox(height: 6),
                                          ],
                                        );
                                      }),
                                    ],
                                  );
                                } catch (_) {
                                  return const SizedBox.shrink();
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                        if (status != 'APPROVED')
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              // Open the assistant assignment screen for this report
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder:
                                      (navCtx) => AssistantAssignmentScreen(
                                        report: report,
                                      ),
                                ),
                              );
                            },
                            child: const Text('Assign Assistant'),
                          ),
                        TextButton(
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final reason = await showDialog<String>(
                              context: context,
                              builder: (dCtx) {
                                String input = '';
                                return AlertDialog(
                                  title: const Text('Reject Report'),
                                  content: TextField(
                                    autofocus: true,
                                    decoration: const InputDecoration(
                                      hintText: 'Reason (required)',
                                    ),
                                    onChanged: (v) => input = v,
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(dCtx).pop(),
                                      child: const Text('Cancel'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () {
                                        if (input.trim().isEmpty) return;
                                        Navigator.of(dCtx).pop(input.trim());
                                      },
                                      child: const Text('Reject'),
                                    ),
                                  ],
                                );
                              },
                            );

                            if (reason == null || reason.trim().isEmpty) return;

                            try {
                              await DriverServices.rejectReport(
                                report['id'].toString(),
                                reason,
                              );
                              if (!mounted) return;
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Report rejected'),
                                  ),
                                );
                              }
                              _fetchReports();
                            } catch (e) {
                              if (!mounted) return;
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to reject: $e'),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text(
                            'Reject',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Inventory implemented in BagInventorySection

// Salary & Price Setting is implemented in SalaryPriceSection

// --- Settings Section ---
class _SettingsSection extends StatefulWidget {
  final double? commissionPerBag;
  final ValueChanged<double> onCommissionSet;
  const _SettingsSection({
    required this.commissionPerBag,
    required this.onCommissionSet,
  });
  @override
  State<_SettingsSection> createState() => _SettingsSectionState();
}

class _SettingsSectionState extends State<_SettingsSection> {
  final _commissionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.commissionPerBag != null) {
      _commissionController.text = widget.commissionPerBag!.toString();
    }
  }

  @override
  void dispose() {
    _commissionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Settings & Controls',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Color(0xFF0066CC),
          ),
        ),
        const SizedBox(height: 12),

        ListTile(
          leading: const Icon(Icons.info, color: Color(0xFF0066CC)),
          title: const Text('Company Info'),
          onTap: () {
            NavigationHelper.goToAbout(context);
          },
        ),
        ListTile(
          leading: const Icon(Icons.settings, color: Color(0xFF0066CC)),
          title: const Text('App Settings'),
          onTap: () {
            NavigationHelper.pushToSettings(context);
          },
        ),
      ],
    );
  }
}

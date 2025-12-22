import 'package:optiflow/screens/manager/bag_deliveries_screen.dart';
import 'package:optiflow/services/manager_services.dart';
import 'package:flutter/material.dart';

// Local helpers for deriving and rendering approval status for bagging records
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

class BagInventorySection extends StatefulWidget {
  const BagInventorySection({super.key});

  @override
  State<BagInventorySection> createState() => _BagInventorySectionState();
}

class _BagInventorySectionState extends State<BagInventorySection> {
  bool _loading = false;
  bool _loadingRecords = false;
  int _remaining = 0;
  int _deliveredTotal = 0;
  int _usedTotal = 0;
  List<Map<String, dynamic>> _baggingRecords = [];

  @override
  void initState() {
    super.initState();
    _loadSummary();
    _loadBaggingRecords();
  }

  Future<void> _loadBaggingRecords() async {
    if (!mounted) return;
    setState(() => _loadingRecords = true);
    try {
      final records = await ManagerServices.getAllBaggingRecords();
      if (!mounted) return;
      setState(() => _baggingRecords = records);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load bagging records: $e')),
      );
    } finally {
      setState(() => _loadingRecords = false);
    }
  }

  Future<void> _loadSummary() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final body = await ManagerServices.getBagInventorySummary();
      if (!mounted) return;
      setState(() {
        _deliveredTotal = (body['totalDelivered'] ?? 0) as int;
        _usedTotal = (body['totalUsed'] ?? 0) as int;
        _remaining = (body['remainingBags'] ?? 0) as int;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load inventory: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Bag Inventory',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Color(0xFF0066CC),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const BagDeliveriesScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.local_shipping_outlined),
                label: const Text('View Deliveries'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Inventory Summary Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child:
                          _loading
                              ? const Center(child: CircularProgressIndicator())
                              : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Current Stock',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0066CC),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  ListTile(
                                    leading: const Icon(
                                      Icons.inventory_2_outlined,
                                      color: Color(0xFF0066CC),
                                    ),
                                    title: const Text('Total Delivered'),
                                    trailing: Text(
                                      '$_deliveredTotal',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  ListTile(
                                    leading: const Icon(
                                      Icons.shopping_bag_outlined,
                                      color: Color(0xFF0066CC),
                                    ),
                                    title: const Text('Total Used'),
                                    trailing: Text(
                                      '$_usedTotal',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  ListTile(
                                    leading: const Icon(
                                      Icons.warehouse_outlined,
                                      color: Color(0xFF0066CC),
                                    ),
                                    title: const Text('Remaining Bags'),
                                    trailing: Text(
                                      '$_remaining',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF0066CC),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Center(
                                    child: TextButton.icon(
                                      onPressed: _loadSummary,
                                      icon: const Icon(Icons.refresh),
                                      label: const Text('Refresh'),
                                    ),
                                  ),
                                ],
                              ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Recent Bagging Records Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Recent Bagging Records',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0066CC),
                                ),
                              ),
                              if (!_loadingRecords)
                                TextButton.icon(
                                  onPressed: _loadBaggingRecords,
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Refresh'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _loadingRecords
                              ? const Center(child: CircularProgressIndicator())
                              : _baggingRecords.isEmpty
                              ? const Center(
                                child: Text('No bagging records found'),
                              )
                              : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _baggingRecords.length,
                                itemBuilder: (context, index) {
                                  final record = _baggingRecords[index];

                                  // Safely extract bagger name/user to avoid null access
                                  String baggerName = 'Bagger';
                                  try {
                                    final br = record['bagger'];
                                    if (br is Map) {
                                      final user = br['user'];
                                      if (user is Map) {
                                        baggerName =
                                            (user['name'] ??
                                                    user['email'] ??
                                                    baggerName)
                                                .toString();
                                      } else if (br['name'] != null) {
                                        baggerName = br['name'].toString();
                                      }
                                    } else if (record['baggerName'] != null) {
                                      baggerName =
                                          record['baggerName'].toString();
                                    }
                                  } catch (_) {
                                    // ignore and keep default
                                  }

                                  final bagsCount =
                                      record['bagsCount'] ??
                                      record['bags'] ??
                                      0;
                                  final recordDate =
                                      record['recordDate'] != null
                                          ? record['recordDate']
                                              .toString()
                                              .split('T')[0]
                                          : 'N/A';

                                  final status = _deriveStatusFrom(record);
                                  return ListTile(
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '$bagsCount bags',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        _statusChip(status),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Bagger: $baggerName'),
                                        Text('Date: $recordDate'),
                                      ],
                                    ),
                                    leading: const CircleAvatar(
                                      backgroundColor: Color(0xFF0066CC),
                                      child: Icon(
                                        Icons.person_outline,
                                        color: Colors.white,
                                      ),
                                    ),
                                    isThreeLine: true,
                                  );
                                },
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

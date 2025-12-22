import 'package:flutter/material.dart';
import 'package:optiflow/services/manager_services.dart';

class BagDeliveriesScreen extends StatefulWidget {
  const BagDeliveriesScreen({super.key});

  @override
  State<BagDeliveriesScreen> createState() => _BagDeliveriesScreenState();
}

class _BagDeliveriesScreenState extends State<BagDeliveriesScreen> {
  bool _loading = false;
  List<Map<String, dynamic>> _deliveries = [];
  
  // Controllers for the text fields
  final _deliveredController = TextEditingController();
  final _notesController = TextEditingController();
  final _supplierController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDeliveries();
  }

  @override
  void dispose() {
    _deliveredController.dispose();
    _notesController.dispose();
    _supplierController.dispose();
    super.dispose();
  }

  Future<void> _loadDeliveries() async {
    setState(() => _loading = true);
    try {
      final deliveries = await ManagerServices.getAllBagDeliveries();
      setState(() => _deliveries = deliveries);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load deliveries: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _submitDelivery() async {
    final qty = int.tryParse(_deliveredController.text);
    final notes = _notesController.text.trim();
    final supplierName = _supplierController.text.trim();
    
    if (qty == null || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid delivery quantity')),
      );
      return;
    }
    
    setState(() => _loading = true);
    try {
      await ManagerServices.postBagDelivery(qty, notes, supplierName);
      _deliveredController.clear();
      _notesController.clear();
      _supplierController.clear();
      await _loadDeliveries(); // Refresh the list
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery recorded successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to record delivery: $e')),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showAddDeliveryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record New Delivery'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _deliveredController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Delivered Quantity',
                  hintText: 'Enter number of bags',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _supplierController,
                decoration: const InputDecoration(
                  labelText: 'Supplier Name',
                  hintText: 'Enter supplier name',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Enter any additional notes',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitDelivery();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bag Deliveries',
          style: TextStyle(color: Color(0xFF0066CC)),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDeliveryDialog,
        backgroundColor: const Color(0xFF0066CC),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _deliveries.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No deliveries recorded yet'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _showAddDeliveryDialog,
                        child: const Text('Record First Delivery'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDeliveries,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _deliveries.length,
                    itemBuilder: (context, index) {
                      final delivery = _deliveries[index];
                      final manager = delivery['manager']?['user'];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: ListTile(
                          title: Text(
                            'Quantity: ${delivery['quantity']} bags',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              if (delivery['supplier']?.isNotEmpty ?? false)
                                Text('Supplier: ${delivery['supplier']}'),
                              if (delivery['notes']?.isNotEmpty ?? false)
                                Text('Notes: ${delivery['notes']}'),
                              Text(
                                'Recorded by: ${manager?['name'] ?? 'Unknown'}',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              Text(
                                'Date: ${delivery['deliveryDate']?.toString().split('T')[0] ?? 'N/A'}',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

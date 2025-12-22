import 'package:flutter/material.dart';

class InventoryManagerDashboardScreen extends StatefulWidget {
  const InventoryManagerDashboardScreen({super.key});

  @override
  State<InventoryManagerDashboardScreen> createState() =>
      _InventoryManagerDashboardScreenState();
}

class _InventoryManagerDashboardScreenState
    extends State<InventoryManagerDashboardScreen> {
  List<Map<String, dynamic>> inventory = [];

  final List<String> categories = ['Sachet', 'Bottle', 'Dispenser'];
  final Map<String, IconData> categoryIcons = {
    'Sachet': Icons.water_drop,
    'Bottle': Icons.local_drink,
    'Dispenser': Icons.local_shipping,
  };

  Future<void> _fetchInventory() async {
    // TODO: Replace with backend fetch
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() {
      inventory = inventory;
    });
  }

  Future<void> _addItem(Map<String, dynamic> item) async {
    setState(() {
      inventory.add(item);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item added!'), backgroundColor: Colors.green),
    );
  }

  Future<void> _editItem(int index, Map<String, dynamic> item) async {
    setState(() {
      inventory[index] = item;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item updated!'), backgroundColor: Colors.blue),
    );
  }

  Future<void> _deleteItem(int index) async {
    setState(() {
      inventory.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item deleted!'), backgroundColor: Colors.red),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchInventory();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x220066CC),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: SafeArea(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Centered title and logo
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.inventory_2_rounded,
                        color: Color(0xFF0066CC), size: 32),
                    SizedBox(width: 10),
                    Text(
                      'Inventory',
                      style: TextStyle(
                        color: Color(0xFF0066CC),
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                // Back button at the far left
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Color(0xFF0066CC)),
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Back',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchInventory,
        child: inventory.isEmpty
            ? const Center(
                child: Text(
                  'No items in inventory.',
                  style: TextStyle(color: Colors.grey, fontSize: 18),
                ),
              )
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: categories.map((cat) {
                  final items = inventory
                      .asMap()
                      .entries
                      .where((entry) => entry.value['category'] == cat)
                      .toList();
                  if (items.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              categoryIcons[cat],
                              color: const Color(0xFF0066CC),
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              cat,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0066CC),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...items.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF0066CC),
                              child: Text(
                                item['name'][0].toUpperCase(),
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(
                              item['name'],
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 18),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                'Qty: ${item['quantity']}   Price: GHS ${item['price']}',
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Color(0xFF0066CC)),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AddEditInventoryDialog(
                                        onSave: (newItem) =>
                                            _editItem(index, newItem),
                                        initial: item,
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteItem(index),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                }).toList(),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0066CC),
        icon: const Icon(Icons.add),
        label: const Text(
          'Add Item',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AddEditInventoryDialog(
              onSave: _addItem,
            ),
          );
        },
      ),
    );
  }
}

class AddEditInventoryDialog extends StatefulWidget {
  final void Function(Map<String, dynamic> item) onSave;
  final Map<String, dynamic>? initial;
  const AddEditInventoryDialog({required this.onSave, this.initial, super.key});

  @override
  State<AddEditInventoryDialog> createState() => _AddEditInventoryDialogState();
}

class _AddEditInventoryDialogState extends State<AddEditInventoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _qtyController = TextEditingController();
  final _priceController = TextEditingController();
  String? _selectedCategory;

  final List<String> _categories = ['Sachet', 'Bottle', 'Dispenser'];

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _selectedCategory = widget.initial!['category'];
      _nameController.text = widget.initial!['name'] ?? '';
      _qtyController.text = widget.initial!['quantity']?.toString() ?? '';
      _priceController.text = widget.initial!['price']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isEdit ? 'Edit Item' : 'Add Inventory Item',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Color(0xFF0066CC),
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  items: _categories
                      .map((cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(cat),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val),
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) =>
                      val == null ? 'Please select a category' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Item Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) =>
                      val == null || val.isEmpty ? 'Enter item name' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Enter quantity';
                    final n = int.tryParse(val);
                    if (n == null || n < 0) return 'Enter a valid quantity';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Price (GHS)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Enter price';
                    final n = double.tryParse(val);
                    if (n == null || n < 0) return 'Enter a valid price';
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0066CC),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                      ),
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          widget.onSave({
                            'category': _selectedCategory,
                            'name': _nameController.text.trim(),
                            'quantity': int.parse(_qtyController.text),
                            'price': double.parse(_priceController.text),
                          });
                          Navigator.pop(context);
                        }
                      },
                      child: Text(isEdit ? 'Update' : 'Add'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
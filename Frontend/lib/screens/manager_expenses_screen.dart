import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:optiflow/models/expense_category.dart';
import 'package:optiflow/services/manager_services.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  ExpenseCategory _selectedCategory = ExpenseCategory.Others;

  List<Map<String, dynamic>> _expenses = [];
  double _totalExpenses = 0.0;
  bool _isLoading = false;
  String? _error;
  bool _isEditMode = false;
  int? _editingExpenseId;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ManagerServices.getExpenses();
      setState(() {
        _expenses = List<Map<String, dynamic>>.from(response['data']);
        _totalExpenses = response['totalSpent'].toDouble();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load expenses: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _createOrUpdateExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      if (_isEditMode && _editingExpenseId != null) {
        await ManagerServices.updateExpense(
          _editingExpenseId!,
          category: _selectedCategory.toString(),
          amount: double.parse(_amountController.text),
          expenseDate: _selectedDate.toIso8601String(),
          description:
              _descriptionController.text.isEmpty
                  ? null
                  : _descriptionController.text,
        );
      } else {
        await ManagerServices.createExpense(
          category: _selectedCategory.toString(),
          amount: double.parse(_amountController.text),
          expenseDate: _selectedDate.toIso8601String(),
          description:
              _descriptionController.text.isEmpty
                  ? null
                  : _descriptionController.text,
        );
      }

      // Clear form and reload expenses
      _resetForm();
      await _loadExpenses();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'Expense updated successfully'
                  : 'Expense created successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to ${_isEditMode ? 'update' : 'create'} expense: $e';
        _isLoading = false;
      });
    }
  }

  void _resetForm() {
    setState(() {
      _amountController.clear();
      _descriptionController.clear();
      _selectedDate = DateTime.now();
      _selectedCategory = ExpenseCategory.Others;
      _isEditMode = false;
      _editingExpenseId = null;
    });
  }

  void _editExpense(Map<String, dynamic> expense) {
    setState(() {
      _isEditMode = true;
      _editingExpenseId = expense['id'];
      _selectedCategory = ExpenseCategory.values.firstWhere(
        (cat) => cat.toString() == expense['category'],
      );
      _amountController.text = expense['amount'].toString();
      _descriptionController.text = expense['description'] ?? '';
      _selectedDate = DateTime.parse(expense['expenseDate']);
    });
    _showExpenseDialog();
  }

  Future<void> _deleteExpense(int id) async {
    try {
      await ManagerServices.deleteExpense(id);
      await _loadExpenses();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Expense deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete expense: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(), // Only allow dates up to today
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Color(0xFF0066CC)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
      // Close and reopen dialog to refresh the date display
      if (mounted) {
        Navigator.of(context).pop();
        _showExpenseDialog();
      }
    }
  }

  void _showExpenseDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(_isEditMode ? 'Edit Expense' : 'Add New Expense'),
            content: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<ExpenseCategory>(
                      initialValue: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        hintText: 'Select expense category',
                      ),
                      items:
                          ExpenseCategory.values.map((category) {
                            return DropdownMenuItem(
                              value: category,
                              child: Text(category.toString()),
                            );
                          }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedCategory = value);
                        }
                      },
                      validator:
                          (value) =>
                              value == null ? 'Please select a category' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        prefixText: 'GHS ',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter an amount';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description (Optional)',
                        hintText: 'Add any additional notes',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      title: const Text('Date'),
                      subtitle: Text(
                        DateFormat('MMM dd, yyyy').format(_selectedDate),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: _selectDate,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _resetForm();
                  Navigator.pop(context);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  await _createOrUpdateExpense();
                  if (!mounted) return;
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0066CC),
                ),
                child: Text(_isEditMode ? 'Update' : 'Save'),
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
          'Expenses Management',
          style: TextStyle(
            color: Color(0xFF0066CC),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 2,
        iconTheme: const IconThemeData(color: Color(0xFF0066CC)),
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
              : Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      itemCount: _expenses.length,
                      itemBuilder: (context, index) {
                        final expense = _expenses[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(expense['category']),
                                Text(
                                  'GHS ${expense['amount'].toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0066CC),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (expense['description'] != null &&
                                    expense['description']
                                        .toString()
                                        .isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(expense['description']),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    DateFormat('MMM dd, yyyy').format(
                                      DateTime.parse(expense['expenseDate']),
                                    ),
                                    style: const TextStyle(
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _editExpense(expense),
                                  color: Colors.blue,
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed:
                                      () => _deleteExpense(expense['id']),
                                  color: Colors.red,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0066CC),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(0, 0, 0, 0.1),
                          blurRadius: 10,
                          offset: Offset(0, -5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        const Text(
                          'Total Expenses:',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'GHS ${_totalExpenses.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      floatingActionButton: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          child: FloatingActionButton.extended(
            onPressed: _showExpenseDialog,
            backgroundColor: const Color(0xFF0066CC),
            icon: const Icon(Icons.add),
            label: const Text('Create Expense'),
            elevation: 4,
            highlightElevation: 8,
          ),
        ),
      ),
    );
  }
}

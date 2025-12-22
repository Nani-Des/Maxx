import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:optiflow/services/salary_service.dart';

// Note: This screen provides a UI for employee salary viewing.
// It includes date range pickers, a refresh button, and a list area for salary records.

class EmployeeSalaryScreen extends StatefulWidget {
  const EmployeeSalaryScreen({super.key});

  @override
  State<EmployeeSalaryScreen> createState() => _EmployeeSalaryScreenState();
}

class _EmployeeSalaryScreenState extends State<EmployeeSalaryScreen> {
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _loading = false;
  String? _error;

  // Placeholder salary data
  List<Map<String, dynamic>> _salaries = [];

  final DateFormat _fmt = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    // default to current month
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, 1);
    _toDate = DateTime(now.year, now.month, now.day);

    _fetchSalaries();
  }

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _fromDate = picked);
    }
  }

  Future<void> _pickToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _toDate = picked);
    }
  }

  Future<void> _fetchSalaries() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Determine the user's role/department so we call the correct endpoint
      final start = _fromDate?.toIso8601String();
      final end = _toDate?.toIso8601String();

      _salaries = await SalaryService.getMySalaries(
        startDate: start,
        endDate: end,
      );
      // We now rely only on SalaryRecord rows to show salaries (including fixed-department employees).
      // If no SalaryRecord rows were returned, we'll show a generic 'Salary not found' message in the UI.
    } catch (e) {
      _error = e.toString();
    } finally {
      setState(() => _loading = false);
    }
  }

  Widget _buildRecord(Map<String, dynamic> r) {
    return Card(
      child: ListTile(
        title: Text(
          'Period: ${_safeFormatDate(r['startDate'])} → ${_safeFormatDate(r['endDate'])}',
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gross: GHS${_money(r['grossAmount'])}'),
            Text('Advances: GHS${_money(r['advances'])}'),
            Text('Net: GHS${_money(r['netAmount'])}'),
            Text('Outstanding Advances: GHS${_money(r['outstandingAdvances'])}'),
            const SizedBox(height: 6),
            // New persisted totals
            Text('Total Debt: GHS${_money(r['totalDebt'])}'),
            Text('Old Debt Paid: GHS${_money(r['totalOldDebtPaid'])}'),
            Text('Driver Debt Share: GHS${_money(r['driverDebtShare'])}'),
            Text('Assistant Debt (combined): GHS${_money(r['assistantCombinedDebtShare'])}'),
            Text('Quantity Sold: ${r['quantitySold'] ?? 0}'),
            Text('Commission Earned: GHS${_money(r['commissionEarned'])}'),
            Text('Fixed Salary: GHS${_money(r['fixedSalary'])}'),
            const SizedBox(height: 6),
            // Per-report breakdown (expandable)
            if (r['details'] != null && r['details']['perReportBreakdown'] != null)
              ExpansionTile(
                title: const Text('Per-report breakdown'),
                children: (r['details']['perReportBreakdown'] as List<dynamic>)
                    .map<Widget>((pr) {
                  final date = _safeFormatDate(pr['reportDate']);
                  return ListTile(
                    dense: true,
                    title: Text('Report: ${pr['reportId'] ?? ''} • $date'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Amount Sold: GHS${_money(pr['amountSold'])}'),
                        Text('Debt: GHS${_money(pr['debtAmount'])}'),
                        Text('Old Debt Paid: GHS${_money(pr['oldDebtPaid'])}'),
                        Text('Report Net Debt: GHS${_money(pr['reportNetDebt'])}'),
                        Text('Driver Share: GHS${_money(pr['driverShare'])}'),
                        Text('Assistant Share (per assistant): GHS${_money(pr['assistantSharePerAssistant'])} • Count: ${pr['assistantCount'] ?? 0}'),
                      ],
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  String _money(dynamic v) {
    try {
      if (v == null) return '0.00';
      if (v is num) return v.toDouble().toStringAsFixed(2);
      final parsed = double.tryParse(v.toString());
      if (parsed != null) return parsed.toStringAsFixed(2);
      return v.toString();
    } catch (_) {
      return v?.toString() ?? '0.00';
    }
  }

  String _safeFormatDate(dynamic value) {
    try {
      if (value == null) return 'N/A';
      if (value is String) {
        final dt = DateTime.tryParse(value);
        if (dt != null) return _fmt.format(dt);
        // try to parse numeric timestamp string
        final numVal = int.tryParse(value);
        if (numVal != null) {
          return _fmt.format(DateTime.fromMillisecondsSinceEpoch(numVal));
        }
        return value.toString();
      }
      if (value is int) {
        return _fmt.format(DateTime.fromMillisecondsSinceEpoch(value));
      }
      if (value is DateTime) return _fmt.format(value);
      return value.toString();
    } catch (e) {
      return 'N/A';
    }
  }

  // Fixed-setting fallback removed: salaries are taken from SalaryRecord model only.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchSalaries,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickFromDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'From'),
                      child: Text(
                        _fromDate == null ? 'Select' : _fmt.format(_fromDate!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: _pickToDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'To'),
                      child: Text(
                        _toDate == null ? 'Select' : _fmt.format(_toDate!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _fetchSalaries,
                  child: const Text('Filter'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? Center(child: Text('Error: ${_error!}'))
                      : _salaries.isEmpty
                      ? const Center(
                        child: Text('Salary not found for the selected range'),
                      )
                      : ListView.builder(
                        itemCount: _salaries.length,
                        itemBuilder: (ctx, i) => _buildRecord(_salaries[i]),
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

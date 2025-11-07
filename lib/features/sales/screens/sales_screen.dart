// lib/features/sales/screens/sales_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:intl/intl.dart';

class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  void _showSalesDialog(BuildContext context, {Map<String, dynamic>? sale}) {
    showDialog(
      context: context,
      builder: (context) => SalesDialog(sale: sale),
    );
  }

  Future<void> _deleteSale(BuildContext context, String saleId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.hasAccess(['admin', 'manager'])) {
      Fluttertoast.showToast(
        msg: 'Access denied: Only admin or manager can delete',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this sale?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: context.customColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
           try {
        await FirebaseFirestore.instance.collection('sales').doc(saleId).delete();
        Fluttertoast.showToast(
          msg: 'Sale deleted successfully',
          backgroundColor: context.customColors.success,
          textColor: Colors.white,
        );
      } catch (e) {
        Fluttertoast.showToast(
          msg: 'Error deleting sale: $e',
          backgroundColor: context.customColors.error,
          textColor: Colors.white,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final currency = appProvider.currencySymbol;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${appProvider.businessName} Sales',
          style: Theme.of(context).textTheme.displayMedium,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.signOut(context);
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Sales Management',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                ElevatedButton(
                  onPressed: () => _showSalesDialog(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFea580c),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  child: Text(
                    'Add Sales',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('sales').orderBy('date', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    Fluttertoast.showToast(
                      msg: 'Error loading sales: ${snapshot.error}',
                      backgroundColor: context.customColors.error,
                      textColor: Colors.white,
                    );
                    return const Center(child: Text('Error loading sales'));
                  }

                  final sales = snapshot.data!.docs;
                  if (sales.isEmpty) {
                    return Center(
                      child: Text(
                        'No sales data available',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minWidth: constraints.maxWidth),
                          child: DataTable(
                            columnSpacing: 12,
                            headingRowColor: WidgetStateProperty.all(Colors.orange.shade50),
                            columns: const [
                              DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Bill Name')),
                              DataColumn(label: Text('Total Amount')),
                             // DataColumn(label: Text('Total Quantity')),
                              DataColumn(label: Text('Created By')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: sales.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final categories = List<Map<String, dynamic>>.from(data['categories'] ?? []);
                              final date = data['date'] is Timestamp
                                  ? (data['date'] as Timestamp).toDate()
                                  : DateTime.parse(data['date'].toString());

                              return DataRow(
                                cells: [
                                  DataCell(Text(DateFormat('dd/MM/yyyy').format(date))),
                                  DataCell(
                                    Wrap(
                                      spacing: 4,
                                      children: categories.map((cat) => Chip(
                                        label: Text(cat['name'] ?? ''),
                                        backgroundColor: context.customColors.info.withOpacity(0.2),
                                        labelStyle: TextStyle(color: context.customColors.info),
                                      )).toList(),
                                    ),
                                  ),
                                  DataCell(Text('$currency${(data['totalAmount'] ?? 0).toStringAsFixed(2)}')),
                                 // DataCell(Text('${data['totalQuantity'] ?? 0}')),
                                  DataCell(FutureBuilder<DocumentSnapshot>(
                                    future: FirebaseFirestore.instance.collection('users').doc(data['createdBy']).get(),
                                    builder: (context, userSnapshot) {
                                      if (!userSnapshot.hasData) return const Text('Loading...');
                                      final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
                                      return Text(userData?['name'] ?? 'Unknown');
                                    },
                                  )),
                                  DataCell(Row(
                                    children: [
                                      if (authProvider.hasAccess(['admin', 'manager']))
                                        IconButton(
                                          icon: Icon(Icons.edit, color: context.customColors.info),
                                          onPressed: () => _showSalesDialog(context, sale: {...data, 'id': doc.id}),
                                        ),
                                      if (authProvider.hasAccess(['admin', 'manager']))
                                        IconButton(
                                          icon: Icon(Icons.delete, color: context.customColors.error),
                                          onPressed: () => _deleteSale(context, doc.id),
                                        ),
                                    ],
                                  )),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// SalesDialog — FULLY WORKING (Keep This!)
class SalesDialog extends StatefulWidget {
  final Map<String, dynamic>? sale;
  const SalesDialog({super.key, this.sale});
  @override
  _SalesDialogState createState() => _SalesDialogState();
}

class _SalesDialogState extends State<SalesDialog> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  final List<Map<String, dynamic>> _categories = [
    {'name': '', 'amount': 0.0, 'quantity': 0},
  ];
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.sale != null) {
      _selectedDate = DateTime.parse(widget.sale!['date']);
      _categories.clear();
      _categories.addAll(List<Map<String, dynamic>>.from(widget.sale!['categories']));
      _notesController.text = widget.sale!['notes'] ?? '';
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  double get _totalAmount => _categories.fold(0, (sum, cat) => sum + (cat['amount'] as num).toDouble());
  int get _totalQuantity => _categories.fold(0, (sum, cat) => sum + (cat['quantity'] as num).toInt());

  Future<void> _saveSale(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final saleId = widget.sale?['id'] ?? const Uuid().v4();

    final saleData = {
      'date': _selectedDate.toIso8601String(),
      'categories': _categories,
      'totalAmount': _totalAmount,
      'totalQuantity': _totalQuantity,
      'notes': _notesController.text,
      'createdBy': authProvider.user!.uid,
    };

    try {
      await FirebaseFirestore.instance.collection('sales').doc(saleId).set(saleData);
      Fluttertoast.showToast(
        msg: widget.sale == null ? 'Sale added successfully' : 'Sale updated successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      Navigator.pop(context);
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving sale: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = Provider.of<AppProvider>(context).currencySymbol;

    return AlertDialog(
      title: Text(widget.sale == null ? 'Add Sale' : 'Edit Sale'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Date', style: Theme.of(context).textTheme.bodyMedium),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _selectedDate = picked);
                },
                child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
              ),
              const SizedBox(height: 16),
              Text('Bills', style: Theme.of(context).textTheme.bodyMedium),
              ..._categories.asMap().entries.map((entry) {
                final index = entry.key;
                final category = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child:Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: category['name'],
                          decoration: const InputDecoration(labelText: 'Bill Name'),
                          validator: (value) => value!.isEmpty ? 'Required' : null,
                          onChanged: (value) => setState(() => category['name'] = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: category['amount'].toString(),
                          decoration: InputDecoration(labelText: 'Amount ($currency)'),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value!.isEmpty) return 'Required';
                            final amount = double.tryParse(value);
                            return amount == null || amount < 0 ? 'Invalid' : null;
                          },
                          onChanged: (value) => setState(() => category['amount'] = double.tryParse(value) ?? 0.0),
                        ),
                      ),
                      const SizedBox(width: 8),
                     // Expanded(
                      //  child: TextFormField(
                      //    initialValue: category['quantity'].toString(),
                       //   decoration: const InputDecoration(labelText: 'Quantity'),
                       //   keyboardType: TextInputType.number,
                       //   validator: (value) {
                       //     if (value!.isEmpty) return 'Required';
                       //     final qty = int.tryParse(value);
                       //     return qty == null || qty < 0 ? 'Invalid' : null;
                        //  },
                        //  onChanged: (value) => setState(() => category['quantity'] = int.tryParse(value) ?? 0),
                       // ),
                      //),
                      if (_categories.length > 1)
                        IconButton(
                          icon: Icon(Icons.remove_circle, color: context.customColors.error),
                          onPressed: () => setState(() => _categories.removeAt(index)),
                        ),
                    ],
                  ),
                );
              }),
              TextButton.icon(
                onPressed: () => setState(() => _categories.add({'name': '', 'amount': 0.0, 'quantity': 0})),
                icon: Icon(Icons.add_circle, color: context.customColors.success),
                label: const Text('Add Bills'),
              ),
              const SizedBox(height: 16),
              Text(
                'Total Amount: $currency${_totalAmount.toStringAsFixed(2)}',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.amber),
              ),
              Text('Total Quantity: $_totalQuantity', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(labelText: 'Notes (Optional)'),
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => _saveSale(context), child: const Text('Save')),
      ],
    );
  }
}
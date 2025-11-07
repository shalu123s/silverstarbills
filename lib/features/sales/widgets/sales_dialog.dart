import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:intl/intl.dart';

class SalesDialog extends StatefulWidget {
  final Map<String, dynamic>? sale;

  const SalesDialog({super.key, this.sale});

  @override
  _SalesDialogState createState() => _SalesDialogState();
}

class _SalesDialogState extends State<SalesDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _selectedDate;
  final List<Map<String, dynamic>> _categories = [
    {'name': '', 'amount': 0.0, 'quantity': 0},
  ];
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.sale != null
        ? DateTime.parse(widget.sale!['date'])
        : DateTime.now();
    if (widget.sale != null) {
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

  // Calculate totals
  double get _totalAmount => _categories.fold(0, (sum, cat) => sum + (cat['amount'] as num).toDouble());
  int get _totalQuantity => _categories.fold(0, (sum, cat) => sum + (cat['quantity'] as num).toInt());

  // Save sale to Firestore
  Future<void> _saveSale(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final saleId = widget.sale?['id'] ?? const Uuid().v4();

    final saleData = {
      'date': _selectedDate.toIso8601String(),
      'categories': _categories,
      'totalAmount': _totalAmount,
      'totalQuantity': _totalQuantity,
      'notes': _notesController.text.isEmpty ? null : _notesController.text,
      'createdBy': authProvider.user!.uid,
    };

    try {
      await FirebaseFirestore.instance.collection('sales').doc(saleId).set(saleData, SetOptions(merge: widget.sale != null));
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
              // Date Picker
              Text('Date', style: Theme.of(context).textTheme.bodyMedium),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
                child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
              ),
              const SizedBox(height: 16),

              // Categories
              Text('Categories', style: Theme.of(context).textTheme.bodyMedium),
              ..._categories.asMap().entries.map((entry) {
                final index = entry.key;
                final category = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: category['name'],
                          decoration: const InputDecoration(labelText: 'Category Name'),
                          validator: (value) => Validators.validateRequired(value, 'Category name'),
                          onChanged: (value) => setState(() => category['name'] = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: category['amount'].toString(),
                          decoration: InputDecoration(labelText: 'Amount ($currency)'),
                          keyboardType: TextInputType.number,
                          validator: (value) => Validators.validateNumeric(value, 'Amount', allowNegative: false),
                          onChanged: (value) => setState(() => category['amount'] = double.tryParse(value) ?? 0.0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: category['quantity'].toString(),
                          decoration: const InputDecoration(labelText: 'Quantity'),
                          keyboardType: TextInputType.number,
                          validator: (value) => Validators.validateNumeric(value, 'Amount', allowNegative: false),
                          onChanged: (value) => setState(() => category['quantity'] = int.tryParse(value) ?? 0),
                        ),
                      ),
                      if (_categories.length > 1)
                        IconButton(
                          icon: Icon(Icons.remove_circle, color: context.customColors.error),
                          onPressed: () => setState(() => _categories.removeAt(index)),
                        ),
                    ],
                  ),
                );
              }).toList(),
              TextButton.icon(
                onPressed: () => setState(() => _categories.add({'name': '', 'amount': 0.0, 'quantity': 0})),
                icon: Icon(Icons.add_circle, color: context.customColors.success),
                label: const Text('Add Category'),
              ),
              const SizedBox(height: 16),

              // Totals
              Text(
                'Total Amount: $currency${_totalAmount.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber,
                ),
              ),
              Text(
                'Total Quantity: $_totalQuantity',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),

              // Notes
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
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => _saveSale(context),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
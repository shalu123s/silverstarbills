// lib/features/expenses/widgets/expense_dialog.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/expense_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:uuid/uuid.dart';

class ExpenseDialog extends StatefulWidget {
  final ExpenseModel? expense; // null = Add, not null = Edit

  const ExpenseDialog({super.key, this.expense});

  @override
  State<ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<ExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _categoryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.expense != null) {
      _categoryCtrl.text = widget.expense!.category;
      _descCtrl.text = widget.expense!.description;
      _amountCtrl.text = widget.expense!.amount.toStringAsFixed(2);
      _selectedDate = widget.expense!.date;
    }
  }

  @override
  void dispose() {
    _categoryCtrl.dispose();
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    final firestore = Provider.of<FirestoreService>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final expense = ExpenseModel(
      id: widget.expense?.id ?? const Uuid().v4(),
      date: _selectedDate,
      category: _categoryCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      amount: double.parse(_amountCtrl.text),
      createdBy: auth.user!.uid,
      notes: null,
      updatedBy: widget.expense != null ? auth.user!.uid : null,
      updatedAt: widget.expense != null ? DateTime.now() : null,
    );

    final success = await firestore.saveExpense(context, expense);
    if (success) {
      if (mounted) {
        Navigator.pop(context);
        ToastUtils.showSuccess(
          context,
          widget.expense == null ? 'Expense added!' : 'Expense updated!',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.read<AppProvider>().currencySymbol;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        widget.expense == null ? 'Add Expense' : 'Edit Expense',
        style: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: context.customColors.textPrimary,
        ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Category
              _buildTextField(
                controller: _categoryCtrl,
                label: 'Category',
                hint: 'e.g. Rent, Utilities',
                validator: (v) => Validators.validateRequired(v, 'Category'),
              ),
              const SizedBox(height: 16),

              // Description
              _buildTextField(
                controller: _descCtrl,
                label: 'Description',
                hint: 'Brief note about expense',
                maxLines: 3,
                validator: (v) => Validators.validateRequired(v, 'Description'),
              ),
              const SizedBox(height: 16),

              // Amount
              _buildTextField(
                controller: _amountCtrl,
                label: 'Amount ($currency)',
                hint: '0.00',
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (v) => Validators.validatePositiveNumber(v, 'Amount', context),
              ),
              const SizedBox(height: 16),

              // Date Picker
              _buildDateField(context),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: GoogleFonts.inter(
              color: context.customColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => _save(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.customColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          child: Text(
            widget.expense == null ? 'Add' : 'Update',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }

  // Reusable TextField
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: GoogleFonts.inter(
          color: context.customColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.customColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.customColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      style: GoogleFonts.inter(fontSize: 15),
      validator: validator,
    );
  }

  // Date Picker Field
  Widget _buildDateField(BuildContext context) {
    return TextFormField(
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Date',
        labelStyle: GoogleFonts.inter(
          color: context.customColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.customColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.customColors.primary, width: 2),
        ),
        suffixIcon: Icon(Icons.calendar_today, color: context.customColors.primary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      controller: TextEditingController(
        text: customDateUtils.DateUtils.formatDate(_selectedDate),
      ),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(
                  primary: context.customColors.primary,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          setState(() => _selectedDate = picked);
        }
      },
      validator: (_) => _selectedDate.isBefore(DateTime.now().add(const Duration(days: 1)))
          ? null
          : 'Invalid date',
    );
  }
}
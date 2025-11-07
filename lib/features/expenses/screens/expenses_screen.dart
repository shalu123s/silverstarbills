import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/expense_model.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/features/expenses/widgets/expense_dialog.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:uuid/uuid.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final firestore = Provider.of<FirestoreService>(context);
    final isAdminOrManager = auth.hasAccess(['admin', 'manager']);
    final currency = context.read<AppProvider>().currencySymbol;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Expenses', style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: context.customColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => showDialog(context: context, builder: (_) => const ExpenseDialog()),
          ),
        ],
      ),
      body: StreamBuilder<List<ExpenseModel>>(
        stream: isAdminOrManager
            ? firestore.streamExpenses()
            : firestore.streamExpensesByUser(auth.user!.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error loading expenses', style: GoogleFonts.inter(color: context.customColors.error)));
          }

          final expenses = snapshot.data ?? [];
          if (expenses.isEmpty) {
            return Center(child: Text('No expenses yet', style: GoogleFonts.inter(color: context.customColors.textSecondary)));
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 16,
              columns: [
                _col('Date'),
                _col('Category'),
                _col('Description'),
                _col('Amount ($currency)'),
                _col('Created By'),
                if (isAdminOrManager) _col('Actions'),
              ],
              rows: expenses.map((e) => DataRow(cells: [
                    DataCell(Text(customDateUtils.DateUtils.formatDate(e.date), style: GoogleFonts.inter())),
                    DataCell(Text(e.category, style: GoogleFonts.inter())),
                    DataCell(Text(e.description, style: GoogleFonts.inter(), maxLines: 2, overflow: TextOverflow.ellipsis)),
                    DataCell(Text('$currency${e.amount.toStringAsFixed(2)}', style: GoogleFonts.inter())),
                    DataCell(
                      FutureBuilder<UserModel?>(
                        future: firestore.getUserById(e.createdBy, context),
                        builder: (_, snap) => Text(snap.data?.name ?? 'Unknown', style: GoogleFonts.inter()),
                      ),
                    ),
                    if (isAdminOrManager)
                      DataCell(
                        Row(
                          children: [
                            IconButton(icon: Icon(Icons.edit, color: context.customColors.primary), onPressed: () => showDialog(context: context, builder: (_) => ExpenseDialog(expense: e))),
                            IconButton(icon: Icon(Icons.delete, color: context.customColors.error), onPressed: () => _delete(context, e.id)),
                          ],
                        ),
                      ),
                  ])).toList(),
            ),
          );
        },
      ),
    );
  }

  DataColumn _col(String label) => DataColumn(label: Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.w600)));

  Future<void> _delete(BuildContext context, String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Confirm Delete', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: Text('This action cannot be undone.', style: GoogleFonts.inter()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel', style: GoogleFonts.inter(color: context.customColors.textSecondary))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: context.customColors.error),
            child: Text('Delete', style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await Provider.of<FirestoreService>(context, listen: false).deleteExpense(context, id);
      if (success) ToastUtils.showSuccess(context, 'Expense deleted');
    }
  }
}
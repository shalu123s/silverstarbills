// lib/features/expenses/widgets/expenses_table.dart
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
import 'package:ss_bill_management/features/expenses/widgets/expense_dialog.dart';
import 'package:ss_bill_management/theme.dart';

class ExpensesTable extends StatelessWidget {
  const ExpensesTable({super.key});

  // Show edit dialog
  void _showEditDialog(BuildContext context, ExpenseModel expense) {
    showDialog(
      context: context,
      builder: (_) => ExpenseDialog(expense: expense),
    );
  }

  // Delete expense with confirmation
  Future<void> _deleteExpense(BuildContext context, String expenseId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Confirm Delete', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: Text('This action cannot be undone.', style: GoogleFonts.inter()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: context.customColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: context.customColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Delete', style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await Provider.of<FirestoreService>(context, listen: false)
          .deleteExpense(context, expenseId);
      if (success) {
        ToastUtils.showSuccess(context, 'Expense deleted');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final firestore = Provider.of<FirestoreService>(context);
    final isAdminOrManager = auth.hasAccess(['admin', 'manager']);
    final currency = context.read<AppProvider>().currencySymbol;

    return StreamBuilder<List<ExpenseModel>>(
      stream: isAdminOrManager
          ? firestore.streamExpenses()
          : firestore.streamExpensesByUser(auth.user!.uid),
      builder: (context, snapshot) {
        // Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Error
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load expenses',
              style: GoogleFonts.inter(color: context.customColors.error),
            ),
          );
        }

        final expenses = snapshot.data ?? [];

        if (expenses.isEmpty) {
          return Center(
            child: Text(
              'No expenses recorded yet',
              style: GoogleFonts.inter(color: context.customColors.textSecondary),
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
               // headingRowColor: WidgetStateProperty.all(context.customColors.surface),
                columnSpacing: 16,
                dataRowHeight: 60,
                columns: [
                  _buildHeader('Date'),
                  _buildHeader('Category'),
                  _buildHeader('Description'),
                  _buildHeader('Amount ($currency)'),
                  _buildHeader('Created By'),
                  if (isAdminOrManager) _buildHeader('Actions'),
                ],
                rows: expenses.map((expense) {
                  return DataRow(
                    cells: [
                      // Date
                      DataCell(
                        Text(
                          customDateUtils.DateUtils.formatDate(expense.date),
                          style: GoogleFonts.inter(fontSize: 13),
                        ),
                      ),

                      // Category
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(expense.category),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            expense.category,
                            style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),

                      // Description
                      DataCell(
                        SizedBox(
                          width: isMobile ? 100 : 180,
                          child: Text(
                            expense.description,
                            style: GoogleFonts.inter(fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),

                      // Amount
                      DataCell(
                        Text(
                          '$currency${expense.amount.toStringAsFixed(2)}',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: context.customColors.error,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      // Created By
                      DataCell(
                        FutureBuilder<UserModel?>(
                          future: firestore.getUserById(expense.createdBy, context),
                          builder: (context, userSnap) {
                            final name = userSnap.data?.name ?? 'Unknown';
                            return Text(
                              name,
                              style: GoogleFonts.inter(fontSize: 13),
                            );
                          },
                        ),
                      ),

                      // Actions (Admin/Manager only)
                      if (isAdminOrManager)
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _actionButton(
                                icon: Icons.edit,
                                color: context.customColors.primary,
                                onTap: () => _showEditDialog(context, expense),
                              ),
                              const SizedBox(width: 8),
                              _actionButton(
                                icon: Icons.delete,
                                color: context.customColors.error,
                                onTap: () => _deleteExpense(context, expense.id),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                }).toList(),
              ),
            );
          },
        );
      },
    );
  }

  // Helper: Header text
  DataColumn _buildHeader(String text) {
    return DataColumn(
      label: Text(
        text,
        style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }

  // Helper: Action button with hover
  Widget _actionButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }

  // Category color mapping
  Color _getCategoryColor(String category) {
    final map = {
      'Rent': Colors.purple,
      'Utilities': Colors.blue,
      'Salary': Colors.green,
      'Maintenance': Colors.orange,
      'Supplies': Colors.teal,
    };
    return map[category] ?? Colors.grey;
  }
}
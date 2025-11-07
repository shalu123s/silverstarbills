// lib/features/expenses/expenses_repository.dart
import 'package:flutter/material.dart';
import 'package:ss_bill_management/core/models/expense_model.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:uuid/uuid.dart';

class ExpensesRepository {
  final FirestoreService _firestoreService;
  final AuthProvider _authProvider;

  ExpensesRepository({
    required FirestoreService firestoreService,
    required AuthProvider authProvider,
  })  : _firestoreService = firestoreService,
        _authProvider = authProvider;

  // ADD OR UPDATE EXPENSE (NO FILE UPLOAD)
  Future<bool> saveExpense(
    BuildContext context, {
    required String category,
    required String description,
    required double amount,
    required DateTime date,
    ExpenseModel? existingExpense,
  }) async {
    try {
      // ROLE CHECK: Only admin/manager can edit
      if (existingExpense != null && !_authProvider.hasAccess(['admin', 'manager'])) {
        ToastUtils.showError(context, 'Access denied: Only admin or manager can edit expenses');
        return false;
      }

      final expense = ExpenseModel(
        id: existingExpense?.id ?? const Uuid().v4(),
        date: date,
        category: category,
        description: description,
        amount: amount,
        createdBy: _authProvider.user!.uid,
        notes: null, // Optional field
        updatedBy: existingExpense != null ? _authProvider.user!.uid : null,
        updatedAt: existingExpense != null ? DateTime.now() : null,
      );

      final success = await _firestoreService.saveExpense(context, expense);
      if (success) {
        ToastUtils.showSuccess(
          context,
          existingExpense == null ? 'Expense added successfully' : 'Expense updated successfully',
        );
      }
      return success;
    } catch (e) {
      ToastUtils.showError(context, 'Error saving expense: $e');
      return false;
    }
  }

  // DELETE EXPENSE
  Future<bool> deleteExpense(BuildContext context, String expenseId) async {
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      ToastUtils.showError(context, 'Access denied: Only admin or manager can delete expenses');
      return false;
    }

    try {
      final success = await _firestoreService.deleteExpense(context, expenseId);
      if (success) {
        ToastUtils.showSuccess(context, 'Expense deleted successfully');
      }
      return success;
    } catch (e) {
      ToastUtils.showError(context, 'Error deleting expense: $e');
      return false;
    }
  }

  // STREAM ALL EXPENSES
  Stream<List<ExpenseModel>> streamExpenses() {
    return _firestoreService.streamExpenses();
  }

  // STREAM EXPENSES BY USER (STAFF)
  Stream<List<ExpenseModel>> streamExpensesByUser(String userId) {
    return _firestoreService.streamExpensesByUser(userId);
  }

  // GET SINGLE EXPENSE
  Future<ExpenseModel?> getExpenseById(String id) async {
    return await _firestoreService.getExpenseById(id);
  }

  // GET USER FOR DISPLAY
  Future<UserModel?> getUserById(String id, BuildContext context) async {
    return await _firestoreService.getUserById(id, context);
  }
}
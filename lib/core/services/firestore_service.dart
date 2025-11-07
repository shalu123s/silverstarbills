import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/consumption_model.dart';
import 'package:ss_bill_management/core/models/expense_model.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/models/sale_model.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/theme.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream expenses by user ID
  Stream<List<ExpenseModel>> streamExpensesByUser(String userId) {
    return _firestore
        .collection('expenses')
        .where('createdBy', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ExpenseModel.fromJson(doc.data() as Map<String, dynamic>))
            .toList());
  }
  
// Fetch sales by date range
  Future<List<SaleModel>> getSalesByDateRange({DateTime? startDate, DateTime? endDate}) async {
    QuerySnapshot snapshot = await _firestore
        .collection('sales')
        .where('date', isGreaterThanOrEqualTo: startDate)
        .where('date', isLessThanOrEqualTo: endDate)
        .get();
    return snapshot.docs.map((doc) => SaleModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
  }

  // Fetch expenses by date range
  Future<List<ExpenseModel>> getExpensesByDateRange({DateTime? startDate, DateTime? endDate}) async {
    QuerySnapshot snapshot = await _firestore
        .collection('expenses')
        .where('date', isGreaterThanOrEqualTo: startDate)
        .where('date', isLessThanOrEqualTo: endDate)
        .get();
    return snapshot.docs.map((doc) => ExpenseModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
  }

  // Fetch consumption by date range
  Future<List<ConsumptionModel>> getConsumptionByDateRange({DateTime? startDate, DateTime? endDate}) async {
    QuerySnapshot snapshot = await _firestore
        .collection('consumption')
        .where('date', isGreaterThanOrEqualTo: startDate)
        .where('date', isLessThanOrEqualTo: endDate)
        .get();
    return snapshot.docs.map((doc) => ConsumptionModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
  }

  // Fetch inventory
  Future<List<InventoryModel>> getInventory() async {
    QuerySnapshot snapshot = await _firestore.collection('inventory').get();
    return snapshot.docs.map((doc) => InventoryModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
  }
  
  // Helper method to check role-based access
  Future<bool> _hasAccess(BuildContext context, List<String> allowedRoles) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.userModel;
    if (user == null) {
      Fluttertoast.showToast(
        msg: 'Access denied: User not authenticated',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
    final hasAccess = authProvider.hasAccess(allowedRoles);
    if (!hasAccess) {
      Fluttertoast.showToast(
        msg: 'Access denied: Insufficient permissions',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
    }
    return hasAccess;
  }

// Update inventory item
Future<bool> updateInventory(BuildContext context, InventoryModel inventory) async {
  try {
    await _firestore.collection('inventory').doc(inventory.id).set(inventory.toJson());
    return true;
  } catch (e) {
    Fluttertoast.showToast(
      msg: 'Error updating inventory: $e',
      backgroundColor: context.customColors.error,
      textColor: Colors.white,
    );
    return false;
  }
}

  // Get inventory by ID
Future<InventoryModel?> getInventoryById(String inventoryId, BuildContext context) async {
  try {
    final doc = await _firestore.collection('inventory').doc(inventoryId).get();
    if (!doc.exists) return null;
    return InventoryModel.fromJson(doc.data()!); // Assuming InventoryModel has fromJson
  } catch (e) {
    Fluttertoast.showToast(
      msg: 'Error fetching inventory: $e',
      backgroundColor: context.customColors.error,
      textColor: Colors.white,
    );
    return null;
  }
}

  // --- Sales CRUD ---
  // Create or update a sale
  Future<bool> saveSale(BuildContext context, SaleModel sale) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final saleData = sale.copyWith(createdBy: authProvider.user!.uid).toJson();
      await _firestore.collection('sales').doc(sale.id).set(saleData);
      Fluttertoast.showToast(
        msg: sale.id.isEmpty ? 'Sale added successfully' : 'Sale updated successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving sale: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Delete a sale
  Future<bool> deleteSale(BuildContext context, String saleId) async {
    if (!await _hasAccess(context, ['admin', 'manager'])) return false;
    try {
      await _firestore.collection('sales').doc(saleId).delete();
      Fluttertoast.showToast(
        msg: 'Sale deleted successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error deleting sale: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Stream sales (real-time)
  Stream<List<SaleModel>> streamSales({DateTime? startDate, DateTime? endDate}) {
    Query query = _firestore.collection('sales').orderBy('date', descending: true);
    if (startDate != null && endDate != null) {
      query = query
          .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String())
          .where('date', isLessThanOrEqualTo: endDate.toIso8601String());
    }
    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => SaleModel.fromJson(doc.data() as Map<String, dynamic>)).toList());
  }

  // --- Expenses CRUD ---

// Fetch a single expense by ID
  Future<ExpenseModel?> getExpenseById(String expenseId) async {
    try {
      final doc = await _firestore.collection('expenses').doc(expenseId).get();
      if (doc.exists) {
        return ExpenseModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      // Handle error (context not available here, so no toast)
      return null;
    }
  }

  // Fetch user by ID with context
  Future<UserModel?> getUserById(String userId, BuildContext context) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return UserModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      print( 'User not found');
      return null;
    } catch (e) {
      print( 'Error fetching user: $e');
      return null;
    }
  }

  // Create or update an expense
  Future<bool> saveExpense(BuildContext context, ExpenseModel expense) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final expenseData = expense.copyWith(createdBy: authProvider.user!.uid).toJson();
      await _firestore.collection('expenses').doc(expense.id).set(expenseData);
      Fluttertoast.showToast(
        msg: expense.id.isEmpty ? 'Expense added successfully' : 'Expense updated successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving expense: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Delete an expense
  Future<bool> deleteExpense(BuildContext context, String expenseId) async {
    if (!await _hasAccess(context, ['admin', 'manager'])) return false;
    try {
      await _firestore.collection('expenses').doc(expenseId).delete();
      Fluttertoast.showToast(
        msg: 'Expense deleted successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error deleting expense: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Stream expenses (real-time)
  Stream<List<ExpenseModel>> streamExpenses({DateTime? startDate, DateTime? endDate}) {
    Query query = _firestore.collection('expenses').orderBy('date', descending: true);
    if (startDate != null && endDate != null) {
      query = query
          .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String())
          .where('date', isLessThanOrEqualTo: endDate.toIso8601String());
    }
    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => ExpenseModel.fromJson(doc.data() as Map<String, dynamic>)).toList());
  }

  // --- Consumption CRUD ---
  // Create or update a consumption entry
  Future<bool> saveConsumption(BuildContext context, ConsumptionModel consumption) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final consumptionData = consumption.copyWith(recordedBy: authProvider.user!.uid).toJson();
      await _firestore.collection('consumption').doc(consumption.id).set(consumptionData);
      // Update inventory stock
      final inventoryDoc = await _firestore.collection('inventory').doc(consumption.itemId).get();
      if (inventoryDoc.exists) {
        final currentStock = (inventoryDoc.data()!['currentStock'] as num).toDouble();
        await _firestore
            .collection('inventory')
            .doc(consumption.id)
            .update({'currentStock': currentStock - consumption.quantity});
      }
      Fluttertoast.showToast(
        msg: consumption.id.isEmpty ? 'Consumption added successfully' : 'Consumption updated successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving consumption: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Get consumption by ID
Future<ConsumptionModel?> getConsumptionById(String consumptionId, BuildContext context) async {
  try {
    final doc = await _firestore.collection('consumptions').doc(consumptionId).get();
    if (!doc.exists) return null;
    return ConsumptionModel.fromJson(doc.data()!); // Assuming ConsumptionModel has fromJson
  } catch (e) {
    Fluttertoast.showToast(
      msg: 'Error fetching consumption: $e',
      backgroundColor: context.customColors.error,
      textColor: Colors.white,
    );
    return null;
  }
}

  // Delete a consumption entry
  Future<bool> deleteConsumption(BuildContext context, String consumptionId) async {
    if (!await _hasAccess(context, ['admin', 'manager'])) return false;
    try {
      await _firestore.collection('consumption').doc(consumptionId).delete();
      Fluttertoast.showToast(
        msg: 'Consumption deleted successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error deleting consumption: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Stream consumption (real-time)
  Stream<List<ConsumptionModel>> streamConsumption({DateTime? startDate, DateTime? endDate}) {
    Query query = _firestore.collection('consumption').orderBy('date', descending: true);
    if (startDate != null && endDate != null) {
      query = query
          .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String())
          .where('date', isLessThanOrEqualTo: endDate.toIso8601String());
    }
    return query.snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => ConsumptionModel.fromJson(doc.data() as Map<String, dynamic>)).toList());
  }

  // --- Inventory CRUD ---
  // Create or update an inventory item
  Future<bool> saveInventory(BuildContext context, InventoryModel inventory) async {
    try {
      await _firestore.collection('inventory').doc(inventory.id).set(inventory.toJson());
      Fluttertoast.showToast(
        msg: inventory.id.isEmpty ? 'Inventory item added successfully' : 'Inventory item updated successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving inventory item: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Delete an inventory item
  Future<bool> deleteInventory(BuildContext context, String inventoryId) async {
    if (!await _hasAccess(context, ['admin', 'manager'])) return false;
    try {
      await _firestore.collection('inventory').doc(inventoryId).delete();
      Fluttertoast.showToast(
        msg: 'Inventory item deleted successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error deleting inventory item: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Stream inventory (real-time)
Stream<List<InventoryModel>> streamInventory() {
  return _firestore
      .collection('inventory')
      .orderBy('name')
      .snapshots()
      .map((snapshot) {
    return snapshot.docs
        .map((doc) {
          final data = doc.data();
          data['id'] = doc.id; 
          return InventoryModel.fromJson(data);
        })
        .toList();
  });
}

  // --- Users CRUD ---
  // Create or update a user
  Future<bool> saveUser(BuildContext context, UserModel user) async {
    if (!await _hasAccess(context, ['admin'])) return false;
    try {
      await _firestore.collection('users').doc(user.id).set(user.toJson());
      Fluttertoast.showToast(
        msg: user.id.isEmpty ? 'User added successfully' : 'User updated successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving user: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Delete a user
  Future<bool> deleteUser(BuildContext context, String userId) async {
    if (!await _hasAccess(context, ['admin'])) return false;
    try {
      await _firestore.collection('users').doc(userId).delete();
      Fluttertoast.showToast(
        msg: 'User deleted successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error deleting user: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Stream users (real-time)
  Stream<List<UserModel>> streamUsers() {
    return _firestore.collection('users').orderBy('name').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => UserModel.fromJson(doc.data() as Map<String, dynamic>)).toList());
  }
}
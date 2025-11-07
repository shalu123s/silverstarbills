import 'package:flutter/material.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:ss_bill_management/core/utils/toast_utils.dart';

class DashboardRepository {
  final FirestoreService _firestoreService;
  final AuthProvider _authProvider;

  DashboardRepository({
    required FirestoreService firestoreService,
    required AuthProvider authProvider,
  })  : _firestoreService = firestoreService,
        _authProvider = authProvider;

  // Fetch total sales for a date range
  Future<double> getTotalSales(BuildContext context, {DateTime? startDate, DateTime? endDate}) async {
    try {
      final sales = await _firestoreService.getSalesByDateRange(
        startDate: startDate ?? customDateUtils.DateUtils.startOfDay(DateTime.now()),
        endDate: endDate ?? customDateUtils.DateUtils.endOfDay(DateTime.now()),
      );
      final total = sales.fold<double>(0, (sum, sale) => sum + (sale.totalAmount ?? 0.0)); // Use totalAmount, handle null
      return total;
    } catch (e) {
      ToastUtils.showError(context, 'Error fetching sales: $e');
      return 0.0;
    }
  }

  // Stream total sales for real-time updates
  Stream<double> streamTotalSales({DateTime? startDate, DateTime? endDate}) {
    return _firestoreService.streamSales().map((sales) {
      final filteredSales = sales.where((sale) {
        if (startDate == null || endDate == null) return true;
        return customDateUtils.DateUtils.isDateInRange(
          date: sale.date,
          startDate: startDate,
          endDate: endDate,
        );
      }).toList();
      return filteredSales.fold<double>(0, (sum, sale) => sum + (sale.totalAmount ?? 0.0)); // Use totalAmount, handle null
    });
  }

  // Fetch total expenses for a date range
  Future<double> getTotalExpenses(BuildContext context, {DateTime? startDate, DateTime? endDate}) async {
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      ToastUtils.showError(context, 'Access denied: Only admin or manager can view expenses');
      return 0.0;
    }

    try {
      final expenses = await _firestoreService.getExpensesByDateRange(
        startDate: startDate ?? customDateUtils.DateUtils.startOfDay(DateTime.now()),
        endDate: endDate ?? customDateUtils.DateUtils.endOfDay(DateTime.now()),
      );
      final total = expenses.fold<double>(0, (sum, expense) => sum + (expense.amount ?? 0.0)); // Handle null
      return total;
    } catch (e) {
      ToastUtils.showError(context, 'Error fetching expenses: $e');
      return 0.0;
    }
  }

  // Stream total expenses for real-time updates
  Stream<double> streamTotalExpenses({DateTime? startDate, DateTime? endDate}) { // Added parameters
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      return Stream.value(0.0);
    }
    return _firestoreService.streamExpenses().map((expenses) {
      final filteredExpenses = expenses.where((expense) {
        if (startDate == null || endDate == null) return true;
        return customDateUtils.DateUtils.isDateInRange(
          date: expense.date,
          startDate: startDate,
          endDate: endDate,
        );
      }).toList();
      return filteredExpenses.fold<double>(0, (sum, expense) => sum + (expense.amount ?? 0.0)); // Handle null
    });
  }

  // Fetch total COGS (cost of goods sold) for a date range
  Future<double> getTotalCOGS(BuildContext context, {DateTime? startDate, DateTime? endDate}) async {
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      ToastUtils.showError(context, 'Access denied: Only admin or manager can view COGS');
      return 0.0;
    }

    try {
      final consumptions = await _firestoreService.getConsumptionByDateRange(
        startDate: startDate ?? customDateUtils.DateUtils.startOfDay(DateTime.now()),
        endDate: endDate ?? customDateUtils.DateUtils.endOfDay(DateTime.now()),
      );
      final total = consumptions.fold<double>(0, (sum, consumption) => sum + (consumption.cost ?? 0.0)); // Handle null
      return total;
    } catch (e) {
      ToastUtils.showError(context, 'Error fetching COGS: $e');
      return 0.0;
    }
  }

  // Stream total COGS for real-time updates
  Stream<double> streamTotalCOGS({DateTime? startDate, DateTime? endDate}) { // Added parameters
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      return Stream.value(0.0);
    }
    return _firestoreService.streamConsumption().map((consumptions) {
      final filteredConsumptions = consumptions.where((consumption) {
        if (startDate == null || endDate == null) return true;
        return customDateUtils.DateUtils.isDateInRange(
          date: consumption.date,
          startDate: startDate,
          endDate: endDate,
        );
      }).toList();
      return filteredConsumptions.fold<double>(0, (sum, consumption) => sum + (consumption.cost ?? 0.0)); // Handle null
    });
  }

  // Fetch low-stock inventory items
  Future<List<InventoryModel>> getLowStockItems(BuildContext context) async {
    try {
      final inventory = await _firestoreService.getInventory();
      final lowStockItems = inventory.where((item) {
        final threshold = item.minStockThreshold ?? 0.0; // Handle null with default
        return item.currentStock < threshold;
      }).toList();
      return lowStockItems;
    } catch (e) {
      ToastUtils.showError(context, 'Error fetching low stock items: $e');
      return [];
    }
  }

  // Stream low-stock inventory items for real-time updates
  Stream<List<InventoryModel>> streamLowStockItems() {
    return _firestoreService.streamInventory().map((inventory) {
      return inventory.where((item) {
        final threshold = item.minStockThreshold ?? 0.0; // Handle null with default
        return item.currentStock < threshold;
      }).toList();
    });
  }
}
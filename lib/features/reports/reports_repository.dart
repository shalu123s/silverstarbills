
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;

class ReportsRepository {
  final FirestoreService _firestoreService;
  final AuthProvider _authProvider;

  ReportsRepository({
    required FirestoreService firestoreService,
    required AuthProvider authProvider,
  })  : _firestoreService = firestoreService,
        _authProvider = authProvider;

  // Generate a report for a given date range
  Future<Map<String, dynamic>> generateReport(DateTime startDate, DateTime endDate) async {
    try {
      // Fetch data from Firestore
      final sales = await _firestoreService.getSalesByDateRange(
        startDate: startDate,
        endDate: endDate,
      );
      final expenses = await _firestoreService.getExpensesByDateRange(
        startDate: startDate,
        endDate: endDate,
      );
      final consumptions = await _firestoreService.getConsumptionByDateRange(
        startDate: startDate,
        endDate: endDate,
      );

      // Calculate totals
      final totalSales = sales.fold(0.0, (sum, sale) => sum + (sale.totalAmount ?? 0.0));
      final totalExpenses = expenses.fold(0.0, (sum, expense) => sum + (expense.amount ?? 0.0));
      final totalCOGS = consumptions.fold(0.0, (sum, consumption) => sum + (consumption.cost ?? 0.0));
      final netProfit = totalSales - (totalExpenses + totalCOGS);

      // Generate breakdowns (simple aggregation by date for this example)
      final salesBreakdown = _groupByDate(sales, (sale) => sale.date, (sale) => sale.totalAmount ?? 0.0);
      final expensesBreakdown = _groupByDate(expenses, (expense) => expense.date, (expense) => expense.amount ?? 0.0);

      return {
        'startDate': startDate,
        'endDate': endDate,
        'totalSales': totalSales,
        'totalExpenses': totalExpenses,
        'totalCOGS': totalCOGS,
        'netProfit': netProfit,
        'salesBreakdown': salesBreakdown,
        'expensesBreakdown': expensesBreakdown,
      };
    } catch (e) {
      print('Error generating report: $e'); // null context as this might be called without context
      return {
        'startDate': startDate,
        'endDate': endDate,
        'totalSales': 0.0,
        'totalExpenses': 0.0,
        'totalCOGS': 0.0,
        'netProfit': 0.0,
        'salesBreakdown': <String, double>{},
        'expensesBreakdown': <String, double>{},
      };
    }
  }

  // Helper method to group data by date
  Map<String, double> _groupByDate<T>(
    List<T> items,
    DateTime Function(T) getDate,
    double Function(T) getValue,
  ) {
    final Map<String, double> breakdown = {};
    for (var item in items) {
      final dateStr = customDateUtils.DateUtils.formatDate(getDate(item)) ?? 'Unknown';
      breakdown[dateStr] = (breakdown[dateStr] ?? 0.0) + getValue(item);
    }
    return breakdown;
  }
}
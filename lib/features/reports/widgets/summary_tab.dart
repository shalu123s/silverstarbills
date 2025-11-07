import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';

class SummaryTab extends StatelessWidget {
  final Map<String, dynamic> reportData;

  const SummaryTab({
    super.key,
    required this.reportData,
  });

  @override
  Widget build(BuildContext context) {
    final totalSales = reportData['totalSales'] ?? 0.0;
    final totalCOGS = reportData['totalCOGS'] ?? 0.0;
    final totalExpenses = reportData['totalExpenses'] ?? 0.0;
    final grossProfit = (totalSales - totalCOGS);
    final netProfit = (grossProfit - totalExpenses);
    final grossMargin = totalSales > 0 ? (grossProfit / totalSales) * 100 : 0.0;
    final netMargin = totalSales > 0 ? (netProfit / totalSales) * 100 : 0.0;
    final expenseRatio = totalSales > 0 ? (totalExpenses / totalSales) * 100 : 0.0;

    final currency = context.read<AppProvider>().currencySymbol;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Revenue Analysis Section
          const Text(
            'Revenue Analysis',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildSummaryRow('Total Sales', totalSales, false, currency),
          _buildSummaryRow('Less: COGS', totalCOGS, false, currency),
          _buildSummaryRow('Gross Profit', grossProfit, true, currency),
          const SizedBox(height: 16),

          // Profitability Section
          const Text(
            'Profitability',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildSummaryRow('Gross Profit', grossProfit, false, currency),
          _buildSummaryRow('Less: Expenses', totalExpenses, false, currency),
          _buildSummaryRow('Net Profit', netProfit, true, currency),
          const SizedBox(height: 16),

          // Financial Ratios
          const Text(
            'Financial Ratios',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildRatioRow('Gross Margin %', '${grossMargin.toStringAsFixed(2)}%'),
          _buildRatioRow('Net Margin %', '${netMargin.toStringAsFixed(2)}%'),
          _buildRatioRow('Expense Ratio %', '${expenseRatio.toStringAsFixed(2)}%'),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double value, bool isHighlighted, String currency) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '$currency ${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              color: isHighlighted ? Colors.amber : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatioRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.green, Colors.lightGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
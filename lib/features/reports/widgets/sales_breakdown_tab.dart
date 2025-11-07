import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';

class SalesBreakdownTab extends StatelessWidget {
  final Map<String, double> breakdown;

  const SalesBreakdownTab({
    super.key,
    required this.breakdown,
  });

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) {
      return const Center(
        child: Text(
          'No sales in this period',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: breakdown.length,
      itemBuilder: (context, index) {
        final category = breakdown.keys.elementAt(index);
        final amount = breakdown[category] ?? 0.0;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          color: Colors.green[50], // Light green background for cards
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Replace the Text widget
Text(
  '${context.read<AppProvider>().currencySymbol} ${amount.toStringAsFixed(2)}',
  style: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: Colors.green,
  ),
),
              ],
            ),
          ),
        );
      },
    );
  }
}
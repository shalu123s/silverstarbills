// lib/features/sales/widgets/sales_table.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/theme.dart';

class SalesTable extends StatelessWidget {
  final Function(Map<String, dynamic>) onEdit;
  final Function(String) onDelete;

  const SalesTable({
    super.key,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currency = Provider.of<AppProvider>(context).currencySymbol;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sales')
          .orderBy('date', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          Fluttertoast.showToast(
            msg: 'Error loading sales: ${snapshot.error}',
            backgroundColor: context.customColors.error,
            textColor: Colors.white,
          );
          return const Center(child: Text('Error loading sales'));
        }

        final sales = snapshot.data!.docs;
        if (sales.isEmpty) {
          return Center(
            child: Text(
              'No sales data available',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  columnSpacing: 12,
                  headingRowColor: WidgetStateProperty.all(Colors.orange.shade50),
                  columns: const [
                    DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Categories')),
                    DataColumn(label: Text('Total Amount')),
                    DataColumn(label: Text('Total Quantity')),
                    DataColumn(label: Text('Created By')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: sales.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final categories = List<Map<String, dynamic>>.from(data['categories'] ?? []);
                    final date = data['date'] is Timestamp
                        ? (data['date'] as Timestamp).toDate()
                        : DateTime.parse(data['date'].toString());

                    return DataRow(
                      cells: [
                        DataCell(Text(DateFormat('dd/MM/yyyy').format(date))),
                        DataCell(
                          Wrap(
                            spacing: 4,
                            children: categories.map((cat) => Chip(
                              label: Text(cat['name'] ?? ''),
                              backgroundColor: context.customColors.info.withOpacity(0.2),
                              labelStyle: TextStyle(color: context.customColors.info),
                            )).toList(),
                          ),
                        ),
                        DataCell(Text('$currency${(data['totalAmount'] ?? 0).toStringAsFixed(2)}')),
                        DataCell(Text('${data['totalQuantity'] ?? 0}')),
                        DataCell(FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance.collection('users').doc(data['createdBy']).get(),
                          builder: (context, userSnapshot) {
                            if (!userSnapshot.hasData) return const Text('Loading...');
                            final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
                            return Text(userData?['name'] ?? 'Unknown');
                          },
                        )),
                        DataCell(Row(
                          children: [
                            if (authProvider.hasAccess(['admin', 'manager']))
                              IconButton(
                                icon: Icon(Icons.edit, color: context.customColors.info),
                                onPressed: () => onEdit({...data, 'id': doc.id}),
                              ),
                            if (authProvider.hasAccess(['admin', 'manager']))
                              IconButton(
                                icon: Icon(Icons.delete, color: context.customColors.error),
                                onPressed: () => onDelete(doc.id),
                              ),
                          ],
                        )),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
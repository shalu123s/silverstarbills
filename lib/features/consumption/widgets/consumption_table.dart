import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/consumption_model.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/features/consumption/widgets/consumption_dialog.dart';
import 'package:ss_bill_management/theme.dart';

class ConsumptionTable extends StatelessWidget {
  const ConsumptionTable({super.key});

  // Show edit dialog
  void _showEditDialog(BuildContext context, ConsumptionModel consumption) {
    showDialog(
      context: context,
      builder: (context) => ConsumptionDialog(consumption: consumption),
    );
  }

  // Delete consumption entry with confirmation
  Future<void> _deleteConsumption(BuildContext context, String consumptionId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Delete', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete this consumption entry?', style: GoogleFonts.inter()),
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
      final success = await Provider.of<FirestoreService>(context, listen: false).deleteConsumption(context, consumptionId);
      if (success) {
        ToastUtils.showSuccess(context, 'Consumption deleted successfully');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final isAdminOrManager = authProvider.hasAccess(['admin', 'manager']);
    final currencySymbol = context.read<AppProvider>().currencySymbol;

    return StreamBuilder<List<ConsumptionModel>>(
      stream: firestoreService.streamConsumption(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading consumption data',
              style: GoogleFonts.inter(color: context.customColors.error),
            ),
          );
        }
        final consumptions = snapshot.data ?? [];
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 16,
            columns: [
              DataColumn(
                label: Text('Date', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Item', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Quantity', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Cost ($currencySymbol)', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Recorded By', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              if (isAdminOrManager)
                DataColumn(
                  label: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                ),
            ],
            rows: consumptions.map((consumption) {
              return DataRow(cells: [
                DataCell(
                  Text(
                    customDateUtils.DateUtils.formatDate(consumption.date),
                    style: GoogleFonts.inter(),
                  ),
                ),
                DataCell(
                  FutureBuilder<InventoryModel?>(
                    future: firestoreService.getInventoryById(consumption.itemId,context),
                    builder: (context, snapshot) {
                      return Text(
                        snapshot.data?.name ?? 'Unknown Item',
                        style: GoogleFonts.inter(),
                      );
                    },
                  ),
                ),
                DataCell(
                  Text(
                    '${consumption.quantity} ${consumption.unit}',
                    style: GoogleFonts.inter(),
                  ),
                ),
                DataCell(
                  Text(
                    '$currencySymbol${consumption.cost.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(),
                  ),
                ),
                DataCell(
                  FutureBuilder<UserModel?>(
                    future: firestoreService.getUserById(consumption.recordedBy,context),
                    builder: (context, snapshot) {
                      return Text(
                        snapshot.data?.name ?? 'Unknown',
                        style: GoogleFonts.inter(),
                      );
                    },
                  ),
                ),
                if (isAdminOrManager)
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, color: context.customColors.primary),
                          onPressed: () => _showEditDialog(context, consumption),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: context.customColors.error),
                          onPressed: () => _deleteConsumption(context, consumption.id),
                        ),
                      ],
                    ),
                  ),
              ]);
            }).toList(),
          ),
        );
      },
    );
  }
}


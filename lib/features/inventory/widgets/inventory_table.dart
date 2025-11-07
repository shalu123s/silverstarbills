import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/features/inventory/widgets/inventory_dialog.dart';
import 'package:ss_bill_management/theme.dart';

class InventoryTable extends StatelessWidget {
  const InventoryTable({super.key});

  // Show edit dialog
  void _showEditDialog(BuildContext context, InventoryModel item) {
    showDialog(
      context: context,
      builder: (context) => InventoryDialog(item: item),
    );
  }

  // Delete inventory item with confirmation
  Future<void> _deleteInventoryItem(BuildContext context, String itemId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.hasAccess(['admin', 'manager'])) {
      ToastUtils.showError(context, 'Access denied: Only admin or manager can delete inventory items');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Delete', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete this inventory item?', style: GoogleFonts.inter()),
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
      final success = await Provider.of<FirestoreService>(context, listen: false).deleteInventory(context, itemId);
      if (success) {
        ToastUtils.showSuccess(context, 'Inventory item deleted successfully');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final isAdminOrManager = authProvider.hasAccess(['admin', 'manager']);
    final currencySymbol = context.read<AppProvider>().currencySymbol;

    return StreamBuilder<List<InventoryModel>>(
      stream: firestoreService.streamInventory(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ToastUtils.showError(context, 'Error loading inventory: ${snapshot.error}');
          });
          return Center(
            child: Text(
              'Error loading inventory',
              style: GoogleFonts.inter(color: context.customColors.error),
            ),
          );
        }
        final inventoryItems = snapshot.data ?? [];
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 16,
            columns: [
              DataColumn(
                label: Text('Name', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Unit', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Cost/Unit ($currencySymbol)', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Current Stock', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              DataColumn(
                label: Text('Min Stock', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              ),
              if (isAdminOrManager)
                DataColumn(
                  label: Text('Actions', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                ),
            ],
            rows: inventoryItems.map((item) {
              return DataRow(cells: [
                DataCell(
                  Text(
                    item.name,
                    style: GoogleFonts.inter(),
                  ),
                ),
                DataCell(
                  Text(
                    item.unit,
                    style: GoogleFonts.inter(),
                  ),
                ),
                DataCell(
                  Text(
                    '$currencySymbol${item.costPerUnit.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(),
                  ),
                ),
                DataCell(
                  Text(
                    '${item.currentStock.toStringAsFixed(2)} ${item.unit}',
                    style: GoogleFonts.inter(
                      color: item.currentStock < (item.minStockThreshold ?? 0.0)
                          ? context.customColors.error
                          : context.customColors.textPrimary,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    '${item.minStockThreshold?.toStringAsFixed(2)} ${item.unit}',
                    style: GoogleFonts.inter(),
                  ),
                ),
                if (isAdminOrManager)
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, color: context.customColors.primary),
                          onPressed: () => _showEditDialog(context, item),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: context.customColors.error),
                          onPressed: () => _deleteInventoryItem(context, item.id),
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


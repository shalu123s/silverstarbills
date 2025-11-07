import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:uuid/uuid.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final isAdminOrManager = authProvider.hasAccess(['admin', 'manager']);
    final currencySymbol = context.read<AppProvider>().currencySymbol;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Inventory',
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: context.customColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _showInventoryDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<List<InventoryModel>>(
        stream: firestoreService.streamInventory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
  print('STREAM ERROR: ${snapshot.error}');
  return Center(
    child: Text(
      'Error: ${snapshot.error}',
      style: GoogleFonts.inter(color: context.customColors.error),
    ),
  );
}

          final inventoryItems = snapshot.data ?? [];
          
print('SNAPSHOT DATA: $inventoryItems');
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
      color: item.currentStock < (item.minStockThreshold ?? 0.0) // Handle null with default 0.0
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
                            onPressed: () => _showInventoryDialog(context, item: item),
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
      ),
    );
  }

  // Show dialog for adding/editing inventory item
  Future<void> _showInventoryDialog(BuildContext context, {InventoryModel? item}) async {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: item?.name);
    final unitController = TextEditingController(text: item?.unit);
    final costPerUnitController = TextEditingController(text: item?.costPerUnit.toString());
    final currentStockController = TextEditingController(text: item?.currentStock.toString());
    final minStockThresholdController = TextEditingController(text: item?.minStockThreshold.toString());
    final notesController = TextEditingController(text: item?.notes);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            item == null ? 'Add Inventory Item' : 'Edit Inventory Item',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Name field
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Item Name',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) => Validators.validateRequired(value, 'Item Name'),
                  ),
                  const SizedBox(height: 16),

                  // Unit field
                  TextFormField(
                    controller: unitController,
                    decoration: InputDecoration(
                      labelText: 'Unit (e.g., kg, unit)',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) => Validators.validateRequired(value, 'Unit'),
                  ),
                  const SizedBox(height: 16),

                  // Cost per unit field
                  TextFormField(
                    controller: costPerUnitController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Cost per Unit (${context.read<AppProvider>().currencySymbol})',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) => Validators.validatePositiveNumber(value, 'Cost per Unit', context),
                  ),
                  const SizedBox(height: 16),

                  // Current stock field
                  TextFormField(
                    controller: currentStockController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Current Stock',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) => Validators.validateNonNegativeNumber(value, 'Current Stock', context),
                  ),
                  const SizedBox(height: 16),

                  // Minimum stock threshold field
                  TextFormField(
                    controller: minStockThresholdController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Minimum Stock Threshold',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) => Validators.validateNonNegativeNumber(value, 'Minimum Stock Threshold', context),
                  ),
                  const SizedBox(height: 16),

                  // Notes field
                  TextFormField(
                    controller: notesController,
                    decoration: InputDecoration(
                      labelText: 'Notes (Optional)',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: GoogleFonts.inter(color: context.customColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  // Validate role for editing
                  if (item != null && !authProvider.hasAccess(['admin', 'manager'])) {
                    ToastUtils.showError(context, 'Access denied: Only admin or manager can edit inventory');
                    return;
                  }

                  final inventoryModel = InventoryModel(
                    id: item?.id ?? const Uuid().v4(),
                    name: nameController.text,
                    unit: unitController.text,
                    costPerUnit: double.parse(costPerUnitController.text),
                    currentStock: double.parse(currentStockController.text),
                    minStockThreshold: double.parse(minStockThresholdController.text),
                    notes: notesController.text.isNotEmpty ? notesController.text : null,
                  );
                  final success = await firestoreService.saveInventory(context, inventoryModel);
                  if (success) {
                    Navigator.pop(context);
                    ToastUtils.showSuccess(
                      context,
                      item == null ? 'Inventory item added successfully' : 'Inventory item updated successfully',
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: context.customColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                item == null ? 'Add' : 'Update',
                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  // Delete inventory item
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
}
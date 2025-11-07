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
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:uuid/uuid.dart';

class ConsumptionScreen extends StatefulWidget {
  const ConsumptionScreen({super.key});

  @override
  State<ConsumptionScreen> createState() => _ConsumptionScreenState();
}

class _ConsumptionScreenState extends State<ConsumptionScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final firestoreService = Provider.of<FirestoreService>(context);
    final isAdminOrManager = authProvider.hasAccess(['admin', 'manager']);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Consumption',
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
            onPressed: () => _showConsumptionDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<List<ConsumptionModel>>(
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
                  label: Text('Cost (${context.read<AppProvider>().currencySymbol})',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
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
                      '${context.read<AppProvider>().currencySymbol}${consumption.cost.toStringAsFixed(2)}',
                      style: GoogleFonts.inter(),
                    ),
                  ),
                  DataCell(
  FutureBuilder<UserModel?>(
    future: firestoreService.getUserById(consumption.recordedBy, context), // Added context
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
                            onPressed: () => _showConsumptionDialog(context, consumption: consumption),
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
      ),
    );
  }

  // Show dialog for adding/editing consumption
  Future<void> _showConsumptionDialog(BuildContext context, {ConsumptionModel? consumption}) async {
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final formKey = GlobalKey<FormState>();
    final itemIdController = TextEditingController(text: consumption?.itemId);
    final quantityController = TextEditingController(text: consumption?.quantity.toString());
    final notesController = TextEditingController(text: consumption?.notes);
    DateTime selectedDate = consumption?.date ?? DateTime.now();
    InventoryModel? selectedItem;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            consumption == null ? 'Add Consumption' : 'Edit Consumption',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Inventory item dropdown
                  StreamBuilder<List<InventoryModel>>(
                    stream: firestoreService.streamInventory(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const CircularProgressIndicator();
                      }
                      final items = snapshot.data!;
                      selectedItem = items.firstWhere(
                        (item) => item.id == itemIdController.text,
                        orElse: () => items.first,
                      );
                      return DropdownButtonFormField<InventoryModel>(
                        value: selectedItem,
                        items: items.map((item) {
                          return DropdownMenuItem<InventoryModel>(
                            value: item,
                            child: Text(item.name, style: GoogleFonts.inter()),
                          );
                        }).toList(),
                        onChanged: (value) {
                          selectedItem = value;
                          itemIdController.text = value!.id;
                        },
                        decoration: InputDecoration(
                          labelText: 'Item',
                          labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        validator: (value) => value == null ? 'Item is required' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Quantity field
                  TextFormField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    validator: (value) => Validators.validatePositiveNumber(value, 'Quantity', context),
                  ),
                  const SizedBox(height: 16),

                  // Date picker
                  TextFormField(
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Date',
                      labelStyle: GoogleFonts.inter(color: context.customColors.textSecondary),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      suffixIcon: Icon(Icons.calendar_today, color: context.customColors.textSecondary),
                    ),
                    controller: TextEditingController(text: customDateUtils.DateUtils.formatDate(selectedDate)),
                    onTap: () async {
                      final pickedDate = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (pickedDate != null) {
                        setState(() {
                          selectedDate = pickedDate;
                        });
                      }
                    },
                    validator: (value) => Validators.validateRequired(value, 'Date'),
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
                    validator: Validators.validateDescription,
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
                  final quantity = double.parse(quantityController.text);
                  final cost = quantity * (selectedItem?.costPerUnit ?? 0);
                  final consumptionModel = ConsumptionModel(
                    id: consumption?.id ?? const Uuid().v4(),
                    itemId: selectedItem!.id,
                    date: selectedDate,
                    quantity: quantity,
                    cost: cost,
                    recordedBy: authProvider.user!.uid,
                    unit: selectedItem!.unit,
                    notes: notesController.text.isEmpty ? null : notesController.text,
                  );
                  final success = await firestoreService.saveConsumption(context, consumptionModel);
                  if (success) {
                    Navigator.pop(context);
                    ToastUtils.showSuccess(
                      context,
                      consumption == null ? 'Consumption added successfully' : 'Consumption updated successfully',
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: context.customColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                consumption == null ? 'Add' : 'Update',
                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  // Delete consumption entry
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
}


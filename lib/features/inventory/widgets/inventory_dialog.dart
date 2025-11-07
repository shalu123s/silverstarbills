import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:uuid/uuid.dart';

class InventoryDialog extends StatefulWidget {
  final InventoryModel? item; // Null for add, non-null for edit

  const InventoryDialog({super.key, this.item});

  @override
  State<InventoryDialog> createState() => _InventoryDialogState();
}

class _InventoryDialogState extends State<InventoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _unitController = TextEditingController();
  final _costPerUnitController = TextEditingController();
  final _currentStockController = TextEditingController();
  final _minStockThresholdController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.item != null) {
      _nameController.text = widget.item!.name;
      _unitController.text = widget.item!.unit;
      _costPerUnitController.text = widget.item!.costPerUnit.toString();
      _currentStockController.text = widget.item!.currentStock.toString();
      _minStockThresholdController.text = widget.item!.minStockThreshold.toString();
      _notesController.text = widget.item!.notes ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _costPerUnitController.dispose();
    _currentStockController.dispose();
    _minStockThresholdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Save inventory item
  Future<void> _saveInventory(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);

      final inventoryModel = InventoryModel(
        id: widget.item?.id ?? const Uuid().v4(),
        name: _nameController.text,
        unit: _unitController.text,
        costPerUnit: double.parse(_costPerUnitController.text),
        currentStock: double.parse(_currentStockController.text),
        minStockThreshold: double.parse(_minStockThresholdController.text),
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      final success = await firestoreService.saveInventory(context, inventoryModel);
      if (success) {
        Navigator.pop(context);
        ToastUtils.showSuccess(
          context,
          widget.item == null ? 'Inventory item added successfully' : 'Inventory item updated successfully',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencySymbol = context.read<AppProvider>().currencySymbol;

    return AlertDialog(
      title: Text(
        widget.item == null ? 'Add Inventory Item' : 'Edit Inventory Item',
        style: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: context.customColors.textPrimary,
        ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name field
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Item Name',
                  labelStyle: GoogleFonts.inter(
                    color: context.customColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.primary),
                  ),
                ),
                validator: (value) => Validators.validateRequired(value, 'Item Name'),
              ),
              const SizedBox(height: 16),

              // Unit field
              TextFormField(
                controller: _unitController,
                decoration: InputDecoration(
                  labelText: 'Unit (e.g., kg, unit)',
                  labelStyle: GoogleFonts.inter(
                    color: context.customColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.primary),
                  ),
                ),
                validator: (value) => Validators.validateRequired(value, 'Unit'),
              ),
              const SizedBox(height: 16),

              // Cost per unit field
              TextFormField(
                controller: _costPerUnitController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Cost per Unit ($currencySymbol)',
                  labelStyle: GoogleFonts.inter(
                    color: context.customColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.primary),
                  ),
                ),
                validator: (value) => Validators.validatePositiveNumber(value, 'Cost per Unit', context),
              ),
              const SizedBox(height: 16),

              // Current stock field
              TextFormField(
                controller: _currentStockController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Current Stock',
                  labelStyle: GoogleFonts.inter(
                    color: context.customColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.primary),
                  ),
                ),
                validator: (value) => Validators.validateNonNegativeNumber(value, 'Current Stock', context),
              ),
              const SizedBox(height: 16),

              // Minimum stock threshold field
              TextFormField(
                controller: _minStockThresholdController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Minimum Stock Threshold',
                  labelStyle: GoogleFonts.inter(
                    color: context.customColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.primary),
                  ),
                ),
                validator: (value) => Validators.validateNonNegativeNumber(value, 'Minimum Stock Threshold', context),
              ),
              const SizedBox(height: 16),

              // Notes field
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'Notes (Optional)',
                  labelStyle: GoogleFonts.inter(
                    color: context.customColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.customColors.primary),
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
          child: Text(
            'Cancel',
            style: GoogleFonts.inter(
              color: context.customColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => _saveInventory(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.customColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Text(
            widget.item == null ? 'Add' : 'Update',
            style: GoogleFonts.inter(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ),
      ],
    );
  }
}


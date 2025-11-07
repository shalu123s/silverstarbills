import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/consumption_model.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/core/utils/validators.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:uuid/uuid.dart';

class ConsumptionDialog extends StatefulWidget {
  final ConsumptionModel? consumption; // Null for add, non-null for edit

  const ConsumptionDialog({super.key, this.consumption});

  @override
  State<ConsumptionDialog> createState() => _ConsumptionDialogState();
}

class _ConsumptionDialogState extends State<ConsumptionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _itemIdController = TextEditingController();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  InventoryModel? _selectedItem;

  @override
  void initState() {
    super.initState();
    if (widget.consumption != null) {
      _itemIdController.text = widget.consumption!.itemId;
      _quantityController.text = widget.consumption!.quantity.toString();
      _notesController.text = widget.consumption!.notes ?? '';
      _selectedDate = widget.consumption!.date;
    }
  }

  @override
  void dispose() {
    _itemIdController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Save consumption entry
  Future<void> _saveConsumption(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final quantity = double.parse(_quantityController.text);
      final cost = quantity * (_selectedItem?.costPerUnit ?? 0);

      final consumptionModel = ConsumptionModel(
        id: widget.consumption?.id ?? const Uuid().v4(),
        itemId: _selectedItem!.id,
        date: _selectedDate,
        quantity: quantity,
        cost: cost,
        recordedBy: authProvider.user!.uid,
        unit: _selectedItem!.unit,
        notes: _notesController.text.isEmpty ? null : _notesController.text,
      );

      final success = await firestoreService.saveConsumption(context, consumptionModel);
      if (success) {
        Navigator.pop(context);
        ToastUtils.showSuccess(
          context,
          widget.consumption == null ? 'Consumption added successfully' : 'Consumption updated successfully',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = Provider.of<FirestoreService>(context);
    final currencySymbol = context.read<AppProvider>().currencySymbol;

    return AlertDialog(
      title: Text(
        widget.consumption == null ? 'Add Consumption' : 'Edit Consumption',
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
              // Inventory item dropdown
              StreamBuilder<List<InventoryModel>>(
                stream: firestoreService.streamInventory(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = snapshot.data!;
                  if (_selectedItem == null && items.isNotEmpty) {
                    _selectedItem = items.firstWhere(
                      (item) => item.id == _itemIdController.text,
                      orElse: () => items.first,
                    );
                  }
                  return DropdownButtonFormField<InventoryModel>(
                    value: _selectedItem,
                    items: items.map((item) {
                      return DropdownMenuItem<InventoryModel>(
                        value: item,
                        child: Text(
                          item.name,
                          style: GoogleFonts.inter(fontSize: 16),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedItem = value;
                        _itemIdController.text = value!.id;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'Item',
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
                    validator: (value) => value == null ? 'Item is required' : null,
                  );
                },
              ),
              const SizedBox(height: 16),

              // Quantity field
              TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Quantity',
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
                  suffixText: _selectedItem?.unit ?? '',
                ),
                validator: (value) => Validators.validatePositiveNumber(value, 'Quantity', context),
              ),
              const SizedBox(height: 16),

              // Cost display (read-only, calculated)
              Text(
                'Cost: $currencySymbol${(_selectedItem != null && _quantityController.text.isNotEmpty ? (double.tryParse(_quantityController.text) ?? 0) * _selectedItem!.costPerUnit : 0).toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: context.customColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // Date picker
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Date',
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
                  suffixIcon: Icon(Icons.calendar_today, color: context.customColors.textSecondary),
                ),
                controller: TextEditingController(text: customDateUtils.DateUtils.formatDate(_selectedDate)),
                onTap: () async {
                  final pickedDate = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (pickedDate != null) {
                    setState(() {
                      _selectedDate = pickedDate;
                    });
                  }
                },
                validator: (value) => Validators.validateRequired(value, 'Date'),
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
                validator: Validators.validateDescription,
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
          onPressed: () => _saveConsumption(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.customColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Text(
            widget.consumption == null ? 'Add' : 'Update',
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


import 'package:flutter/material.dart';
import 'package:ss_bill_management/core/models/consumption_model.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';

class ConsumptionRepository {
  final FirestoreService _firestoreService;
  final AuthProvider _authProvider;

  ConsumptionRepository({
    required FirestoreService firestoreService,
    required AuthProvider authProvider,
  })  : _firestoreService = firestoreService,
        _authProvider = authProvider;

  // Add or update a consumption entry
  Future<bool> saveConsumption(BuildContext context, ConsumptionModel consumption) async {
    try {
      // Fetch inventory item to validate and get costPerUnit/unit
      final inventoryItem = await _firestoreService.getInventoryById(consumption.itemId, context);
      if (inventoryItem == null) {
        ToastUtils.showError(context, 'Invalid item selected');
        return false;
      }

      // Validate stock availability for new consumption or increased quantity
      final isEdit = consumption.id.isNotEmpty;
      final originalConsumption = isEdit ? await _firestoreService.getConsumptionById(consumption.id, context) : null;
      final quantityDifference = isEdit ? consumption.quantity - (originalConsumption?.quantity ?? 0) : consumption.quantity;

      if (inventoryItem.currentStock < quantityDifference) {
        ToastUtils.showFinancialError(context, 'Quantity', consumption.quantity);
        return false;
      }

      // Update consumption
      final consumptionToSave = consumption.copyWith(
        cost: consumption.quantity * inventoryItem.costPerUnit,
        unit: inventoryItem.unit,
        recordedBy: _authProvider.user!.uid,
      );

      await _firestoreService.saveConsumption(context, consumptionToSave);

      // Update inventory stock
      final updatedStock = inventoryItem.currentStock - quantityDifference;
      await _firestoreService.updateInventory(
        context,
        inventoryItem.copyWith(currentStock: updatedStock),
      );

      return true;
    } catch (e) {
      ToastUtils.showError(context, 'Error saving consumption: $e');
      return false;
    }
  }

  // Delete a consumption entry
  Future<bool> deleteConsumption(BuildContext context, String consumptionId) async {
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      ToastUtils.showError(context, 'Access denied: Only admin or manager can delete consumption entries');
      return false;
    }

    try {
      // Fetch consumption to restore inventory stock
      final consumption = await _firestoreService.getConsumptionById(consumptionId, context);
      if (consumption == null) {
        ToastUtils.showError(context, 'Consumption entry not found');
        return false;
      }

      // Fetch inventory item
      final inventoryItem = await _firestoreService.getInventoryById(consumption.itemId, context);
      if (inventoryItem == null) {
        ToastUtils.showError(context, 'Associated inventory item not found');
        return false;
      }

      // Delete consumption
      await _firestoreService.deleteConsumption(context, consumptionId);

      // Restore inventory stock
      final updatedStock = inventoryItem.currentStock + consumption.quantity;
      await _firestoreService.updateInventory(
        context,
        inventoryItem.copyWith(currentStock: updatedStock),
      );

      return true;
    } catch (e) {
      ToastUtils.showError(context, 'Error deleting consumption: $e');
      return false;
    }
  }

  // Stream all consumption entries
  Stream<List<ConsumptionModel>> streamConsumption() {
    return _firestoreService.streamConsumption();
  }

  // Fetch a single consumption entry by ID
  Future<ConsumptionModel?> getConsumptionById(String id, BuildContext context) async {
    return await _firestoreService.getConsumptionById(id, context);
  }

  // Fetch inventory item by ID (for UI or validation)
  Future<InventoryModel?> getInventoryById(String id, BuildContext context) async {
    return await _firestoreService.getInventoryById(id, context);
  }

  // Stream inventory items (for dropdowns)
  Stream<List<InventoryModel>> streamInventory() {
    return _firestoreService.streamInventory();
  }
}
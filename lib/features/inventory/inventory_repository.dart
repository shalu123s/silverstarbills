import 'package:flutter/material.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:uuid/uuid.dart';

class InventoryRepository {
  final FirestoreService _firestoreService;
  final AuthProvider _authProvider;

  InventoryRepository({
    required FirestoreService firestoreService,
    required AuthProvider authProvider,
  })  : _firestoreService = firestoreService,
        _authProvider = authProvider;

  // Add or update an inventory item
  Future<bool> saveInventory(
    BuildContext context, {
    required String name,
    required String unit,
    required double costPerUnit,
    required double currentStock,
    required double minStockThreshold,
    String? notes,
    InventoryModel? existingItem,
  }) async {
    try {
      // Validate role for editing
      if (existingItem != null && !_authProvider.hasAccess(['admin', 'manager'])) {
        ToastUtils.showError(context, 'Access denied: Only admin or manager can edit inventory items');
        return false;
      }

      // Create or update inventory model
      final inventoryModel = InventoryModel(
        id: existingItem?.id ?? const Uuid().v4(),
        name: name,
        unit: unit,
        costPerUnit: costPerUnit,
        currentStock: currentStock,
        minStockThreshold: minStockThreshold,
        notes: notes?.isNotEmpty ?? false ? notes : null,
      );

      // Save to Firestore
      final success = await _firestoreService.saveInventory(context, inventoryModel);
      if (success) {
        ToastUtils.showSuccess(
          context,
          existingItem == null ? 'Inventory item added successfully' : 'Inventory item updated successfully',
        );
      }
      return success;
    } catch (e) {
      ToastUtils.showError(context, 'Error saving inventory item: $e');
      return false;
    }
  }

  // Delete an inventory item
  Future<bool> deleteInventory(BuildContext context, String itemId) async {
    if (!_authProvider.hasAccess(['admin', 'manager'])) {
      ToastUtils.showError(context, 'Access denied: Only admin or manager can delete inventory items');
      return false;
    }

    try {
      // Delete inventory item from Firestore
      final success = await _firestoreService.deleteInventory(context, itemId);
      if (success) {
        ToastUtils.showSuccess(context, 'Inventory item deleted successfully');
      }
      return success;
    } catch (e) {
      ToastUtils.showError(context, 'Error deleting inventory item: $e');
      return false;
    }
  }

  // Stream all inventory items
  Stream<List<InventoryModel>> streamInventory() {
    return _firestoreService.streamInventory();
  }

  // Fetch a single inventory item by ID
  Future<InventoryModel?> getInventoryById(String id,BuildContext context) async {
    return await _firestoreService.getInventoryById(id,context);
  }
}
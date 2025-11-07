// lib/core/models/inventory_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryModel {
  final String id;
  final String name;
  final String unit;
  final double costPerUnit;
  final double currentStock;
  final double? minStockThreshold;
  final String? notes;

  InventoryModel({
    required this.id,
    required this.name,
    required this.unit,
    required this.costPerUnit,
    required this.currentStock,
    this.minStockThreshold,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'unit': unit,
        'costPerUnit': costPerUnit,
        'currentStock': currentStock,
        'minStockThreshold': minStockThreshold,
        'notes': notes,
      };

  factory InventoryModel.fromJson(Map<String, dynamic> json) {
    return InventoryModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String,
      unit: json['unit'] as String,
      costPerUnit: _toDouble(json['costPerUnit']),
      currentStock: _toDouble(json['currentStock']),
      minStockThreshold: json['minStockThreshold'] == null ? null : _toDouble(json['minStockThreshold']),
      notes: json['notes'] as String?,
    );
  }

  // Safe conversion from dynamic → double
  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  bool get isLowStock => currentStock < (minStockThreshold ?? 10.0);

  InventoryModel copyWith({
    String? id,
    String? name,
    String? unit,
    double? costPerUnit,
    double? currentStock,
    double? minStockThreshold,
    String? notes,
  }) {
    return InventoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      currentStock: currentStock ?? this.currentStock,
      minStockThreshold: minStockThreshold ?? this.minStockThreshold,
      notes: notes ?? this.notes,
    );
  }
}
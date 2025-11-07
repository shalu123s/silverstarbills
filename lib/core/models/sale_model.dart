// lib/core/models/sale_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class SaleModel {
  final String id;
  final DateTime date;
  final List<SaleCategory> categories;
  final double totalAmount;
  final int totalQuantity;
  final String createdBy;
  final String? notes;

  SaleModel({
    required this.id,
    required this.date,
    required this.categories,
    required this.totalAmount,
    required this.totalQuantity,
    required this.createdBy,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': Timestamp.fromDate(date), // Save as Timestamp
        'categories': categories.map((cat) => cat.toJson()).toList(),
        'totalAmount': totalAmount,
        'totalQuantity': totalQuantity,
        'createdBy': createdBy,
        'notes': notes,
      };

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    return SaleModel(
      id: json['id'] as String,
      date: _parseTimestamp(json['date']),
      categories: (json['categories'] as List<dynamic>)
          .map((cat) => SaleCategory.fromJson(cat as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['totalAmount'] as num).toDouble(),
      totalQuantity: (json['totalQuantity'] as num).toInt(),
      createdBy: json['createdBy'] as String,
      notes: json['notes'] as String?,
    );
  }

  // HANDLE BOTH Timestamp AND String
  static DateTime _parseTimestamp(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  SaleModel copyWith({
    String? id,
    DateTime? date,
    List<SaleCategory>? categories,
    double? totalAmount,
    int? totalQuantity,
    String? createdBy,
    String? notes,
  }) {
    return SaleModel(
      id: id ?? this.id,
      date: date ?? this.date,
      categories: categories ?? this.categories,
      totalAmount: totalAmount ?? this.totalAmount,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      createdBy: createdBy ?? this.createdBy,
      notes: notes ?? this.notes,
    );
  }
}

class SaleCategory {
  final String name;
  final double amount;
  final int quantity;

  SaleCategory({
    required this.name,
    required this.amount,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'amount': amount,
        'quantity': quantity,
      };

  factory SaleCategory.fromJson(Map<String, dynamic> json) => SaleCategory(
        name: json['name'] as String,
        amount: (json['amount'] as num).toDouble(),
        quantity: (json['quantity'] as num).toInt(),
      );

  SaleCategory copyWith({
    String? name,
    double? amount,
    int? quantity,
  }) {
    return SaleCategory(
      name: name ?? this.name,
      amount: amount ?? this.amount,
      quantity: quantity ?? this.quantity,
    );
  }
}
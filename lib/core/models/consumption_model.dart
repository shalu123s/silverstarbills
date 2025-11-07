import 'package:cloud_firestore/cloud_firestore.dart';

class ConsumptionModel {
  final String id;
  final String itemId;
  final DateTime date;
  final double quantity;
  final double cost;
  final String recordedBy;
  final String? unit;
  final String? notes;

  ConsumptionModel({
    required this.id,
    required this.itemId,
    required this.date,
    required this.quantity,
    required this.cost,
    required this.recordedBy,
    this.unit,
    this.notes,
  });

  factory ConsumptionModel.fromJson(Map<String, dynamic> json) {
    return ConsumptionModel(
      id: json['id'] as String,
      itemId: json['itemId'] as String,
      date: (json['date'] as Timestamp).toDate(),
      quantity: (json['quantity'] as num).toDouble(),
      cost: (json['cost'] as num).toDouble(),
      recordedBy: json['recordedBy'] as String,
      unit: json['unit'] as String?,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'itemId': itemId,
      'date': Timestamp.fromDate(date),
      'quantity': quantity,
      'cost': cost,
      'recordedBy': recordedBy,
      'unit': unit,
      'notes': notes,
    };
  }

  ConsumptionModel copyWith({
    String? id,
    String? itemId,
    DateTime? date,
    double? quantity,
    double? cost,
    String? recordedBy,
    String? unit,
    String? notes,
  }) {
    return ConsumptionModel(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      date: date ?? this.date,
      quantity: quantity ?? this.quantity,
      cost: cost ?? this.cost,
      recordedBy: recordedBy ?? this.recordedBy,
      unit: unit ?? this.unit,
      notes: notes ?? this.notes,
    );
  }
}
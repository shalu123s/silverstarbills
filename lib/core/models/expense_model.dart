import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseModel {
  final String id;
  final DateTime date;
  final String category;
  final String description;
  final double amount;
  final String createdBy;
  final String? notes;
  final String? updatedBy;
  final DateTime? updatedAt;

  ExpenseModel({
    required this.id,
    required this.date,
    required this.category,
    required this.description,
    required this.amount,
    required this.createdBy,
    this.notes,
    this.updatedBy,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': Timestamp.fromDate(date),
        'category': category,
        'description': description,
        'amount': amount,
        'createdBy': createdBy,
        'notes': notes,
        'updatedBy': updatedBy,
        'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      };

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as String,
      date: _parseTimestamp(json['date']) ?? DateTime.now(),
      category: json['category'] as String,
      description: json['description'] as String,
      amount: (json['amount'] as num).toDouble(),
      createdBy: json['createdBy'] as String,
      notes: json['notes'] as String?,
      updatedBy: json['updatedBy'] as String?,
      updatedAt: _parseTimestamp(json['updatedAt']),
    );
  }


  // HANDLE BOTH Timestamp AND String
  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  ExpenseModel copyWith({
    String? id,
    DateTime? date,
    String? category,
    String? description,
    double? amount,
    String? createdBy,
    String? notes,
    String? updatedBy,
    DateTime? updatedAt,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      date: date ?? this.date,
      category: category ?? this.category,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      createdBy: createdBy ?? this.createdBy,
      notes: notes ?? this.notes,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
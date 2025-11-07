import 'package:cloud_firestore/cloud_firestore.dart';

class SalesRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add or update a sale
  Future<void> saveSale(Map<String, dynamic> saleData, {String? saleId}) async {
    try {
      final id = saleId ?? _firestore.collection('sales').doc().id;
      await _firestore.collection('sales').doc(id).set(saleData, SetOptions(merge: saleId != null));
    } catch (e) {
      throw Exception('Failed to save sale: $e');
    }
  }

  // Delete a sale by ID
  Future<void> deleteSale(String saleId) async {
    try {
      await _firestore.collection('sales').doc(saleId).delete();
    } catch (e) {
      throw Exception('Failed to delete sale: $e');
    }
  }

  // Fetch all sales
  Stream<QuerySnapshot> getSalesStream() {
    try {
      return _firestore
          .collection('sales')
          .orderBy('date', descending: true)
          .snapshots();
    } catch (e) {
      throw Exception('Failed to fetch sales: $e');
    }
  }

  // Fetch a specific sale by ID
  Future<Map<String, dynamic>?> getSaleById(String saleId) async {
    try {
      final doc = await _firestore.collection('sales').doc(saleId).get();
      return doc.data();
    } catch (e) {
      throw Exception('Failed to fetch sale: $e');
    }
  }

  // Fetch sales within a date range
  Future<List<Map<String, dynamic>>> getSalesByDateRange(DateTime start, DateTime end) async {
    try {
      final snapshot = await _firestore
          .collection('sales')
          .where('date', isGreaterThanOrEqualTo: start.toIso8601String())
          .where('date', isLessThan: end.toIso8601String())
          .orderBy('date', descending: true)
          .get();
      return snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
    } catch (e) {
      throw Exception('Failed to fetch sales by date range: $e');
    }
  }

// Calculate total sales amount for a date range
Future<double> getTotalSalesAmount(DateTime start, DateTime end) async {
  try {
    final snapshot = await _firestore
        .collection('sales')
        .where('date', isGreaterThanOrEqualTo: start.toIso8601String())
        .where('date', isLessThan: end.toIso8601String())
        .get();

    double total = 0.0;
    for (final doc in snapshot.docs) {
      final amount = (await doc.get('totalAmount') as num?)?.toDouble() ?? 0.0;
      total += amount;
    }
    return total;
  } catch (e) {
    throw Exception('Failed to calculate total sales: $e');
  }
}
}
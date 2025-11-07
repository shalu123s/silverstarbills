import 'package:cloud_firestore/cloud_firestore.dart';

class UsersRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Add or update a user
  Future<void> saveUser(Map<String, dynamic> userData, {String? userId}) async {
    try {
      final id = userId ?? _firestore.collection('users').doc().id;
      await _firestore.collection('users').doc(id).set(userData, SetOptions(merge: userId != null));
    } catch (e) {
      throw Exception('Failed to save user: $e');
    }
  }

  // Delete a user by ID
  Future<void> deleteUser(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).delete();
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  // Fetch all users
  Stream<QuerySnapshot> getUsersStream() {
    try {
      return _firestore
          .collection('users')
          .orderBy('createdAt', descending: true)
          .snapshots();
    } catch (e) {
      throw Exception('Failed to fetch users: $e');
    }
  }

  // Fetch a specific user by ID
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      return doc.data();
    } catch (e) {
      throw Exception('Failed to fetch user: $e');
    }
  }

  // Fetch users by role
  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('role', isEqualTo: role)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList();
    } catch (e) {
      throw Exception('Failed to fetch users by role: $e');
    }
  }

  // Update user permissions
  Future<void> updateUserPermissions(String userId, List<String> permissions) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'permissions': permissions,
      });
    } catch (e) {
      throw Exception('Failed to update permissions: $e');
    }
  }
}
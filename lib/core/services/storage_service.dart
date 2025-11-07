
import 'dart:io';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:path/path.dart' as path;  
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/theme.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  

  StorageService({required FirestoreService firestoreService});

  // Delete receipt from storage
  Future<bool> deleteReceipt(BuildContext context, {required String expenseId}) async {
    try {
      // Assuming receipts are stored under 'expenses/{expenseId}/filename'
      final storageRef = _storage.ref().child('expenses/$expenseId');
      await storageRef.listAll().then((result) async {
        for (var item in result.items) {
          await item.delete();
        }
      });
      return true;
    } catch (e) {
      print('Error deleting receipt: $e');
      return false;
    }
  }

  // Upload receipt to storage
  Future<String?> uploadReceipt(BuildContext context, {required String expenseId, required File file}) async {
    try {
      final storageRef = _storage.ref().child('expenses/$expenseId/${file.path.split('/').last}');
      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask.whenComplete(() {});
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print( 'Error uploading receipt: $e');
      return null;
    }
  }

  // Check role-based access
  Future<bool> _hasAccess(BuildContext context, List<String> allowedRoles) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.userModel;
    if (user == null) {
      Fluttertoast.showToast(
        msg: 'Access denied: User not authenticated',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
    final hasAccess = authProvider.hasAccess(allowedRoles);
    if (!hasAccess) {
      Fluttertoast.showToast(
        msg: 'Access denied: Insufficient permissions',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
    }
    return hasAccess;
  }

  // Upload file to Firebase Storage and update Firestore metadata
  Future<String?> uploadFile({
    required BuildContext context,
    required File file,
    required String collection, // e.g., 'expenses', 'inventory'
    required String docId, // e.g., expenseId, itemId
    required String fileType, // e.g., 'receipts', 'documents'
  }) async {
    if (!await _hasAccess(context, ['admin', 'manager'])) return null;

    try {
      final fileName = path.basename(file.path);
      final storagePath = '$collection/$docId/$fileType/$fileName';
      final ref = _storage.ref().child(storagePath);
      
      // Upload file
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      // Update Firestore with file URL
      final fieldName = collection == 'expenses' ? 'receiptUrl' : 'documentUrl';
      await FirebaseFirestore.instance.collection(collection).doc(docId).update({
        fieldName: downloadUrl,
        'updatedBy': Provider.of<AuthProvider>(context, listen: false).user!.uid,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      Fluttertoast.showToast(
        msg: 'File uploaded successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return downloadUrl;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error uploading file: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return null;
    }
  }

 // Get download URL for a file
  Future<String?> getFileUrl({
    required String collection, // e.g., 'expenses', 'inventory'
    required String docId, // e.g., expenseId, itemId
    required String fileType, // e.g., 'receipts', 'documents'
    required String fileName,
    required BuildContext context, // Added BuildContext parameter
  }) async {
    try {
      final storagePath = '$collection/$docId/$fileType/$fileName';
      final ref = _storage.ref().child(storagePath);
      final downloadUrl = await ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error fetching file URL: $e',
        backgroundColor: context.customColors.error, // Use theme color
        textColor: Colors.white,
      );
      return null;
    }
  }

  // Delete file from Firebase Storage and update Firestore metadata
  Future<bool> deleteFile({
    required BuildContext context,
    required String collection, // e.g., 'expenses', 'inventory'
    required String docId, // e.g., expenseId, itemId
    required String fileType, // e.g., 'receipts', 'documents'
    required String fileName,
  }) async {
    if (!await _hasAccess(context, ['admin', 'manager'])) return false;

    try {
      final storagePath = '$collection/$docId/$fileType/$fileName';
      await _storage.ref().child(storagePath).delete();

      // Update Firestore to remove file URL
      final fieldName = collection == 'expenses' ? 'receiptUrl' : 'documentUrl';
      await FirebaseFirestore.instance.collection(collection).doc(docId).update({
        fieldName: null,
        'updatedBy': Provider.of<AuthProvider>(context, listen: false).user!.uid,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      Fluttertoast.showToast(
        msg: 'File deleted successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      return true;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error deleting file: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }
}
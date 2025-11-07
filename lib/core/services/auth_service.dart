import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/theme.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Sign in with email and password
  Future<UserModel?> signIn(String email, String password, BuildContext context) async {
    try {
      // Attempt Firebase Auth sign-in
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        Fluttertoast.showToast(
          msg: 'Authentication failed: No user found',
          backgroundColor: context.customColors.error,
          textColor: Colors.white,
        );
        return null;
      }

      // Fetch user data from Firestore
      final userDoc = await _firestore.collection('users').doc(firebaseUser.uid).get();
      if (!userDoc.exists) {
        Fluttertoast.showToast(
          msg: 'User data not found in database',
          backgroundColor: context.customColors.error,
          textColor: Colors.white,
        );
        await _auth.signOut(); // Sign out if no user data
        return null;
      }

      return UserModel.fromJson(userDoc.data()!);
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'No user found for this email';
          break;
        case 'wrong-password':
          errorMessage = 'Incorrect password';
          break;
        case 'invalid-email':
          errorMessage = 'Invalid email format';
          break;
        default:
          errorMessage = 'Authentication error: ${e.message}';
      }
      Fluttertoast.showToast(
        msg: errorMessage,
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return null;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Unexpected error: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return null;
    }
  }

  // Sign out
  Future<void> signOut(BuildContext context) async {
    try {
      await _auth.signOut();
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error signing out: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
    }
  }

  // Check if session is valid (within 7 days)
  Future<bool> isSessionValid(BuildContext context) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Refresh token to check validity
      await user.getIdToken(true);
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      return userDoc.exists;
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Session validation error: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return false;
    }
  }

  // Check if user has access based on role
  bool hasAccess(List<String> allowedRoles, String? role) {
    if (role == null) return false;
    return allowedRoles.contains(role);
  }

  // Get current user model
  Future<UserModel?> getCurrentUser(BuildContext context) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (!userDoc.exists) return null;

      return UserModel.fromJson(userDoc.data()!);
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error fetching user data: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return null;
    }
  }
}
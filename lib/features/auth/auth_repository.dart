import 'package:flutter/material.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/core/services/auth_service.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';

class AuthRepository {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthRepository({
    required AuthService authService,
    required FirestoreService firestoreService,
  })  : _authService = authService,
        _firestoreService = firestoreService;

  // Sign in with email and password
  Future<UserModel?> signIn(BuildContext context, String email, String password) async {
    try {
      final userModel = await _authService.signIn(email, password, context);
      if (userModel == null) {
        ToastUtils.showError(context, 'Login failed: Invalid credentials or user data');
        print(context, );
        return null;
      }
      return userModel;
    } catch (e) {
      ToastUtils.showError(context, 'Login error: $e');
      return null;
    }
  }

  // Sign out
  Future<void> signOut(BuildContext context) async {
    try {
      await _authService.signOut(context);
      ToastUtils.showSuccess(context, 'Signed out successfully');
    } catch (e) {
      ToastUtils.showError(context, 'Error signing out: $e');
    }
  }

  // Check if session is valid
  Future<bool> isSessionValid(BuildContext context) async {
    try {
      final isValid = await _authService.isSessionValid(context); // Adjusted based on error
      if (!isValid) {
        ToastUtils.showError(context, 'Session expired or invalid');
      }
      return isValid;
    } catch (e) {
      ToastUtils.showError(context, 'Session validation error: $e');
      return false;
    }
  }

  // Get current user
  Future<UserModel?> getCurrentUser(BuildContext context) async {
    try {
      final userModel = await _authService.getCurrentUser(context); // Adjusted based on error
      if (userModel == null) {
        ToastUtils.showError(context, 'No user is currently authenticated');
      }
      return userModel;
    } catch (e) {
      ToastUtils.showError(context, 'Error fetching user: $e');
      return null;
    }
  }

  // Check if user has access based on role
  bool hasAccess(List<String> allowedRoles, String? role) {
    return _authService.hasAccess(allowedRoles, role);
  }

  // Fetch user by ID (for audit trail lookups)
  Future<UserModel?> getUserById(BuildContext context, String userId) async {
    try {
      final userModel = await _firestoreService.getUserById(userId, context); // Adjusted based on error
      if (userModel == null) {
        ToastUtils.showError(context, 'User not found');
      }
      return userModel;
    } catch (e) {
      ToastUtils.showError(context, 'Error fetching user: $e');
      return null;
    }
  }
}
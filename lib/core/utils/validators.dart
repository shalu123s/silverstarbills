import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';

class Validators {

  static String? validateNonNegativeNumber(String? value, String fieldName, BuildContext context) {
  if (value == null || value.isEmpty) {
    return '$fieldName is required';
  }
  final number = double.tryParse(value);
  if (number == null || number < 0) {
    return '$fieldName must be a non-negative number';
  }
  return null;
}

static String? validateNumeric(String? value, String field, {bool allowNegative = true}) {
    if (value == null || value.isEmpty) return '$field is required';
    final num = double.tryParse(value);
    if (num == null || (!allowNegative && num < 0)) return 'Enter a valid $field';
    return null;
  }

  // Validate email format
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  // Validate password (minimum 6 characters)
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  // Validate non-empty string
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  // Validate positive number (double)
  static String? validatePositiveNumber(String? value, String fieldName, BuildContext context) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    final number = double.tryParse(value);
    final currency = context.read<AppProvider>().currencySymbol;
    if (number == null) {
      return 'Enter a valid number for $fieldName';
    }
    if (number <= 0) {
      return '$fieldName must be greater than 0 $currency';
    }
    return null;
  }

  // Validate positive integer
  static String? validatePositiveInteger(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    final number = int.tryParse(value);
    if (number == null) {
      return 'Enter a valid integer for $fieldName';
    }
    if (number <= 0) {
      return '$fieldName must be greater than 0';
    }
    return null;
  }

  // Validate role (must be admin, manager, or staff)
  static String? validateRole(String? value) {
    if (value == null || value.isEmpty) {
      return 'Role is required';
    }
    if (!['admin', 'manager', 'staff'].contains(value.toLowerCase())) {
      return 'Role must be admin, manager, or staff';
    }
    return null;
  }

  // Validate category name (non-empty, max length 50)
  static String? validateCategoryName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Category name is required';
    }
    if (value.length > 50) {
      return 'Category name must be 50 characters or less';
    }
    return null;
  }

  // Validate description/notes (optional, max length 500)
  static String? validateDescription(String? value) {
    if (value != null && value.length > 500) {
      return 'Description must be 500 characters or less';
    }
    return null;
  }
}
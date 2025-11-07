// lib/core/utils/toast_utils.dart
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:flutter/foundation.dart'; // <-- ADD THIS

class ToastUtils {
  // Helper: Convert Color → CSS hex string (for web)
  static String _colorToCssHex(Color color, {double opacity = 1.0}) {
    final hex = color.value.toRadixString(16).padLeft(8, '0');
    final r = hex.substring(2, 4);
    final g = hex.substring(4, 6);
    final b = hex.substring(6, 8);
    if (opacity < 1.0) {
      final a = (opacity * 255).round().toRadixString(16).padLeft(2, '0');
      return '#$r$g$b$a';
    }
    return '#$r$g$b';
  }

  // Unified show method
  static void _showToast({
    required BuildContext context,
    required String message,
    required Color backgroundColor,
    required Color textColor,
    int durationSeconds = 3,
    ToastGravity gravity = ToastGravity.BOTTOM,
    String webPosition = 'center',
  }) {
    if (kIsWeb) {
      // Use SnackBar on Web
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
          ),
          backgroundColor: backgroundColor,
          duration: Duration(seconds: durationSeconds),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: webPosition == 'center'
              ? EdgeInsets.symmetric(
                  horizontal: MediaQuery.of(context).size.width * 0.3,
                  vertical: 20,
                )
              : null,
        ),
      );
    } else {
      // Use Fluttertoast on Mobile
      Fluttertoast.showToast(
        msg: message,
        toastLength: Toast.LENGTH_LONG,
        timeInSecForIosWeb: durationSeconds,
        backgroundColor: backgroundColor,
        textColor: textColor,
        fontSize: 16.0,
        gravity: gravity,
        webPosition: webPosition,
        webBgColor: _colorToCssHex(backgroundColor, opacity: 0.9),
      );
    }
  }

  // Success Toast
  static void showSuccess(BuildContext context, String message, {int durationSeconds = 3}) {
    _showToast(
      context: context,
      message: message,
      backgroundColor: context.customColors.success,
      textColor: Colors.white,
      durationSeconds: durationSeconds,
    );
  }

  // Error Toast
  static void showError(BuildContext context, String message, {int durationSeconds = 3}) {
    _showToast(
      context: context,
      message: message,
      backgroundColor: context.customColors.error,
      textColor: Colors.white,
      durationSeconds: durationSeconds,
    );
  }

  // Info Toast
  static void showInfo(BuildContext context, String message, {int durationSeconds = 3}) {
    _showToast(
      context: context,
      message: message,
      backgroundColor: context.customColors.info,
      textColor: Colors.white,
      durationSeconds: durationSeconds,
    );
  }

  // Financial Error with Rupee
  static void showFinancialError(BuildContext context, String fieldName, double value) {
    final currency = context.read<AppProvider>().currencySymbol;
    final message = 'Invalid $fieldName: Must be greater than $currency 0';
    showError(context, message);
  }
}
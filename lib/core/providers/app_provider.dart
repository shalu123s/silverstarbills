import 'package:flutter/material.dart';

class AppProvider with ChangeNotifier {
  // Report period (Daily, Weekly, Monthly, Yearly, Custom)
  String _reportPeriod = 'Daily';
  DateTime? _customStartDate;
  DateTime? _customEndDate;

  // Currency and business name (as per spec)
  final String currencySymbol = '₹';
  final String businessName = 'Silver Star';

  // Getters
  String get reportPeriod => _reportPeriod;
  DateTime? get customStartDate => _customStartDate;
  DateTime? get customEndDate => _customEndDate;

  // Set report period and update date range accordingly
  void setReportPeriod(String period) {
    _reportPeriod = period;
    _updateDateRangeForPeriod();
    notifyListeners();
  }

  // Set custom date range for reports
  void setCustomDateRange(DateTime? start, DateTime? end) {
    if (_reportPeriod == 'Custom') {
      _customStartDate = start;
      _customEndDate = end;
      notifyListeners();
    }
  }

  // Calculate date range based on selected period
  void _updateDateRangeForPeriod() {
    final now = DateTime.now();
    switch (_reportPeriod) {
      case 'Daily':
        _customStartDate = DateTime(now.year, now.month, now.day);
        _customEndDate = _customStartDate!.add(const Duration(days: 1));
        break;
      case 'Weekly':
        _customStartDate = now.subtract(Duration(days: now.weekday - 1));
        _customEndDate = _customStartDate!.add(const Duration(days: 7));
        break;
      case 'Monthly':
        _customStartDate = DateTime(now.year, now.month, 1);
        _customEndDate = DateTime(now.year, now.month + 1, 1);
        break;
      case 'Yearly':
        _customStartDate = DateTime(now.year, 1, 1);
        _customEndDate = DateTime(now.year + 1, 1, 1);
        break;
      case 'Custom':
        // Keep existing custom dates or default to today
        _customStartDate ??= DateTime(now.year, now.month, now.day);
        _customEndDate ??= _customStartDate!.add(const Duration(days: 1));
        break;
    }
  }

  // Get date range for Firestore queries
  Map<String, DateTime?> getDateRange() {
    return {
      'start': _customStartDate,
      'end': _customEndDate,
    };
  }

  // Reset to default period (Daily)
  void resetReportPeriod() {
    _reportPeriod = 'Daily';
    _updateDateRangeForPeriod();
    notifyListeners();
  }
}
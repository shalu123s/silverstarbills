import 'package:intl/intl.dart';

extension DateTimeUtils on DateTime {
  // Get end of day for the current DateTime
  DateTime endOfDay() {
    return DateTime(year, month, day, 23, 59, 59, 999);
  }
}

class DateUtils {
  // Format DateTime to a readable string (e.g., "15/10/2025")
  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  // Format DateTime to a readable date and time string (e.g., "15/10/2025 09:00 PM")
  static String formatDateTime(DateTime date) {
    return DateFormat('dd/MM/yyyy hh:mm a').format(date);
  }

  // Parse Firestore ISO 8601 string to DateTime
  static DateTime parseFirestoreDate(String dateString) {
    try {
      return DateTime.parse(dateString);
    } catch (e) {
      return DateTime.now(); // Fallback to current date on error
    }
  }

  // Get start of day for a given DateTime
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // Get end of day for a given DateTime (moved to extension, kept for compatibility)
  @deprecated
  static DateTime endOfDay(DateTime date) {
    return date.endOfDay(); // Delegate to extension method
  }

  // Get start of week for a given DateTime (Monday as start of week)
  static DateTime startOfWeek(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  // Get end of week for a given DateTime (Sunday as end of week)
  static DateTime endOfWeek(DateTime date) {
    return date.add(Duration(days: DateTime.daysPerWeek - date.weekday)).endOfDay();
  }

  // Get start of month for a given DateTime
  static DateTime startOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  // Get end of month for a given DateTime
  static DateTime endOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).endOfDay(); // Last day of the month
  }

  // Get date range for filtering (e.g., for Firestore queries)
  static Map<String, DateTime> getDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return {
      'start': startOfDay(startDate),
      'end': endOfDay(startDate), // Use static method for consistency
    };
  }

  // Convert DateTime to Firestore-compatible ISO 8601 string
  static String toFirestoreDate(DateTime date) {
    return date.toIso8601String();
  }

  // Check if a date is within a range
  static bool isDateInRange({
    required DateTime date,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final start = startOfDay(startDate);
    final end = endOfDay(endDate);
    return date.isAfter(start.subtract(Duration(milliseconds: 1))) && date.isBefore(end.add(Duration(milliseconds: 1)));
  }
}
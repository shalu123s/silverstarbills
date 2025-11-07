import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

final ThemeData appTheme = ThemeData(
  // Primary color palette: Amber to Orange gradient
  primaryColor: const Color(0xFFf97316), // Vibrant orange
  primarySwatch: Colors.amber,
  colorScheme: ColorScheme.fromSwatch(
    primarySwatch: Colors.amber,
    accentColor: const Color(0xFFea580c), // Slightly darker orange
    errorColor: const Color(0xFFef4444), // Red for errors
    backgroundColor: const Color(0xFFf9fafb), // Light background
  ),

  // Typography: Inter font from Google Fonts
  fontFamily: GoogleFonts.inter().fontFamily,
  textTheme: TextTheme(
    // Headings: Bold, large sizes
    displayLarge: GoogleFonts.inter(
      fontSize: 32,
      fontWeight: FontWeight.bold,
      color: Colors.black87,
    ),
    displayMedium: GoogleFonts.inter(
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: Colors.black87,
    ),
    displaySmall: GoogleFonts.inter(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Colors.black87,
    ),
    // Body: Regular weight
    bodyLarge: GoogleFonts.inter(
      fontSize: 16,
      fontWeight: FontWeight.normal,
      color: Colors.black87,
    ),
    bodyMedium: GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.normal,
      color: Colors.black87,
    ),
    // Small text: 0.875rem (14px)
    bodySmall: GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.normal,
      color: Colors.black54,
    ),
  ),

  // Button styles
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFf97316), // Primary orange button
      foregroundColor: Colors.white,
      textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      elevation: 2,
      shadowColor: Colors.black26,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFFd97706), // Amber outline
      side: const BorderSide(color: Color(0xFFd97706), width: 2),
      textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  ),

  // Card styles
  cardTheme: CardTheme(
    color: const Color(0xFFffffff), // White for cards
    elevation: 4,
    shadowColor: Colors.black12,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    margin: const EdgeInsets.all(8),
  ),

  // Input field styles
  inputDecorationTheme: InputDecorationTheme(
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFe5e7eb)), // Border color
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFe5e7eb)), // Border color
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFf97316), width: 2), // Primary
    ),
    labelStyle: GoogleFonts.inter(color: const Color(0xFF6b7280)), // textSecondary
    prefixIconColor: const Color(0xFF6b7280), // textSecondary
  ),

  // AppBar styles
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.white,
    elevation: 2,
    shadowColor: Colors.black12,
    titleTextStyle: GoogleFonts.inter(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: Colors.black87,
    ),
    iconTheme: const IconThemeData(color: Colors.black87),
  ),

  // Navigation (Drawer/Sidebar) styles
  drawerTheme: DrawerThemeData(
    backgroundColor: Colors.white,
    elevation: 4,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
  ),

  // TabBar styles for Reports
  tabBarTheme: TabBarTheme(
    labelColor: const Color(0xFFd97706), // Amber
    unselectedLabelColor: Colors.black54,
    labelStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
    unselectedLabelStyle: GoogleFonts.inter(fontSize: 16),
    indicator: const UnderlineTabIndicator(
      borderSide: BorderSide(color: Color(0xFFd97706), width: 2),
    ),
  ),

  // Custom colors for specific use cases
  extensions: <ThemeExtension<dynamic>>[
    CustomColors(
      primary: const Color(0xFFf97316), // Vibrant orange
      secondary: const Color(0xFFea580c), // Slightly darker orange
      success: const Color(0xFF22c55e), // Green for success
      warning: const Color(0xFFf59e0b), // Yellow for warnings
      error: const Color(0xFFef4444), // Red for errors
      info: const Color(0xFF3b82f6), // Blue for info
      disabled: const Color(0xFF9ca3af), // Gray for disabled states
      textPrimary: const Color(0xFF1f2937), // Dark gray for primary text
      textSecondary: const Color(0xFF6b7280), // Lighter gray for secondary text
      background: const Color(0xFFf9fafb), // Light background
      cardBackground: const Color(0xFFffffff), // White for cards
      border: const Color(0xFFe5e7eb), // Light border
      shadow: const Color(0xFF374151), // Dark shadow for depth
      neutral: const Color(0xFF9ca3af), // Define neutral (e.g., gray)
    ),
  ],
);

// Custom colors extension for easy access
class CustomColors extends ThemeExtension<CustomColors> {
  final Color primary;
  final Color secondary;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color disabled;
  final Color textPrimary;
  final Color textSecondary;
  final Color background;
  final Color cardBackground;
  final Color border;
  final Color shadow;
  final Color neutral;

  CustomColors({
    required this.primary,
    required this.secondary,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.disabled,
    required this.textPrimary,
    required this.textSecondary,
    required this.background,
    required this.cardBackground,
    required this.border,
    required this.shadow,
    required this.neutral,
  });

  @override
  CustomColors copyWith({
    Color? primary,
    Color? secondary,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? disabled,
    Color? textPrimary,
    Color? textSecondary,
    Color? background,
    Color? cardBackground,
    Color? border,
    Color? shadow,
    Color? neutral
  }) {
    return CustomColors(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
      disabled: disabled ?? this.disabled,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      background: background ?? this.background,
      cardBackground: cardBackground ?? this.cardBackground,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      neutral: neutral ?? this.neutral,
    );
  }

  @override
  CustomColors lerp(ThemeExtension<CustomColors>? other, double t) {
    if (other is! CustomColors) return this;
    return CustomColors(
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      background: Color.lerp(background, other.background, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}


// Gradient for headers and logo
const LinearGradient primaryGradient = LinearGradient(
  colors: [Color(0xFFd97706), Color(0xFFea580c)], // Amber to Orange
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// Helper to access custom colors
extension CustomColorsExtension on BuildContext {
  CustomColors get customColors => Theme.of(this).extension<CustomColors>()!;
}
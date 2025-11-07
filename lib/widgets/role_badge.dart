import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ss_bill_management/theme.dart';

class RoleBadge extends StatelessWidget {
  final String role;
  final double size;

  const RoleBadge({
    super.key,
    required this.role,
    this.size = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    Color badgeColor;
    String displayRole;

    switch (role.toLowerCase()) {
      case 'admin':
        badgeColor = context.customColors.success;
        displayRole = 'Admin';
        break;
      case 'manager':
        badgeColor = context.customColors.warning;
        displayRole = 'Manager';
        break;
      case 'user':
        badgeColor = context.customColors.info;
        displayRole = 'User';
        break;
      default:
        badgeColor = context.customColors.disabled;
        displayRole = 'Unknown';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: size / 4, vertical: size / 8),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.2),
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: badgeColor, width: 1),
      ),
      child: Text(
        displayRole,
        style: GoogleFonts.inter(
          fontSize: size * 0.6,
          fontWeight: FontWeight.bold,
          color: badgeColor,
        ),
      ),
    );
  }
}
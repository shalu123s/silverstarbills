import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:intl/intl.dart';

class Sidebar extends StatelessWidget {
  final String currentRoute;
  final Function(String) onNavigate;

  const Sidebar({
    super.key,
    required this.currentRoute,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final DateTime now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30)); // IST adjustment
    final String formattedDate = DateFormat('dd/MM/yyyy').format(now);
    final String formattedTime = DateFormat('hh:mm a').format(now);

    return Container(
      width: 250,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [context.customColors.primary, context.customColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: context.customColors.shadow.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: context.customColors.background,
                  child: Text(
                    authProvider.user?.displayName?.substring(0, 1).toUpperCase() ?? 'U',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: context.customColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  authProvider.user?.displayName ?? 'User',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.customColors.textPrimary,
                  ),
                ),
                Text(
                  authProvider.user?.email ?? 'user@example.com',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: context.customColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          // Navigation Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildNavItem(
                  context,
                  icon: Icons.dashboard,
                  title: 'Dashboard',
                  route: '/dashboard',
                ),
                _buildNavItem(
                  context,
                  icon: Icons.store,
                  title: 'Sales',
                  route: '/sales',
                ),
                _buildNavItem(
                  context,
                  icon: Icons.people,
                  title: 'Users',
                  route: '/users',
                ),
                _buildNavItem(
                  context,
                  icon: Icons.bar_chart,
                  title: 'Reports',
                  route: '/reports',
                ),
              ],
            ),
          ),
          // Footer with Date and Time
          Container(
            padding: const EdgeInsets.all(16),
            color: context.customColors.cardBackground.withOpacity(0.8),
            child: Column(
              children: [
                Text(
                  'Date: $formattedDate',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: context.customColors.textSecondary,
                  ),
                ),
                Text(
                  'Time: $formattedTime IST',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: context.customColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    await authProvider.signOut(context);
                    onNavigate('/login');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.customColors.error,
                    minimumSize: const Size(double.infinity, 40),
                  ),
                  child: Text(
                    'Logout',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String route,
  }) {
    final isSelected = currentRoute == route;
    return ListTile(
      leading: Icon(icon, color: isSelected ? context.customColors.textPrimary : context.customColors.textSecondary),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 16,
          color: isSelected ? context.customColors.textPrimary : context.customColors.textSecondary,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onTap: () => onNavigate(route),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      tileColor: isSelected ? context.customColors.cardBackground.withOpacity(0.5) : null,
    );
  }
}
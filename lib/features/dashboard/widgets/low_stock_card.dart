import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/models/inventory_model.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/features/dashboard/dashboard_repository.dart';
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/theme.dart';

class LowStockCard extends StatelessWidget {
  const LowStockCard({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final dashboardRepository = Provider.of<DashboardRepository>(context);
    final isAdminOrManager = authProvider.hasAccess(['admin', 'manager']);

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Low Stock Alerts',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: context.customColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            if (!isAdminOrManager)
              Text(
                'Access restricted: Only admin or manager can view low stock alerts.',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: context.customColors.textSecondary,
                ),
              )
            else
              StreamBuilder<List<InventoryModel>>(
                stream: dashboardRepository.streamLowStockItems(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      ToastUtils.showError(context, 'Error loading low stock items: ${snapshot.error}');
                    });
                    return Text(
                      'Error loading low stock items',
                      style: GoogleFonts.inter(color: context.customColors.error),
                    );
                  }
                  final lowStockItems = snapshot.data ?? [];
                  if (lowStockItems.isEmpty) {
                    return Text(
                      'No low stock items at the moment.',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        color: context.customColors.textSecondary,
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: lowStockItems.length,
                    separatorBuilder: (context, index) => const Divider(height: 8),
                    itemBuilder: (context, index) {
                      final item = lowStockItems[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.name,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.customColors.textPrimary,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Stock: ${item.currentStock} ${item.unit}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: context.customColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Minimum Threshold: ${item.minStockThreshold} ${item.unit}',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: context.customColors.error,
                              ),
                            ),
                          ],
                        ),
                        trailing: Icon(
                          Icons.warning_amber_rounded,
                          color: context.customColors.error,
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

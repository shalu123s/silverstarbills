import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/features/dashboard/dashboard_repository.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/theme.dart';

class StatsCard extends StatefulWidget {
  const StatsCard({super.key});

  @override
  State<StatsCard> createState() => _StatsCardState();
}

class _StatsCardState extends State<StatsCard> {
  String _selectedRange = 'Today'; // Default date range
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _updateDateRange();
  }

  // Update date range based on selection
  void _updateDateRange() {
    final now = DateTime.now();
    setState(() {
      if (_selectedRange == 'Today') {
        _startDate = customDateUtils.DateUtils.startOfDay(now);
        _endDate = customDateUtils.DateUtils.endOfDay(now);
      } else if (_selectedRange == 'This Week') {
        _startDate = customDateUtils.DateUtils.startOfWeek(now);
        _endDate = customDateUtils.DateUtils.endOfWeek(now);
      } else if (_selectedRange == 'This Month') {
        _startDate = customDateUtils.DateUtils.startOfMonth(now);
        _endDate = customDateUtils.DateUtils.endOfMonth(now);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final dashboardRepository = Provider.of<DashboardRepository>(context);
    final currencySymbol = context.read<AppProvider>().currencySymbol;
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Financial Stats',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: context.customColors.textPrimary,
                  ),
                ),
                DropdownButton<String>(
                  value: _selectedRange,
                  items: ['Today', 'This Week', 'This Month'].map((range) {
                    return DropdownMenuItem<String>(
                      value: range,
                      child: Text(
                        range,
                        style: GoogleFonts.inter(fontSize: 14),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRange = value;
                        _updateDateRange();
                      });
                    }
                  },
                  style: GoogleFonts.inter(color: context.customColors.textPrimary),
                  underline: Container(),
                  icon: Icon(Icons.arrow_drop_down, color: context.customColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!isAdminOrManager)
              Text(
                'Access restricted: Only admin or manager can view expenses and COGS.',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: context.customColors.textSecondary,
                ),
              )
            else
              Column(
                children: [
                  _buildStatRow(
                    context,
                    label: 'Total Sales',
                    stream: dashboardRepository.streamTotalSales(startDate: _startDate, endDate: _endDate),
                    currencySymbol: currencySymbol,
                  ),
                  const SizedBox(height: 12),
                  _buildStatRow(
                    context,
                    label: 'Total Expenses',
                    stream: dashboardRepository.streamTotalExpenses(),
                    currencySymbol: currencySymbol,
                  ),
                  const SizedBox(height: 12),
                  _buildStatRow(
                    context,
                    label: 'Cost of Goods Sold',
                    stream: dashboardRepository.streamTotalCOGS(),
                    currencySymbol: currencySymbol,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // Build a row for a single stat
  Widget _buildStatRow(BuildContext context, {required String label, required Stream<double> stream, required String currencySymbol}) {
    return StreamBuilder<double>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.customColors.textPrimary,
                ),
              ),
              const CircularProgressIndicator(strokeWidth: 2),
            ],
          );
        }
        if (snapshot.hasError) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ToastUtils.showError(context, 'Error loading $label: ${snapshot.error}');
          });
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.customColors.textPrimary,
                ),
              ),
              Text(
                'Error',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: context.customColors.error,
                ),
              ),
            ],
          );
        }
        final amount = snapshot.data ?? 0.0;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.customColors.textPrimary,
              ),
            ),
            Text(
              '$currencySymbol${amount.toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: context.customColors.primary,
              ),
            ),
          ],
        );
      },
    );
  }
}


import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/constants/colors.dart';
import 'package:ss_bill_management/core/constants/strings.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/utils/date_utils.dart' as customDateUtils;
import 'package:ss_bill_management/core/utils/toast_utils.dart';
import 'package:ss_bill_management/features/reports/reports_repository.dart';
import 'package:ss_bill_management/features/reports/widgets/expenses_breakdown_tab.dart';
import 'package:ss_bill_management/features/reports/widgets/sales_breakdown_tab.dart';
import 'package:ss_bill_management/features/reports/widgets/summary_tab.dart';


class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = 'Daily';
  DateTime? _startDate;
  DateTime? _endDate;
  Map<String, dynamic>? _reportData;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _generateReport() async {
    DateTime now = DateTime.now();
    DateTime start;
    DateTime end = now.add(const Duration(days: 1)); // Default to next day for end

    switch (_selectedPeriod) {
      case 'Daily':
        start = DateTime(now.year, now.month, now.day);
        end = start.add(const Duration(days: 1));
        break;
      case 'Weekly':
        int daysToSubtract = now.weekday - 1; // Monday start
        start = now.subtract(Duration(days: daysToSubtract));
        start = DateTime(start.year, start.month, start.day);
        end = start.add(const Duration(days: 7));
        break;
      case 'Monthly':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 1);
        break;
      case 'Yearly':
        start = DateTime(now.year, 1, 1);
        end = DateTime(now.year + 1, 1, 1);
        break;
      case 'Custom':
        if (_startDate == null || _endDate == null) {
          ToastUtils.showError(context, 'Please select start and end dates.');
          return;
        }
        start = _startDate!;
        end = _endDate!.add(const Duration(days: 1));
        if (start.isAfter(end)) {
          ToastUtils.showError(context, 'Start date must be before end date.');
          return;
        }
        break;
      default:
        return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repo = Provider.of<ReportsRepository>(context, listen: false);
      _reportData = await repo.generateReport(start, end);
      setState(() {});
    } catch (e) {
      ToastUtils.showError(context, 'Error generating report: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profit & Loss Reports'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Report Generator Section
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Select Report Period',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          DropdownButton<String>(
                            value: _selectedPeriod,
                            isExpanded: true,
                            items: ['Daily', 'Weekly', 'Monthly', 'Yearly', 'Custom']
                                .map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedPeriod = newValue!;
                              });
                            },
                          ),
                          if (_selectedPeriod == 'Custom') ...[
                            const SizedBox(height: 16),
                            _buildDatePickerField('Start Date', _startDate, (picked) {
                              setState(() {
                                _startDate = picked;
                              });
                            }),
                            const SizedBox(height: 8),
                            _buildDatePickerField('End Date', _endDate, (picked) {
                              setState(() {
                                _endDate = picked;
                              });
                            }),
                          ],
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _generateReport,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                 colors: [Colors.amber, Colors.orange],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              child: const Text(
                                'Generate Report',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_reportData != null) ...[
                    const SizedBox(height: 24),
                    // Period date range display
                    Text(
                      'Report for ${customDateUtils.DateUtils.formatDate(_reportData!['startDate'])} to ${customDateUtils.DateUtils.formatDate(_reportData!['endDate'])}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    // 4 Summary Cards
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        _buildSummaryCard(
                          'Total Sales',
                          _reportData!['totalSales'],
                          Colors.green,
                          Icons.point_of_sale,
                        ),
                        _buildSummaryCard(
                          'Total Expenses',
                          _reportData!['totalExpenses'],
                          Colors.red,
                          Icons.money_off,
                        ),
                        _buildSummaryCard(
                          'Total COGS',
                          _reportData!['totalCOGS'],
                          Colors.orange,
                          Icons.production_quantity_limits,
                        ),
                        _buildSummaryCard(
                          'Net Profit',
                          _reportData!['netProfit'],
                          _reportData!['netProfit'] >= 0 ? Colors.blue : Colors.red,
                          Icons.trending_up,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Report Details Card with Tabs
                    Card(
                      elevation: 4,
                      child: Column(
                        children: [
                          TabBar(
                            controller: _tabController,
                            tabs: const [
                              Tab(text: 'Summary'),
                              Tab(text: 'Sales Breakdown'),
                              Tab(text: 'Expense Breakdown'),
                            ],
                            labelColor: Colors.black,
                            unselectedLabelColor: Colors.grey,
                            indicatorColor: Colors.orange,
                          ),
                          SizedBox(
                            height: 400, // Adjustable based on content
                            child: TabBarView(
                              controller: _tabController,
                              children: [
                                SummaryTab(reportData: _reportData!),
                                SalesBreakdownTab(breakdown: _reportData!['salesBreakdown']),
                                ExpensesBreakdownTab(breakdown: _reportData!['expensesBreakdown']),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildDatePickerField(
    String label,
    DateTime? date,
    Function(DateTime) onDateSelected,
  ) {
    return TextField(
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today),
        border: const OutlineInputBorder(),
      ),
      controller: TextEditingController(
        text: customDateUtils.DateUtils.formatDate(date!) ?? '',
      ),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          onDateSelected(picked);
        }
      },
    );
  }

  Widget _buildSummaryCard(
    String title,
    double value,
    Color color,
    IconData icon,
  ) {
    return SizedBox(
      width: 200, // Fixed width for responsiveness
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: color, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 40),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
  '${context.read<AppProvider>().currencySymbol} ${value.toStringAsFixed(2)}',
  style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold),
),
            ],
          ),
        ),
      ),
    );
  }
}
// lib/features/dashboard/screens/dashboard_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/features/expenses/screens/expenses_screen.dart';
import 'package:ss_bill_management/features/inventory/screens/inventory_screen.dart';
import 'package:ss_bill_management/features/sales/screens/sales_screen.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:rxdart/rxdart.dart';

enum DateFilter { today, yesterday, custom }

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateFilter _filter = DateFilter.today;
  DateTime? _startDate;
  DateTime? _endDate;

  // Helper: Convert dynamic date to Timestamp range
  ({Timestamp start, Timestamp end}) _getDateRange() {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final yesterdayEnd = todayEnd.subtract(const Duration(days: 1));

    switch (_filter) {
      case DateFilter.today:
        return (start: Timestamp.fromDate(todayStart), end: Timestamp.fromDate(todayEnd));
      case DateFilter.yesterday:
        return (start: Timestamp.fromDate(yesterdayStart), end: Timestamp.fromDate(yesterdayEnd));
      case DateFilter.custom:
        if (_startDate == null || _endDate == null) {
          return (start: Timestamp.fromDate(todayStart), end: Timestamp.fromDate(todayEnd));
        }
        return (
          start: Timestamp.fromDate(DateTime(_startDate!.year, _startDate!.month, _startDate!.day)),
          end: Timestamp.fromDate(DateTime(_endDate!.year, _endDate!.month, _endDate!.day, 23, 59, 59))
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = Provider.of<AppProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final currency = app.currencySymbol;
    final dateRange = _getDateRange();

    return Scaffold(
      appBar: AppBar(
        title: Text('${app.businessName} Dashboard', style: Theme.of(context).textTheme.displayMedium),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                Text(
                  '${auth.userModel?.name ?? "User"} (${auth.userRole?.toUpperCase() ?? ""})',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () => Provider.of<AuthProvider>(context, listen: false)
                      .signOut(context)
                      .then((_) => Navigator.pushReplacementNamed(context, '/login')),
                ),
              ],
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          final crossAxisCount = isMobile ? 2 : 4;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDateFilter(context, isMobile),
                const SizedBox(height: 16),

                // Main Stats
                StreamBuilder<List<QuerySnapshot>>(
                  stream: Rx.combineLatest3(
                    _salesStream(dateRange.start, dateRange.end),
                    _expensesStream(dateRange.start, dateRange.end),
                    _consumptionStream(dateRange.start, dateRange.end),
                    (a, b, c) => [a, b, c],
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      print('DASHBOARD ERROR: ${snapshot.error}');
                      Fluttertoast.showToast(msg: 'Error: ${snapshot.error}', backgroundColor: context.customColors.error);
                      return const Center(child: Text('Error loading data'));
                    }

                    final salesDocs = snapshot.data![0].docs;
                    final expensesDocs = snapshot.data![1].docs;
                    final consumptionDocs = snapshot.data![2].docs;

                    // SAFE PARSING: Handles String/Timestamp + total/totalAmount
                    final sales = salesDocs.fold<double>(0, (sum, doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final amount = data['totalAmount'] ?? data['total'] ?? 0.0;
                      return sum + (amount is num ? amount.toDouble() : 0.0);
                    });

                    final expenses = expensesDocs.fold<double>(0, (sum, doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final amount = data['amount'] ?? 0.0;
                      return sum + (amount is num ? amount.toDouble() : 0.0);
                    });

                    final cogs = consumptionDocs.fold<double>(0, (sum, doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final cost = data['cost'] ?? 0.0;
                      return sum + (cost is num ? cost.toDouble() : 0.0);
                    });

                    final grossProfit = sales - cogs;
                    final netProfit = grossProfit - expenses;
                    final netMargin = sales > 0 ? (netProfit / sales) * 100 : 0.0;

                    return Column(
                      children: [
                        GridView.count(
                          crossAxisCount: crossAxisCount,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 1.5,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          children: [
                            _statCard(context, 'Sales', '$currency${sales.toStringAsFixed(2)}', FontAwesomeIcons.dollarSign, context.customColors.success, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen()))),
                            _statCard(context, 'Expenses', '$currency${expenses.toStringAsFixed(2)}', FontAwesomeIcons.wallet, context.customColors.error, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen()))),
                            _statCard(context, 'COGS', '_', FontAwesomeIcons.boxOpen, context.customColors.warning, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen()))),
                            _statCard(context, 'Profit', '$currency${netProfit.toStringAsFixed(2)}', FontAwesomeIcons.chartLine, netProfit >= 0 ? context.customColors.success : context.customColors.error),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text('Quick Info', style: Theme.of(context).textTheme.displaySmall),
                        const SizedBox(height: 16),
                        GridView.count(
                          crossAxisCount: crossAxisCount,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 1.5,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          children: [
                            _quickCard(context, 'Gross Profit', '$currency${grossProfit.toStringAsFixed(2)}', const LinearGradient(colors: [Colors.amber, Colors.orangeAccent])),
                            _quickCard(context, 'Revenue', '$currency${sales.toStringAsFixed(2)}', const LinearGradient(colors: [Colors.blue, Colors.blueAccent])),
                            _quickCard(context, 'Net Margin', '${netMargin.toStringAsFixed(1)}%', const LinearGradient(colors: [Colors.green, Colors.greenAccent])),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text('Low Stock Alerts', style: Theme.of(context).textTheme.displaySmall),
                const SizedBox(height: 16),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('inventory').where('currentStock', isLessThan: 10).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                    if (snapshot.hasError) {
                      Fluttertoast.showToast(msg: 'Low stock error: ${snapshot.error}', backgroundColor: context.customColors.error);
                      return const SizedBox();
                    }
                    final items = snapshot.data!.docs;
                    if (items.isEmpty) {
                      return _infoCard(context, 'No low stock items', Colors.green);
                    }
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: context.customColors.error, width: 2)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(children: [Icon(FontAwesomeIcons.triangleExclamation, color: context.customColors.error), const SizedBox(width: 8), Text('Low Stock', style: Theme.of(context).textTheme.displaySmall)]),
                            const SizedBox(height: 8),
                            ...items.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              return ListTile(
                                title: Text(data['name'], style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                                subtitle: Text('Stock: ${data['currentStock']} ${data['unit']}', style: TextStyle(color: context.customColors.error)),
                                trailing: Icon(FontAwesomeIcons.box, color: context.customColors.error),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // SUPPORTS String OR Timestamp date
  Stream<QuerySnapshot> _salesStream(Timestamp start, Timestamp end) {
    return FirebaseFirestore.instance.collection('sales').snapshots().map((snapshot) {
      final docs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final date = data['date'];
        if (date == null) return false;
        Timestamp ts;
        if (date is String) {
          ts = Timestamp.fromDate(DateTime.parse(date));
        } else if (date is Timestamp) {
          ts = date;
        } else {
          return false;
        }
        return ts.compareTo(start) >= 0 && ts.compareTo(end) <= 0;
      }).toList();
      return _FakeQuerySnapshot(docs);
    });
  }

  Stream<QuerySnapshot> _expensesStream(Timestamp start, Timestamp end) {
    return FirebaseFirestore.instance.collection('expenses').snapshots().map((snapshot) {
      final docs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final date = data['date'];
        if (date == null) return false;
        Timestamp ts;
        if (date is String) {
          ts = Timestamp.fromDate(DateTime.parse(date));
        } else if (date is Timestamp) {
          ts = date;
        } else {
          return false;
        }
        return ts.compareTo(start) >= 0 && ts.compareTo(end) <= 0;
      }).toList();
      return _FakeQuerySnapshot(docs);
    });
  }

  Stream<QuerySnapshot> _consumptionStream(Timestamp start, Timestamp end) {
    return FirebaseFirestore.instance.collection('consumption').snapshots().map((snapshot) {
      final docs = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final date = data['date'];
        if (date == null) return false;
        Timestamp ts;
        if (date is String) {
          ts = Timestamp.fromDate(DateTime.parse(date));
        } else if (date is Timestamp) {
          ts = date;
        } else {
          return false;
        }
        return ts.compareTo(start) >= 0 && ts.compareTo(end) <= 0;
      }).toList();
      return _FakeQuerySnapshot(docs);
    });
  }

  // Improved, responsive, and modern UI for the Date Filter
Widget _buildDateFilter(BuildContext context, bool isMobile) {
  final theme = Theme.of(context);
  final textTheme = theme.textTheme;

  return Card(
    elevation: 3,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter by Date',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),

          // Responsive chips row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            children: [
              _filterChip('Today', _filter == DateFilter.today,
                  () => setState(() => _filter = DateFilter.today)),
              _filterChip('Yesterday', _filter == DateFilter.yesterday,
                  () => setState(() => _filter = DateFilter.yesterday)),
              _filterChip('Custom', _filter == DateFilter.custom,
                  () => setState(() => _filter = DateFilter.custom)),
            ],
          ),

          if (_filter == DateFilter.custom) ...[
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 400;
                return isNarrow
                    ? Column(
                        children: [
                          _dateButton(context, 'Start', _startDate,
                              (d) => setState(() => _startDate = d)),
                          const SizedBox(height: 8),
                          _dateButton(context, 'End', _endDate,
                              (d) => setState(() => _endDate = d)),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: _dateButton(context, 'Start', _startDate,
                                (d) => setState(() => _startDate = d)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _dateButton(context, 'End', _endDate,
                                (d) => setState(() => _endDate = d)),
                          ),
                        ],
                      );
              },
            ),
          ],
        ],
      ),
    ),
  );
}


  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label, style: GoogleFonts.inter(fontWeight: selected ? FontWeight.bold : FontWeight.w500)),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: context.customColors.primary.withOpacity(0.2),
      backgroundColor: Colors.grey.shade100,
    );
  }

  Widget _dateButton(
  BuildContext context,
  String label,
  DateTime? date,
  Function(DateTime) onPicked,
) {
  final theme = Theme.of(context);
  final textTheme = theme.textTheme;

  return OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.4)),
      backgroundColor:
          theme.colorScheme.surfaceContainerHighest.withOpacity(0.05),
    ),
    icon: const Icon(Icons.calendar_today_rounded, size: 18),
    label: Flexible(
      child: Text(
        date == null
            ? label
            : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
        style: textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
          color: theme.colorScheme.onSurface,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    ),
    onPressed: () async {
      final picked = await showDatePicker(
        context: context,
        initialDate: date ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        builder: (context, child) {
          // Makes date picker look nice in dark/light mode
          return Theme(
            data: theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                primary: theme.colorScheme.primary,
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) onPicked(picked);
    },
  );
}


  Widget _buildDatePicker(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Select Date Range', style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _dateButton(context, 'Start Date', _startDate, (d) => setState(() => _startDate = d))),
                  const SizedBox(width: 8),
                  Expanded(child: _dateButton(context, 'End Date', _endDate, (d) => setState(() => _endDate = d))),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _startDate != null && _endDate != null ? () => setState(() {}) : null,
                child: const Text('Apply Filter'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(
  BuildContext context,
  String title,
  String value,
  IconData icon,
  Color color, [
  VoidCallback? onTap,
]) {
  final theme = Theme.of(context);

  return _cardWrapper(
    onTap: onTap,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 150;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.all(isCompact ? 8 : 16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: isCompact ? 24 : 32),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 16 : 20,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

Widget _quickCard(
  BuildContext context,
  String title,
  String value,
  LinearGradient gradient,
) {
  return _cardWrapper(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 150;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.all(isCompact ? 8 : 16),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: gradient.colors.first.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: isCompact ? 14 : 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.9),
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: GoogleFonts.inter(
                        fontSize: isCompact ? 18 : 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}


  Widget _infoCard(BuildContext context, String text, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: GoogleFonts.inter(color: color, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _cardWrapper({required Widget child, VoidCallback? onTap}) {
    return Card(
      elevation: 4,
      child: onTap != null
          ? InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: child)
          : child,
    );
  }
}

// Fake QuerySnapshot to work with Rx.combineLatest3
class _FakeQuerySnapshot implements QuerySnapshot {
  final List<QueryDocumentSnapshot> _docs;
  _FakeQuerySnapshot(this._docs);
  @override List<QueryDocumentSnapshot> get docs => _docs;
  @override SnapshotMetadata get metadata => throw UnimplementedError();
  @override List<DocumentChange> get docChanges => throw UnimplementedError();
  @override int get size => _docs.length;
}
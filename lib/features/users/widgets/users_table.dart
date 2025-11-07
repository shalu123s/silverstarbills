// lib/features/users/widgets/users_table.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/theme.dart';

class UsersTable extends StatelessWidget {
  final Function(Map<String, dynamic>) onEdit;
  final Function(String) onDelete;

  const UsersTable({
    super.key,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isAdmin = authProvider.hasAccess(['admin']);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          Fluttertoast.showToast(
            msg: 'Error loading users: ${snapshot.error}',
            backgroundColor: context.customColors.error,
            textColor: Colors.white,
          );
          return const Center(child: Text('Error loading users'));
        }

        final users = snapshot.data!.docs;
        if (users.isEmpty) {
          return Center(
            child: Text(
              'No users available',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  columnSpacing: 12,
                  headingRowColor: WidgetStateProperty.all(Colors.orange.shade50),
                  columns: const [
                    DataColumn(label: Text('Name', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataColumn(label: Text('Email')),
                    DataColumn(label: Text('Role')),
                    DataColumn(label: Text('Created At')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: users.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final isCurrentUser = doc.id == authProvider.user?.uid;
                    final createdAt = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

                    return DataRow(
                      cells: [
                        DataCell(Text(data['name'] ?? 'Unknown')),
                        DataCell(Text(data['email'] ?? 'N/A')),
                        DataCell(Text(data['role'] ?? 'user')),
                        DataCell(Text(DateFormat('dd/MM/yyyy HH:mm').format(createdAt))),
                        DataCell(Row(
                          children: [
                            if (isAdmin && !isCurrentUser)
                              IconButton(
                                icon: Icon(Icons.edit, color: context.customColors.info),
                                onPressed: () => onEdit({...data, 'id': doc.id}),
                              ),
                            if (isAdmin && !isCurrentUser)
                              IconButton(
                                icon: Icon(Icons.delete, color: context.customColors.error),
                                onPressed: () => onDelete(doc.id),
                              ),
                          ],
                        )),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
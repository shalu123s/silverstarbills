// lib/features/users/screens/users_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/theme.dart';
import 'package:intl/intl.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  void _showUserDialog(BuildContext context, {Map<String, dynamic>? user}) {
    showDialog(
      context: context,
      builder: (context) => UserDialog(user: user),
    );
  }

  Future<void> _deleteUser(BuildContext context, String userId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (!authProvider.hasAccess(['admin'])) {
      Fluttertoast.showToast(
        msg: 'Access denied: Only admin can delete users',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this user?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: context.customColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).delete();
        Fluttertoast.showToast(
          msg: 'User deleted successfully',
          backgroundColor: context.customColors.success,
          textColor: Colors.white,
        );
      } catch (e) {
        Fluttertoast.showToast(
          msg: 'Error deleting user: $e',
          backgroundColor: context.customColors.error,
          textColor: Colors.white,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${appProvider.businessName} Users',
          style: Theme.of(context).textTheme.displayMedium,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.signOut(context);
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'User Management',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                if (authProvider.hasAccess(['admin']))
                  ElevatedButton(
                    onPressed: () => _showUserDialog(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFea580c),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    child: Text(
                      'Add User',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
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
                              final createdAt = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

                              return DataRow(
                                cells: [
                                  DataCell(Text(data['name'] ?? 'Unknown')),
                                  DataCell(Text(data['email'] ?? 'N/A')),
                                  DataCell(Text(data['role'] ?? 'user')),
                                  DataCell(Text(DateFormat('dd/MM/yyyy HH:mm').format(createdAt))),
                                  DataCell(Row(
                                    children: [
                                      if (authProvider.hasAccess(['admin']))
                                        IconButton(
                                          icon: Icon(Icons.edit, color: context.customColors.info),
                                          onPressed: () => _showUserDialog(context, user: {...data, 'id': doc.id}),
                                        ),
                                      if (authProvider.hasAccess(['admin']))
                                        IconButton(
                                          icon: Icon(Icons.delete, color: context.customColors.error),
                                          onPressed: () => _deleteUser(context, doc.id),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// UserDialog remains unchanged — perfect!
class UserDialog extends StatefulWidget {
  final Map<String, dynamic>? user;
  const UserDialog({super.key, this.user});
  @override
  _UserDialogState createState() => _UserDialogState();
}

class _UserDialogState extends State<UserDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String _role = 'user';
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    if (widget.user != null) {
      _isEditing = true;
      _nameController.text = widget.user!['name'] ?? '';
      _emailController.text = widget.user!['email'] ?? '';
      _role = widget.user!['role'] ?? 'user';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _saveUser(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    final userId = widget.user?['id'] ?? FirebaseFirestore.instance.collection('users').doc().id;
    final userData = {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim().toLowerCase(),
      'role': _role,
      'createdAt': _isEditing ? widget.user!['createdAt'] : FieldValue.serverTimestamp(),
    };

    if (!_isEditing) {
      userData['password'] = _passwordController.text;
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).set(userData, SetOptions(merge: _isEditing));
      Fluttertoast.showToast(
        msg: _isEditing ? 'User updated successfully' : 'User added successfully',
        backgroundColor: context.customColors.success,
        textColor: Colors.white,
      );
      Navigator.pop(context);
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Error saving user: $e',
        backgroundColor: context.customColors.error,
        textColor: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit User' : 'Add User'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (value) => value!.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value!.isEmpty) return 'Email is required';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) return 'Invalid email format';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (!_isEditing)
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Password'),
                  obscureText: true,
                  validator: (value) => value!.isEmpty || value.length < 6 ? 'Password must be at least 6 characters' : null,
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: ['user', 'manager', 'admin'].map((role) {
                  return DropdownMenuItem<String>(value: role, child: Text(role));
                }).toList(),
                onChanged: (value) => setState(() => _role = value!),
                validator: (value) => value == null ? 'Role is required' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => _saveUser(context), child: const Text('Save')),
      ],
    );
  }
}
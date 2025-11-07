import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/theme.dart';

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

  // Save user to Firestore
  Future<void> _saveUser(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    Provider.of<AuthProvider>(context, listen: false);
    final userId = widget.user?['id'] ?? FirebaseFirestore.instance.collection('users').doc().id;
    final userData = {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim().toLowerCase(),
      'role': _role,
      'createdAt': _isEditing ? widget.user!['createdAt'] : FieldValue.serverTimestamp(),
    };

    if (!_isEditing) {
      userData['password'] = _passwordController.text; // Handle password hashing in auth provider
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
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value))
                    return 'Invalid email format';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (!_isEditing)
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(labelText: 'Password'),
                  obscureText: true,
                  validator: (value) => value!.isEmpty || value.length < 6
                      ? 'Password must be at least 6 characters'
                      : null,
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: ['user', 'manager', 'admin'].map((role) {
                  return DropdownMenuItem<String>(
                    value: role,
                    child: Text(role),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _role = value!),
                validator: (value) => value == null ? 'Role is required' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => _saveUser(context),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
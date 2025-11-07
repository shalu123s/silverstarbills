// lib/features/users/widgets/permissions_card.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/theme.dart';

class PermissionsCard extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const PermissionsCard({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  State<PermissionsCard> createState() => _PermissionsCardState();
}

class _PermissionsCardState extends State<PermissionsCard> {
  late List<String> userPermissions;

  @override
  void initState() {
    super.initState();
    userPermissions =
        List<String>.from(widget.userData['permissions'] ?? ['view']);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // ---- ROLE FROM FIRESTORE (not from Firebase User) ----
    final currentUserRole = widget.userData['role']?.toString() ?? 'user';
    final isAdmin = currentUserRole == 'admin';


    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ----- Header -----
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Permissions for ${widget.userData['name'] ?? 'Unknown User'}',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFf97316),
                  ),
                ),
                if (isAdmin && widget.userId != authProvider.user!.uid)
                  IconButton(
                    icon: Icon(Icons.edit, color: Color(0xFF3b82f6)),
                    onPressed: _showPermissionsDialog,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // ----- Chips -----
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildPermissionChip('View', userPermissions.contains('view'), false),
                _buildPermissionChip('Create', userPermissions.contains('create'), isAdmin),
                _buildPermissionChip('Edit', userPermissions.contains('edit'), isAdmin),
                _buildPermissionChip('Delete', userPermissions.contains('delete'), isAdmin),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------------------------------------------------
  // CHIP
  // -----------------------------------------------------------------
  Widget _buildPermissionChip(String label, bool isSelected, bool isEditable) {

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: isEditable
          ? (selected) {
              setState(() {
                final lower = label.toLowerCase();
                if (selected) {
                  if (!userPermissions.contains(lower)) {
                    userPermissions.add(lower);
                  }
                } else {
                  userPermissions.remove(lower);
                }
              });
            }
          : null,
      selectedColor:  Color(0xFF22c55e).withOpacity(0.3),
      disabledColor: Color(0xFF9ca3af),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Color(0xFFe5e7eb)),
      ),
    );
  }

  // -----------------------------------------------------------------
  // DIALOG
  // -----------------------------------------------------------------
  void _showPermissionsDialog() {
    final available = ['view', 'create', 'edit', 'delete'];
    final updated = List<String>.from(userPermissions);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Permissions'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: available.map((p) {
              return CheckboxListTile(
                title: Text(p),
                value: updated.contains(p),
                onChanged: (v) {
                  setState(() {
                    if (v!) {
                      if (!updated.contains(p)) updated.add(p);
                    } else {
                      updated.remove(p);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(widget.userId)
                    .update({'permissions': updated});

                setState(() => userPermissions = updated);

                if (mounted) {
                  Fluttertoast.showToast(
                    msg: 'Permissions updated',
                    backgroundColor: Color(0xFF22c55e),
                    textColor: Colors.white,
                  );
                  Navigator.pop(context);
                }
              } catch (e) {
                Fluttertoast.showToast(
                  msg: 'Error: $e',
                  backgroundColor: Color(0xFFef4444),
                  textColor: Colors.white,
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
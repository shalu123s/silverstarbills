// lib/core/guards/auth_guard.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/features/auth/screens/login_screen.dart';
import 'package:ss_bill_management/features/dashboard/screens/dashboard_screen.dart';
import 'package:ss_bill_management/features/sales/screens/sales_screen.dart';

class AuthGuard extends StatelessWidget {
  final Widget child;
  const AuthGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return FutureBuilder<bool>(
      future: authProvider.isSessionValid(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.data == true && authProvider.user != null) {
          final role = authProvider.userRole;
          if (role == 'admin' || role == 'manager') {
            return const DashboardScreen();
          } else {
            return const SalesScreen();
          }
        }

        return const LoginScreen();
      },
    );
  }
}
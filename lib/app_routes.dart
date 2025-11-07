import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/features/auth/screens/login_screen.dart';
import 'package:ss_bill_management/features/dashboard/screens/dashboard_screen.dart';
import 'package:ss_bill_management/features/sales/screens/sales_screen.dart';
import 'package:ss_bill_management/features/expenses/screens/expenses_screen.dart';
import 'package:ss_bill_management/features/inventory/screens/inventory_screen.dart';
import 'package:ss_bill_management/features/consumption/screens/consumption_screen.dart';
import 'package:ss_bill_management/features/reports/screens/reports_screen.dart';
import 'package:ss_bill_management/features/users/screens/users_screen.dart';
import 'package:fluttertoast/fluttertoast.dart';

// Define all app routes and role-based access control
class AppRoutes {
  // Map of routes to their respective screens
  static final Map<String, WidgetBuilder> routes = {
    '/login': (context) => const LoginScreen(),
    '/dashboard': (context) => const AuthGuard(
          allowedRoles: ['admin', 'manager'],
          child: DashboardScreen(),
        ),
    '/sales': (context) => const AuthGuard(
          allowedRoles: ['admin', 'manager', 'staff'],
          child: SalesScreen(),
        ),
    '/expenses': (context) => const AuthGuard(
          allowedRoles: ['admin', 'manager', 'staff'],
          child: ExpensesScreen(),
        ),
    '/inventory': (context) => const AuthGuard(
          allowedRoles: ['admin', 'manager', 'staff'],
          child: InventoryScreen(),
        ),
    '/consumption': (context) => const AuthGuard(
          allowedRoles: ['admin', 'manager', 'staff'],
          child: ConsumptionScreen(),
        ),
    '/reports': (context) => const AuthGuard(
          allowedRoles: ['admin', 'manager'],
          child: ReportsScreen(),
        ),
    '/users': (context) => const AuthGuard(
          allowedRoles: ['admin'],
          child: UsersScreen(),
        ),
  };
}

// Widget to enforce role-based access control
class AuthGuard extends StatelessWidget {
  final List<String> allowedRoles;
  final Widget child;

  const AuthGuard({
    super.key,
    required this.allowedRoles,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // Access AuthProvider to check user authentication and role
    final authProvider = Provider.of<AuthProvider>(context);

    // Check if user is authenticated and session is valid
    return FutureBuilder<bool>(
      future: authProvider.isSessionValid(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If user is not logged in or session is invalid, redirect to login
        if (!snapshot.hasData || !snapshot.data! || authProvider.user == null) {
          Fluttertoast.showToast(
            msg: 'Please log in to access this page',
            backgroundColor: Colors.red,
            textColor: Colors.white,
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacementNamed(context, '/login');
          });
          return const SizedBox.shrink();
        }

        // Check if user has the required role
        if (!authProvider.hasAccess(allowedRoles)) {
          Fluttertoast.showToast(
            msg: 'Access denied: Insufficient permissions',
            backgroundColor: Colors.red,
            textColor: Colors.white,
          );
          return const AccessDeniedScreen();
        }

        // User is authenticated and has permission, show the requested screen
        return child;
      },
    );
  }
}

// Simple screen to display when access is denied
class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Denied'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'You do not have permission to access this page.',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Go to Login'),
            ),
          ],
        ),
      ),
    );
  }
}
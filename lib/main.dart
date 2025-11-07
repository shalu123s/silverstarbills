// lib/main.dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ss_bill_management/core/providers/auth_provider.dart';
import 'package:ss_bill_management/core/providers/app_provider.dart';
import 'package:ss_bill_management/core/services/firestore_service.dart';
import 'package:ss_bill_management/core/services/storage_service.dart';
import 'package:ss_bill_management/features/auth/screens/login_screen.dart';
import 'package:ss_bill_management/features/dashboard/screens/dashboard_screen.dart';
import 'package:ss_bill_management/features/sales/screens/sales_screen.dart';
import 'package:ss_bill_management/theme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(prefs)),
        ChangeNotifierProvider(create: (_) => AppProvider()),
        Provider(create: (_) => FirestoreService()), // 👈 added this
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: appTheme,
      debugShowCheckedModeBanner: false,
      home: const _AuthWrapper(), // One-line routing
    );
  }
}

// AUTH WRAPPER WITH REAL-TIME LISTENER
class _AuthWrapper extends StatelessWidget {
  const _AuthWrapper();

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return StreamBuilder(
      stream: authProvider.userStream, // Real-time user data
      builder: (context, snapshot) {
        // LOADING
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // LOGGED IN
        if (snapshot.hasData && snapshot.data != null) {
          final role = snapshot.data!.role;
          if (role == 'admin' || role == 'manager') {
            return const DashboardScreen();
          } else {
            return const SalesScreen();
          }
        }

        // NOT LOGGED IN
        return const LoginScreen();
      },
    );
  }
}
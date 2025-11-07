// lib/core/providers/auth_provider.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ss_bill_management/core/models/user_model.dart';
import 'package:ss_bill_management/core/services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SharedPreferences _prefs;
  final AuthService _authService = AuthService();

  User? _user;
  UserModel? _userModel;
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;

  // Getters
  User? get user => _user;
  UserModel? get userModel => _userModel;
  String? get userRole => _userModel?.role;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;

  AuthProvider(this._prefs) {
    _auth.authStateChanges().listen((User? firebaseUser) async {
      _user = firebaseUser;
      if (firebaseUser != null) {
        await _fetchUserData(firebaseUser.uid);
        _isAuthenticated = true;
        _errorMessage = null;
      } else {
        _isAuthenticated = false;
        _userModel = null;
      }
      notifyListeners();
    });

    _checkSession();
  }

  // In AuthProvider class
Stream<UserModel?> get userStream {
  return FirebaseAuth.instance.authStateChanges().asyncMap((firebaseUser) async {
    if (firebaseUser == null) return null;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .get();
    return doc.exists ? UserModel.fromJson(doc.data()!) : null;
  });
}

  // 7-day session
  Future<bool> isSessionValid() async {
    if (_user == null) return false;
    final loginTime = _prefs.getInt('loginTime');
    if (loginTime == null) return false;
    final daysSinceLogin = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(loginTime))
        .inDays;
    return daysSinceLogin < 7;
  }

  // SIGN IN + AUTO-CREATE EVERYTHING
  Future<bool> signIn(String email, String password, BuildContext context) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.signIn(email, password, context);
      if (user != null) {
        await _prefs.setInt('loginTime', DateTime.now().millisecondsSinceEpoch);
        await _fetchUserData(user.id);

        // AUTO-CREATE ADMIN + COLLECTIONS IF FIRST TIME
        if (email == 'admin@silverstar.com' && _userModel == null) {
          await _createDefaultData(user.id);
          await _fetchUserData(user.id); // Refresh
        }

        _isAuthenticated = true;
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Login failed: ${e.toString()}';
      _isAuthenticated = false;
      print(e.toString());
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // SIGN OUT
  Future<void> signOut(BuildContext context) async {
    try {
      await _authService.signOut(context);
      await _prefs.remove('loginTime');
      _user = null;
      _userModel = null;
      _isAuthenticated = false;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Logout failed: ${e.toString()}';
      notifyListeners();
    }
  }

  // FETCH USER FROM FIRESTORE
  Future<void> _fetchUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _userModel = UserModel.fromJson(doc.data() as Map<String, dynamic>);
      } else {
        _userModel = null;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching user: $e';
      notifyListeners();
    }
  }

  // AUTO-CREATE ADMIN + ALL COLLECTIONS
  Future<void> _createDefaultData(String uid) async {
    final batch = _firestore.batch();

    // 1. Admin User
    final userRef = _firestore.collection('users').doc(uid);
    batch.set(userRef, {
      'id': uid,
      'name': 'Admin',
      'email': 'admin@silverstar.com',
      'role': 'admin',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 2. Sample Sale
    final saleRef = _firestore.collection('sales').doc();
    batch.set(saleRef, {
      'date': Timestamp.now(),
      'categories': [
        {'name': 'Biscuits', 'amount': 150.0, 'quantity': 3}
      ],
      'totalAmount': 150.0,
      'totalQuantity': 3,
      'createdBy': uid,
      'notes': 'Welcome sale!',
    });

    // 3. Sample Inventory
    final invRef = _firestore.collection('inventory').doc();
    batch.set(invRef, {
      'name': 'Parle-G',
      'stock': 50,
      'unit': 'packets',
      'lowStockThreshold': 10,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 4. Sample Expense
    final expRef = _firestore.collection('expenses').doc();
    batch.set(expRef, {
      'date': Timestamp.now(),
      'amount': 50.0,
      'category': 'Utilities',
      'description': 'Electricity bill',
      'createdBy': uid,
    });

    await batch.commit();
  }

  // SESSION CHECK
  Future<void> _checkSession() async {
    if (_user != null && !await isSessionValid()) {
      await signOut(BuildContext as BuildContext); // Silent logout
    }
  }

  // REAL-TIME USER STREAM
  Stream<UserModel?> getUserStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map(
          (doc) => doc.exists ? UserModel.fromJson(doc.data() as Map<String, dynamic>) : null,
        );
  }

  // ROLE CHECK
  bool hasAccess(List<String> allowedRoles) {
    return _userModel != null && allowedRoles.contains(_userModel!.role);
  }
}
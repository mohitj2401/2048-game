import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider with ChangeNotifier {
  User? _user;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get user => _user;
  bool get isAuthenticated => _user != null;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      _isLoading = false;
      notifyListeners();
      if (user != null) {
        _checkSessionExpiration();
      }
    });
  }

  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      await _updateSession();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signUp(String email, String password, String name) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await userCredential.user?.updateDisplayName(name);
      await _user?.reload();
      _user = _auth.currentUser;

      await _updateSession();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signInAnonymously() async {
    try {
      await _auth.signInAnonymously();
      await _updateSession();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_active');
  }

  Future<void> _updateSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_active', DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> _checkSessionExpiration() async {
    final prefs = await SharedPreferences.getInstance();
    final lastActive = prefs.getInt('last_active');
    if (lastActive != null) {
      final diff = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(lastActive),
      );
      // Expire after 24 hours
      if (diff.inHours >= 24) {
        await signOut();
      } else {
        await _updateSession();
      }
    } else {
      // First time login or no session data, update session
      await _updateSession();
    }
  }

  Future<void> checkSession() async {
    if (_user != null) {
      await _checkSessionExpiration();
    }
  }
}

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:chat_project/models/user.dart';
import 'package:chat_project/services/auth_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthService? authService})
      : _authService = authService ?? AuthService();

  final AuthService _authService;

  StreamSubscription<AppUser?>? _sub;
  AppUser? _currentUser;
  bool _isLoading = false;
  bool _initialized = false;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isInitialized => _initialized;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  void init() {
    _sub ??= _authService.authStateChanges.listen((user) {
      _currentUser = user;
      _initialized = true;
      notifyListeners();
    });
  }

  /// Raw auth-state stream for other controllers that need the user id.
  Stream<AppUser?> get authStateChangesForChat => _authService.authStateChanges;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) =>
      _run(() => _authService.signIn(email: email, password: password));

  Future<bool> signup({
    required String email,
    required String password,
    String? displayName,
  }) =>
      _run(() => _authService.signUp(
            email: email,
            password: password,
            displayName: displayName,
          ));

  Future<void> logout() async {
    await _authService.signOut();
  }

  /// Re-reads the Firebase user (e.g. after a profile update) and notifies.
  Future<void> refreshUser() async {
    _currentUser = await _authService.reloadUser();
    notifyListeners();
  }

  Future<bool> _run(Future<AppUser> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _friendlyError(e);
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

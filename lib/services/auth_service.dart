import 'package:firebase_auth/firebase_auth.dart';
import 'package:chat_project/models/user.dart';

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<AppUser?> get authStateChanges =>
      _auth.authStateChanges().map((u) => u == null ? null : AppUser.fromFirebaseUser(u));

  AppUser? get currentUser {
    final u = _auth.currentUser;
    return u == null ? null : AppUser.fromFirebaseUser(u);
  }

  Future<AppUser> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'unknown', message: 'Sign up failed');
    }
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      await user.updateDisplayName(name);
      await user.reload();
    }
    final refreshed = _auth.currentUser;
    return AppUser.fromFirebaseUser(refreshed ?? user);
  }

  Future<AppUser> signIn({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'unknown', message: 'Sign in failed');
    }
    return AppUser.fromFirebaseUser(user);
  }

  Future<void> signOut() => _auth.signOut();

  /// Reloads the Firebase user and returns the refreshed [AppUser],
  /// or null if signed out.
  Future<AppUser?> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    await user.reload();
    final refreshed = _auth.currentUser;
    return refreshed == null ? null : AppUser.fromFirebaseUser(refreshed);
  }
}

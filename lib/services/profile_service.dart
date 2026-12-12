import 'package:firebase_auth/firebase_auth.dart';

/// Handles profile updates. Display name goes through Firebase Auth;
/// email changes go through [User.verifyBeforeUpdateEmail] which sends a
/// confirmation link to the new address.
class ProfileService {
  ProfileService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.updateDisplayName(name.trim().isEmpty ? null : name.trim());
    await user.reload();
  }

  /// Sends a verification email to [email]; the address is only updated
  /// after the user confirms via the link. May throw
  /// [FirebaseAuthException] with code 'requires-recent-login'.
  Future<void> updateEmail(String email) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.verifyBeforeUpdateEmail(email.trim());
    await user.reload();
  }

  /// Changes the account password. May throw
  /// [FirebaseAuthException] with code 'requires-recent-login'.
  Future<void> updatePassword(String newPassword) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.updatePassword(newPassword);
  }

  /// Deletes the Firebase Auth account. May throw
  /// [FirebaseAuthException] with code 'requires-recent-login'.
  /// Note: chat data in Firestore is not removed by this call.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.delete();
  }
}

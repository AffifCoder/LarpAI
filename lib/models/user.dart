import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

class AppUser {
  const AppUser({required this.id, this.email, this.displayName});

  final String id;
  final String? email;
  final String? displayName;

  factory AppUser.fromFirebaseUser(fb.User user) {
    return AppUser(
      id: user.uid,
      email: user.email,
      displayName: user.displayName ?? user.email?.split('@').first,
    );
  }

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return AppUser(
      id: doc.id,
      email: data['email'] as String?,
      displayName: data['displayName'] as String?,
    );
  }
}

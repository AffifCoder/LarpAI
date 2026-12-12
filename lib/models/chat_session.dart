import 'package:cloud_firestore/cloud_firestore.dart';

class ChatSession {
  const ChatSession({
    required this.id,
    required this.userId,
    required this.title,
    this.createdAt,
    this.updatedAt,
    this.isDeleted = false,
    this.isPinned = false,
    this.deletedAt,
    this.expireAt,
  });

  final String id;
  final String userId;
  final String title;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isDeleted;
  final bool isPinned;
  final DateTime? deletedAt;
  final DateTime? expireAt;

  /// Days remaining before Firestore TTL permanently deletes this chat.
  int? get daysRemaining {
    final expiry = expireAt;
    if (expiry == null) return null;
    final diff = expiry.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  factory ChatSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ChatSession(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? 'New chat',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      isDeleted: data['isDeleted'] as bool? ?? false,
      isPinned: data['isPinned'] as bool? ?? false,
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
      expireAt: (data['expireAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'isDeleted': isDeleted,
      'isPinned': isPinned,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'expireAt': expireAt != null ? Timestamp.fromDate(expireAt!) : null,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}

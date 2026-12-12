import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:chat_project/models/chat_message.dart';
import 'package:chat_project/models/chat_session.dart';

const _kChats = 'chats';
const _kMessages = 'messages';
const _kDeletedRetention = Duration(days: 30);

class ChatRepository {
  ChatRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  final _uuid = const Uuid();

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection(_kChats);
  CollectionReference<Map<String, dynamic>> get _messages =>
      _db.collection(_kMessages);

  // ---------- Queries ----------

  // Queries sort in memory to avoid requiring composite Firestore indexes.

  Stream<List<ChatSession>> watchActiveChats(String userId) {
    return _chats
        .where('userId', isEqualTo: userId)
        .where('isDeleted', isEqualTo: false)
        .snapshots()
        .map((snap) {
          final chats = snap.docs.map(ChatSession.fromFirestore).toList()
            ..sort((a, b) {
              if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
              return (b.updatedAt ?? DateTime(0))
                  .compareTo(a.updatedAt ?? DateTime(0));
            });
          return chats;
        });
  }

  Stream<List<ChatSession>> watchDeletedChats(String userId) {
    return _chats
        .where('userId', isEqualTo: userId)
        .where('isDeleted', isEqualTo: true)
        .snapshots()
        .map((snap) {
          final chats = snap.docs.map(ChatSession.fromFirestore).toList()
            ..sort((a, b) => (b.deletedAt ?? DateTime(0))
                .compareTo(a.deletedAt ?? DateTime(0)));
          return chats;
        });
  }

  Stream<List<ChatMessage>> watchMessages(String chatId, String userId) {
    return _messages
        .where('chatId', isEqualTo: chatId)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
          final messages = snap.docs.map(ChatMessage.fromFirestore).toList()
            ..sort((a, b) => (a.createdAt ?? DateTime(0))
                .compareTo(b.createdAt ?? DateTime(0)));
          return messages;
        });
  }

  // ---------- Chat CRUD ----------

  Future<ChatSession> createChat({required String userId, String? title}) async {
    final now = DateTime.now();
    final chat = ChatSession(
      id: _uuid.v4(),
      userId: userId,
      title: title ?? 'New chat',
      createdAt: now,
      updatedAt: now,
    );
    await _chats.doc(chat.id).set(chat.toFirestore());
    return chat;
  }

  Future<void> updateChatTitle(String chatId, String title) async {
    await _chats.doc(chatId).update({
      'title': title,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> touchChat(String chatId) async {
    await _chats.doc(chatId).update({
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setPinned(String chatId, bool pinned) async {
    await _chats.doc(chatId).update({'isPinned': pinned});
  }

  /// Permanently deletes a chat and all of its messages. Used by the
  /// "Delete forever" action in Recently Deleted (Firestore TTL handles
  /// automatic expiry separately).
  Future<void> permanentDeleteChat(String chatId, String userId) async {
    final batch = _db.batch();
    batch.delete(_chats.doc(chatId));
    final messages = await _messagesForChat(chatId, userId).get();
    for (final doc in messages.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> softDeleteChat(String chatId, String userId) async {
    final now = DateTime.now();
    final expireAt = now.add(_kDeletedRetention);
    final batch = _db.batch();
    batch.update(_chats.doc(chatId), {
      'isDeleted': true,
      'deletedAt': Timestamp.fromDate(now),
      'expireAt': Timestamp.fromDate(expireAt),
    });
    // Stamp the same expiry on messages so Firestore TTL removes them too.
    final messages = await _messagesForChat(chatId, userId).get();
    for (final doc in messages.docs) {
      batch.update(doc.reference, {'expireAt': Timestamp.fromDate(expireAt)});
    }
    await batch.commit();
  }

  Future<void> restoreChat(String chatId, String userId) async {
    final batch = _db.batch();
    batch.update(_chats.doc(chatId), {
      'isDeleted': false,
      'deletedAt': FieldValue.delete(),
      'expireAt': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final messages = await _messagesForChat(chatId, userId).get();
    for (final doc in messages.docs) {
      batch.update(doc.reference, {'expireAt': FieldValue.delete()});
    }
    await batch.commit();
  }

  /// Case-insensitive substring search over the user's message texts.
  /// Firestore can't do `contains` queries, so this scans the user's
  /// messages client-side and caps results. Fine for personal-scale data.
  Future<List<ChatMessage>> searchMessages(String userId, String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final snap = await _messages.where('userId', isEqualTo: userId).get();
    final results = snap.docs
        .map(ChatMessage.fromFirestore)
        .where((m) => m.text.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(0))
          .compareTo(a.createdAt ?? DateTime(0)));
    return results.take(50).toList();
  }

  /// Deletes every chat and message belonging to [userId]. Used by the
  /// Data settings tab. Batches respect the 500-write limit.
  Future<void> deleteAllUserChats(String userId) async {
    final chatSnap = await _chats.where('userId', isEqualTo: userId).get();
    final msgSnap = await _messages.where('userId', isEqualTo: userId).get();
    final refs = <DocumentReference<Map<String, dynamic>>>[
      ...chatSnap.docs.map((d) => d.reference),
      ...msgSnap.docs.map((d) => d.reference),
    ];
    for (var i = 0; i < refs.length; i += 500) {
      final batch = _db.batch();
      for (final ref in refs.skip(i).take(500)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  Future<ChatSession?> getChat(String chatId) async {
    final doc = await _chats.doc(chatId).get();
    if (!doc.exists) return null;
    return ChatSession.fromFirestore(doc);
  }

  Query<Map<String, dynamic>> _messagesForChat(String chatId, String userId) {
    return _messages
        .where('chatId', isEqualTo: chatId)
        .where('userId', isEqualTo: userId);
  }

  // ---------- Messages ----------

  Future<ChatMessage> addMessage(ChatMessage message) async {
    final docRef = _messages.doc(message.id.isEmpty ? _uuid.v4() : message.id);
    final msg = ChatMessage(
      id: docRef.id,
      chatId: message.chatId,
      userId: message.userId,
      role: message.role,
      text: message.text,
      attachmentType: message.attachmentType,
      attachmentUrl: message.attachmentUrl,
      attachmentMimeType: message.attachmentMimeType,
      attachmentFileName: message.attachmentFileName,
      createdAt: DateTime.now(),
    );
    await docRef.set(msg.toFirestore());
    return msg;
  }
}

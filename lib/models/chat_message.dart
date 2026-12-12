import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageRole { user, assistant }

enum AttachmentType { none, image, pdf, audio }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.userId,
    required this.role,
    required this.text,
    this.attachmentType = AttachmentType.none,
    this.attachmentUrl,
    this.attachmentMimeType,
    this.attachmentFileName,
    this.attachmentData,
    this.createdAt,
  });

  final String id;
  final String chatId;
  final String userId;
  final MessageRole role;
  final String text;
  final AttachmentType attachmentType;
  final String? attachmentUrl;
  final String? attachmentMimeType;
  final String? attachmentFileName;

  /// Base64-encoded attachment bytes, used when Firebase Storage is
  /// unavailable (Spark plan) and the file is small enough to fit in a
  /// Firestore document.
  final String? attachmentData;
  final DateTime? createdAt;

  bool get hasAttachment => attachmentType != AttachmentType.none;

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ChatMessage(
      id: doc.id,
      chatId: data['chatId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      role: data['role'] == 'assistant' ? MessageRole.assistant : MessageRole.user,
      text: data['text'] as String? ?? '',
      attachmentType: AttachmentType.values.firstWhere(
        (e) => e.name == data['attachmentType'],
        orElse: () => AttachmentType.none,
      ),
      attachmentUrl: data['attachmentUrl'] as String?,
      attachmentMimeType: data['attachmentMimeType'] as String?,
      attachmentFileName: data['attachmentFileName'] as String?,
      attachmentData: data['attachmentData'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'chatId': chatId,
      'userId': userId,
      'role': role.name,
      'text': text,
      'attachmentType': attachmentType.name,
      'attachmentUrl': attachmentUrl,
      'attachmentMimeType': attachmentMimeType,
      'attachmentFileName': attachmentFileName,
      'attachmentData': attachmentData,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}

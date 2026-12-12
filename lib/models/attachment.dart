import 'package:chat_project/models/chat_message.dart';

export 'package:chat_project/models/chat_message.dart' show AttachmentType;

/// In-memory representation of a picked file before it is uploaded
/// to Firebase Storage and sent to Gemini.
class Attachment {
  const Attachment({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
    required this.type,
  });

  final List<int> bytes;
  final String fileName;
  final String mimeType;
  final AttachmentType type;

  bool get isImage => type == AttachmentType.image;
  bool get isPdf => type == AttachmentType.pdf;
  bool get isAudio => type == AttachmentType.audio;
}

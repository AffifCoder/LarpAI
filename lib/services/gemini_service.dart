import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:chat_project/models/attachment.dart';

class GeminiService {
  GeminiService({FirebaseAI? ai})
      : _ai = ai ?? FirebaseAI.googleAI(app: Firebase.app());

  final FirebaseAI _ai;

  static const _modelName = 'gemini-3.5-flash-lite';

  static const _systemInstruction =
      'You are a helpful assistant inside a chat app. '
      'Answer concisely and helpfully. If the user sends a voice note, '
      'first transcribe what they said, then respond to it.';

  Future<String> generateReply({
    required String prompt,
    Attachment? attachment,
  }) async {
    final model = _ai.generativeModel(
      model: _modelName,
      systemInstruction: Content.system(_systemInstruction),
    );

    final parts = <Part>[
      if (attachment != null)
        InlineDataPart(
          _mimeForGemini(attachment),
          Uint8List.fromList(attachment.bytes),
        ),
      TextPart(prompt),
    ];

    final response = await model.generateContent([Content.multi(parts)]);
    return response.text ?? '';
  }

  /// Map stored mime types to the subset supported by Firebase AI Logic.
  static String _mimeForGemini(Attachment attachment) {
    final mime = attachment.mimeType.toLowerCase();
    if (attachment.isAudio) {
      if (mime.contains('mp4') || mime.contains('m4a') || mime.contains('aac')) {
        return 'audio/m4a';
      }
      if (mime.contains('wav')) return 'audio/wav';
      if (mime.contains('ogg')) return 'audio/ogg';
      if (mime.contains('mpeg') || mime.contains('mp3')) return 'audio/mpeg';
      return 'audio/wav';
    }
    if (attachment.isPdf) return 'application/pdf';
    if (mime.startsWith('image/')) return mime;
    return 'application/octet-stream';
  }
}

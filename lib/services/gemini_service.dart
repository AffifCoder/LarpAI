import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:chat_project/models/attachment.dart';

class GeminiService extends ChangeNotifier {
  GeminiService({FirebaseAI? ai})
      : _ai = ai ?? FirebaseAI.googleAI(app: Firebase.app());

  final FirebaseAI _ai;

  /// Models offered in Settings. All are usable on the Spark (free) plan;
  /// availability can vary per project — the API returns a clear error
  /// if a model isn't enabled for the project.
  static const availableModels = <String>[
    'gemini-3.5-flash-lite',
    'gemini-3.5-flash',
    'gemini-2.0-flash',
    'gemini-2.0-flash-lite',
  ];

  static const defaultModel = 'gemini-3.5-flash-lite';

  String _modelName = defaultModel;

  String get modelName => _modelName;

  set modelName(String value) {
    if (_modelName == value) return;
    _modelName = value;
    notifyListeners();
  }

  /// 'gemini-3.5-flash-lite' → 'Gemini 3.5 Flash Lite'
  static String displayName(String model) {
    final parts = model.replaceFirst('gemini-', '').split('-');
    return 'Gemini ${parts.join(' ')}'
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static const _systemInstruction =
      'You are a helpful assistant inside a chat app. '
      'Answer concisely and helpfully. If the user sends a voice note, '
      'understand what they said and respond to it directly — do not '
      'repeat, transcribe, or quote what was said.';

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

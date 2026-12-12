import 'package:flutter_tts/flutter_tts.dart';

/// Shared text-to-speech service backed by flutter_tts.
///
/// A single [FlutterTts] instance is used so only one utterance plays at
/// a time. All plugin calls are guarded — some methods (e.g. `stop`) are
/// not implemented on every platform (notably web), and failures must not
/// surface as uncaught async errors.
class TtsService {
  TtsService._() {
    _tts.setCompletionHandler(() => _setSpeaking(false));
    _tts.setCancelHandler(() => _setSpeaking(false));
  }

  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();

  bool _speaking = false;
  String? _activeText;
  final List<void Function(bool speaking)> _listeners = [];

  bool get speaking => _speaking;

  /// The text currently being spoken, if any.
  String? get activeText => _activeText;

  void addListener(void Function(bool speaking) listener) =>
      _listeners.add(listener);

  void removeListener(void Function(bool speaking) listener) =>
      _listeners.remove(listener);

  void _setSpeaking(bool value) {
    if (_speaking == value) return;
    _speaking = value;
    if (!value) _activeText = null;
    for (final cb in List.of(_listeners)) {
      cb(value);
    }
  }

  /// Speaks [text], or stops playback if something is already speaking.
  Future<void> toggle(String text) async {
    if (_speaking) {
      await _stop();
      return;
    }
    try {
      await _tts.speak(text);
      _activeText = text;
      _setSpeaking(true);
    } catch (_) {
      _setSpeaking(false);
    }
  }

  Future<void> stop() => _stop();

  Future<void> _stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // `stop` is unimplemented on some platforms (e.g. web).
    }
    _setSpeaking(false);
  }
}

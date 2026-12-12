import 'package:record/record.dart';

/// Abstraction over audio capture so the voice pipeline can be swapped
/// (e.g. for Firebase AI Live API) without touching controllers/views.
abstract class VoiceRecorder {
  /// Returns true if microphone permission is granted (requesting it if needed).
  Future<bool> hasPermission();

  /// Starts recording. [outputPath] is where the encoded file will be written
  /// on platforms that record to a file; ignored where streaming is used.
  Future<void> start(String outputPath);

  /// Stops recording and returns the recorded file path, or null if nothing
  /// was captured.
  Future<String?> stop();

  /// Discards the current recording.
  Future<void> cancel();

  Future<void> dispose();
}

class RecordVoiceRecorder implements VoiceRecorder {
  RecordVoiceRecorder({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  bool _recording = false;

  /// AAC-LC in an .m4a container on all supported platforms.
  static const _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 64000,
    sampleRate: 16000,
    numChannels: 1,
  );

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String outputPath) async {
    if (_recording) return;
    if (!await _recorder.hasPermission()) {
      throw StateError('Microphone permission denied');
    }
    await _recorder.start(_config, path: outputPath);
    _recording = true;
  }

  @override
  Future<String?> stop() async {
    if (!_recording) return null;
    _recording = false;
    return _recorder.stop();
  }

  @override
  Future<void> cancel() async {
    if (!_recording) return;
    _recording = false;
    await _recorder.cancel();
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}

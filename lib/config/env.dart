import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime environment values loaded from `.env` (see `.env.example`).
/// Call [load] once in `main()` before Firebase initializes.
class Env {
  Env._();

  static Future<void> load() => dotenv.load();

  static String _get(String key) => dotenv.env[key] ?? '';

  static String get firebaseApiKey => _get('FIREBASE_API_KEY');
  static String get firebaseAppId => _get('FIREBASE_APP_ID');
  static String get firebaseMessagingSenderId =>
      _get('FIREBASE_MESSAGING_SENDER_ID');
  static String get firebaseProjectId => _get('FIREBASE_PROJECT_ID');
  static String get firebaseAuthDomain => _get('FIREBASE_AUTH_DOMAIN');
  static String get firebaseStorageBucket => _get('FIREBASE_STORAGE_BUCKET');
  static String get firebaseMeasurementId =>
      _get('FIREBASE_MEASUREMENT_ID');
}

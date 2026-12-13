import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime environment values loaded from `app.env` (see `.env.example`).
/// Call [load] once in `main()` before Firebase initializes.
class Env {
  Env._();

  // On web a missing asset falls back to index.html instead of 404ing, so a
  // wrong key "loads" HTML garbage — verify FIREBASE_API_KEY is present
  // before accepting a file.
  static Future<void> load() async {
    for (final name in const ['app.env', '.env.app', '.env']) {
      try {
        await dotenv.load(fileName: name);
        if (dotenv.env['FIREBASE_API_KEY']?.isNotEmpty ?? false) return;
      } on Object {
        continue;
      }
    }
  }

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

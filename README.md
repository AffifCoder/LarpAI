# LarpAI

AI chat app built with Flutter (MVC), Firebase Auth, Firestore, Firebase Storage,
and Gemini via **Firebase AI Logic** (`firebase_ai`). No API keys in the client.

## Features

- Email/password sign up & login (Firebase Auth)
- Persistent chat history in Firestore, per user
- Soft-delete chats into **Recently Deleted** with restore; Firestore TTL
  permanently deletes them after 30 days
- Side panel: Drawer on mobile, persistent panel on wide screens (>900dp)
- Multimodal input: text, image/PDF attachments, voice messages (record → Gemini)
- Material 3 light & dark themes

## Architecture (MVC)

```
lib/
  models/       User, ChatSession, ChatMessage, Attachment
  services/     AuthService, ChatRepository, GeminiService,
                StorageService, VoiceRecorder (interface + record impl)
  controllers/  AuthController, ChatController (ChangeNotifier + Provider)
  views/        auth/, chat/ (screens + widgets)
  utils/        file mime helpers, cross-platform bytes loader
```

No Firebase or Gemini calls happen inside widgets — everything goes through
services → controllers → views.

## Firebase setup

1. **Create a project** at https://console.firebase.google.com and add apps for
   the platforms you target (Android, iOS, Web, macOS).

2. **Enable services** in the console:
   - Authentication → Sign-in method → **Email/Password**
   - Firestore Database → create database (production mode)
   - Storage → get started
   - **Firebase AI Logic** → enable and configure a Gemini model
     (e.g. `gemini-2.5-flash`)

3. **Generate config files**:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   This writes `lib/firebase_options.dart` (currently a placeholder) and
   `android/app/google-services.json` / iOS `GoogleService-Info.plist`.

4. **Deploy security rules** (included in repo):

   ```bash
   firebase deploy --only firestore:rules,storage
   ```

   - `firestore.rules` — users can only access their own `chats`/`messages`
   - `storage.rules` — users can only access `users/{uid}/...`

5. **Enable Firestore TTL** for the 30-day deletion:
   - Firestore console → **TTL** → add policy on collection `chats`,
     field `expireAt`. Optionally add the same on `messages`.
   - The app sets `expireAt = deletedAt + 30 days` on soft delete and stamps
     the same `expireAt` on that chat's messages so TTL removes both.

## Running

```bash
flutter pub get
flutter run            # pick a device/emulator
flutter run -d chrome  # web
```

## Notes

- **Firebase Storage on Spark**: Storage requires a billing account. The app
  still works without it — attachments are sent to Gemini inline, and files
  ≤512KB are stored as base64 inside the Firestore message so they render in
  chat history. Larger files are sent to Gemini but won't have a persisted
  preview. Upgrade to Blaze to enable full Storage uploads.
- Voice recording uses the `record` package (AAC-LC `.m4a`, 16 kHz mono).
  The pipeline is isolated behind `VoiceRecorder` so it can be swapped for the
  Firebase AI Live API later.
- Attachments are uploaded to Firebase Storage and also sent inline to Gemini.
- Microphone permission is declared for Android/iOS/macOS; the browser will
  prompt for mic access on web.

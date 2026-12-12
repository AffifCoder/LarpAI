# LarpAI

AI chat app built with Flutter, Firebase Auth, Firestore, Firebase Storage,
and Gemini via **Firebase AI Logic** (`firebase_ai`). No API keys in the client.

## Features

- Email/password sign up & login (Firebase Auth)
- Persistent chat history in Firestore, per user
- Chats: rename, pin/unpin, multi-select (pin/unpin/delete), soft-delete into
  **Recently Deleted** with restore or permanent delete; Firestore TTL removes
  them permanently after 30 days
- Deleted chats can be opened read-only with a restore/delete banner
- Side panel: Drawer on mobile, persistent & closable panel on wide screens
  (>900dp) with a top bar (menu / search / new chat) when hidden
- **Search modal**: searches message content across all chats, opens the match
- **Settings modal**: General (theme buttons, AI model picker), Profile
  (name/email edit, change password, delete account), Data (export note,
  delete all chats, sign out), About
- Multimodal input: text, image/PDF attachments, voice messages (record → Gemini)
- Assistant messages: copy + read-aloud (TTS) actions
- Material 3 light & dark themes

## Architecture (MVC)

```
lib/
  models/       User, ChatSession, ChatMessage, Attachment
  services/     AuthService, ChatRepository, GeminiService,
                StorageService, ProfileService, TtsService,
                VoiceRecorder (interface + record impl)
  controllers/  AuthController, ChatController, SettingsController,
                ThemeController (ChangeNotifier + Provider)
  views/        auth/, chat/ (screens + widgets + search_modal),
                settings/ (settings_modal + tabs + setting_row)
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
   - **App Check** → register your app; for web debug use the debug provider
     (see Running)

3. **Generate config files**:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   This writes `lib/firebase_options.dart` and
   `android/app/google-services.json` / iOS `GoogleService-Info.plist`.

4. **Deploy security rules** (included in repo):

   ```bash
   firebase deploy --only firestore:rules,storage
   ```

   - `firestore.rules` — users can only access their own `chats`/`messages`.
     Message queries must constrain `userId` (rules are not filters).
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
flutter run -d chrome --web-port=7357   # web (fixed port recommended)
```

**Web / App Check:** in debug builds the app uses the App Check debug
provider. The debug token is bound to the browser origin, so always run on a
**fixed port** — a random port generates a new token each launch and Firebase
calls fail with 403. 
Register the printed token once in Security -> App Check -> Debug tokens

## Deploy (Firebase Hosting)

Live at:

- https://larpai-ccf40.web.app
- https://larpai-ccf40.firebaseapp.com

```bash
flutter build web --release
firebase deploy --only hosting
```

`firebase.json` is configured with `build/web` as the public dir and an SPA
rewrite to `index.html`. Release builds skip App Check unless
`kRecaptchaSiteKey` is set in `lib/main.dart` — for production, register a
reCAPTCHA v3 provider in Firebase App Check and set that key, or set the
relevant APIs to Unenforced in the App Check console.

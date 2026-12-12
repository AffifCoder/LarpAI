# LarpAI — project notes

## Run (web)

Always use a **fixed port** — the Firebase App Check debug token is bound to
the origin (`http://localhost:65372`), and `flutter run -d chrome` picks a
random port each launch which invalidates the token (403
`exchangeDebugToken` errors).

```bash
flutter run -d chrome --web-port=65372
```

The debug token for this origin has been registered in the Firebase project
(`larpai-ccf40`, web app `<WEB_APP_ID>`).
Do not commit the token value; manage it via
`firebase appcheck:debugtokens:*` or the Firebase Console.

## Verify

```bash
~/flutter/bin/flutter analyze
~/flutter/bin/flutter test
```

## Architecture

- Strict MVC + Provider: `lib/models`, `lib/services`, `lib/controllers`,
  `lib/views`.
- Data: `chats` collection + top-level `messages` (denormalized `userId`,
  `chatId`) so Firestore TTL can reap messages. Soft-delete writes
  `isDeleted/deletedAt/expireAt` (now + 30d); restore clears the flags.
- Attachments: Firebase Storage when available; on Spark (no bucket) falls
  back to base64 inline (`ChatMessage.attachmentData`, ≤512KB).
- Gemini model is selectable in Settings → General (`GeminiService`,
  shared via provider; default `gemini-3.5-flash-lite`).
- Firestore rules: message queries MUST include `userId == request.auth.uid`
  (rules are not filters — `chatId`-only queries are denied). Avoid
  `where`+`orderBy` on different fields (no composite indexes); sort
  client-side in `ChatRepository`.

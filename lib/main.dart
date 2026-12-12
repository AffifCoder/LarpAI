import 'package:flutter/material.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:chat_project/config/env.dart';
import 'package:chat_project/controllers/auth_controller.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/controllers/settings_controller.dart';
import 'package:chat_project/controllers/theme_controller.dart';
import 'package:chat_project/firebase_options.dart';
import 'package:chat_project/services/gemini_service.dart';
import 'package:chat_project/views/auth/login_screen.dart';
import 'package:chat_project/views/chat/chat_screen.dart';

/// reCAPTCHA v3 site key for Firebase App Check on web release builds.
/// Create one in Firebase Console → App Check → Apps → your web app →
/// reCAPTCHA provider. Leave empty to use the debug provider everywhere.
const String kRecaptchaSiteKey = '';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Env.load();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await _activateAppCheck();
  runApp(const ChatApp());
}

Future<void> _activateAppCheck() async {
  if (kIsWeb) {
    if (kDebugMode) {
      await FirebaseAppCheck.instance.activate(
        providerWeb: WebDebugProvider(),
      );
    } else if (kRecaptchaSiteKey.isNotEmpty) {
      await FirebaseAppCheck.instance.activate(
        providerWeb: ReCaptchaV3Provider(kRecaptchaSiteKey),
      );
    }
    // Release build without a site key: skip App Check entirely.
    return;
  }

  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    case TargetPlatform.iOS:
    case TargetPlatform.macOS:
      await FirebaseAppCheck.instance.activate(
        providerApple: kDebugMode
            ? const AppleDebugProvider()
            : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      );
    default:
      break;
  }
}

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()..init()),
        ChangeNotifierProvider(create: (_) => ThemeController()),
        ChangeNotifierProvider(create: (_) => SettingsController()),
        ChangeNotifierProvider(create: (_) => GeminiService()),
        ChangeNotifierProvider(
          create: (context) => ChatController(
            authController: context.read<AuthController>(),
            geminiService: context.read<GeminiService>(),
          )..init(),
        ),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) => MaterialApp(
          title: 'LarpAI',
          debugShowCheckedModeBanner: false,
          themeMode: theme.themeMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          home: const AuthGate(),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    if (!auth.isInitialized) {
      return const _Splash();
    }
    return auth.isAuthenticated ? const ChatScreen() : const LoginScreen();
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

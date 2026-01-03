import 'package:flutter/material.dart';
import 'screens/common/splash_screen.dart';
import 'services/language_service.dart';

import 'package:firebase_core/firebase_core.dart'; // Add this
import 'firebase_options.dart'; // Add this

void main() async {
  // 1. Ensure Flutter bindings are initialized (Required for async code in main)
  WidgetsFlutterBinding.ensureInitialized();

  // 2. This starts the connection to your Firebase project.
  await Firebase.initializeApp(
    name: 'GoReport',
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 2. Load the saved language preference from phone storage
  await languageNotifier.loadLanguage();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 3. Wrap MaterialApp with ValueListenableBuilder
    // This ensures the entire app knows when the language changes
    return ValueListenableBuilder<Language>(
      valueListenable: languageNotifier,
      builder: (context, language, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'GoReport',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E1E2C),
            ),
            useMaterial3: true,
          ),
          // 4. Pass the current language code to the splash screen if needed,
          // or just let the screens access the global 'languageNotifier'
          home: SplashScreen(),
        );
      },
    );
  }
}

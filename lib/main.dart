import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // 1. Added DotEnv Import
import 'core/services/notification_service.dart';
import 'firebase_options.dart';
import 'core/router/app_router.dart';

void main() async {
  // Ensure Flutter is ready before calling Firebase or DotEnv
  WidgetsFlutterBinding.ensureInitialized();

  // 1. System UI Setup: Transparent status bar for a modern look
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0A0E14),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  try {
    // 2. Load Environment Variables (API Keys)
    // This loads the .env file from your assets
    await dotenv.load(fileName: ".env");
    debugPrint("SYSTEM_SYNC: Environment variables loaded.");

    // 3. Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // 4. Initialize Notifications
    await NotificationService().init();

    debugPrint("SYSTEM_SYNC: Firebase and Notifications initialized.");
  } catch (e) {
    debugPrint("---------------------------------------------------");
    debugPrint("CRITICAL_INIT_ERROR: $e");
    debugPrint("Note: Ensure .env file exists and is added to pubspec.yaml assets.");
    debugPrint("---------------------------------------------------");
  }

  runApp(
    const ProviderScope(
      child: CivicLensApp(),
    ),
  );
}

class CivicLensApp extends ConsumerWidget {
  const CivicLensApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the GoRouter provider from your router file
    final router = ref.watch(goRouterProvider);

    return MaterialApp.router(
      title: 'CivicLens',
      debugShowCheckedModeBanner: false,
      routerConfig: router,

      // --- THE MODERN TACTICAL THEME ---
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0A0E14), // Deep Space Black

        colorScheme: ColorScheme.dark(
          primary: Colors.orangeAccent,
          secondary: Colors.orangeAccent.withOpacity(0.8),
          surface: const Color(0xFF161B22), // Deep Navy Grey
          onSurface: Colors.white,
          error: Colors.redAccent,
          outline: Colors.white10,
        ),

        // Typography: Clean and modern with Monospace accents for technical feel
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: -0.5),
          titleLarge: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 0
          ),
          bodyMedium: TextStyle(color: Colors.white70, fontSize: 15),
          // Used for IDs and Status Labels
          labelSmall: TextStyle(
            color: Colors.orangeAccent,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 1.5,
          ),
        ),

        // Card Styles
        cardTheme: CardThemeData(
          color: const Color(0xFF161B22),
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Colors.white10, width: 1),
          ),
        ),

        // Floating Action Button
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Colors.orangeAccent,
          foregroundColor: Colors.black,
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),

        // Input Decoration (Forms)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF161B22),
          prefixIconColor: Colors.orangeAccent,
          labelStyle: const TextStyle(color: Colors.white70, fontSize: 14),
          hintStyle: const TextStyle(color: Colors.white24, fontFamily: 'monospace'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.white10),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.orangeAccent, width: 1.5),
          ),
        ),

        // Button Styles
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orangeAccent,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1),
            shape: const BeveledRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
          ),
        ),

        // AppBar Style
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0E14),
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: Colors.white),
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
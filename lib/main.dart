import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/firebase_service.dart';
import 'services/inventory_service.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: 'AIzaSyAohgd-gLaLY-MGUL61xayDNaZ1MOsES9I',
          appId: '1:271565048702:android:3eec3ac6b0d9f53cb3012f',
          messagingSenderId: '271565048702',
          projectId: 'pawentory',
          storageBucket: 'pawentory.firebasestorage.app',
        ),
      );
    }
    await FirebaseService().ensureInitialSeedData();
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }
  runApp(const PawentoryApp());
}

class PawentoryApp extends StatelessWidget {
  const PawentoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final isDark = InventoryService().isDarkMode;

        return MaterialApp(
          title: 'Pawentory - Animal Shelter Inventory',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: Colors.white,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF483D8B),
              primary: const Color(0xFF483D8B),
              secondary: const Color(0xFFE96423),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF171717),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF483D8B),
              brightness: Brightness.dark,
              surface: const Color(0xFF171717),
              primary: const Color(0xFF483D8B),
              secondary: const Color(0xFFE96423),
            ),
          ),
          home: const LoginScreen(),
        );
      },
    );
  }
}

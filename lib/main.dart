import 'package:flutter/material.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/screens/login_screen.dart';
import 'package:suchigo_collector/screens/register_screen.dart';
import 'package:suchigo_collector/screens/splash_screen_auth.dart';
import 'package:suchigo_collector/services/api_client.dart';
import 'package:provider/provider.dart';
import 'package:suchigo_collector/provider/login_provider.dart';
import 'package:suchigo_collector/provider/register_provider.dart';
import 'package:suchigo_collector/provider/collector_provider.dart';
import 'package:suchigo_collector/provider/waste_provider.dart';

// import 'package:firebase_core/firebase_core.dart';
// import 'package:suchigo_collector_app/Screens.dart/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // await Firebase.initializeApp();
  } catch (e, stack) {
    debugPrint("Firebase initialization failed: $e");
    debugPrint("$stack");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LoginProvider()),
        ChangeNotifierProvider(create: (_) => RegisterProvider()),
        ChangeNotifierProvider(create: (_) => CollectorProvider()),
        ChangeNotifierProvider(create: (_) => WasteProvider()),
      ],
      child: const SuchiGoCollectorApp(),
    ),
  );
}

class SuchiGoCollectorApp extends StatelessWidget {
  const SuchiGoCollectorApp({super.key});


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'SuchiGo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Poppins',
      ),
      home: const SplashScreenAuth(),
      routes: {
        '/register': (context) => const RegisterScreen(),
        '/login': (context) => const LoginScreen(),
        '/collector': (context) => const CollectorScreen(),
        // '/home': (context) => const HomeScreen(),
        // '/welcome': (context) => const WelcomeScreen(),
      },
    );
  }
}
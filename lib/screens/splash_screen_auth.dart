import 'package:flutter/material.dart';
import 'package:suchigo_collector/screens/collector_screen.dart';
import 'package:suchigo_collector/screens/welcome_screen.dart';
import 'package:suchigo_collector/services/secure_storage_serive.dart';

class SplashScreenAuth extends StatefulWidget {
  const SplashScreenAuth({Key? key}) : super(key: key);

  @override
  State<SplashScreenAuth> createState() => _SplashScreenAuthState();
}

class _SplashScreenAuthState extends State<SplashScreenAuth> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Add a slight delay for splash screen visibility
    await Future.delayed(const Duration(seconds: 2));
    
    String? token;
    try {
      token = await SecureStorageService.getToken();
    } catch (e, stack) {
      debugPrint("Error reading token from secure storage: $e");
      debugPrint("$stack");
      // If secure storage fails (e.g. key decryption issues on Android),
      // we clear it to reset the state and let the user log in again.
      try {
        await SecureStorageService.clearAll();
      } catch (clearError) {
        debugPrint("Error clearing secure storage: $clearError");
      }
    }
    
    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const CollectorScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo.png', // Fallback to icon if logo doesn't exist
              width: 200,
              errorBuilder: (context, error, stackTrace) => 
                Image.asset('assets/icons/suchigologo.png', width: 150),
            ),
            const SizedBox(height: 20),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E713D)),
            ),
          ],
        ),
      ),
    );
  }
}

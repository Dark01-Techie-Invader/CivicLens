import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  void _checkAuth() async {
    // Wait for 2.5 seconds so the user can actually see your logo
    await Future.delayed(const Duration(milliseconds: 2500));

    if (!mounted) return;

    // Check if user is logged in
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.go('/'); // Go to Feed
    } else {
      context.go('/login'); // Go to Login
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // We remove the backgroundColor from Scaffold because
      // the Container will handle the background look.
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // --- THIS IS THE BLOCK YOU WERE ASKING FOR ---
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.blue.shade50,
              // This creates the soft blue tint at the bottom
            ],
          ),
        ),
        // ----------------------------------------------
        child: Stack(
          children: [
            // Your Logo and Text
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Hero(
                    tag: 'app_logo',
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 180,
                      height: 180,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "CIVIC LENS",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 4,
                      color: Colors.blueAccent,
                    ),
                  ),
                ],
              ),
            ),

            // Loading indicator at the bottom
            const Positioned(
              bottom: 50,
              left: 0,
              right: 0,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
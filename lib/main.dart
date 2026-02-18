import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import Auth
import 'screens/welcome_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/firebase_ai_service.dart'; // Firebase AI Service

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    
    // Initialize Firebase AI Service with Gemini
    final firebaseAiService = FirebaseAiService();
    await firebaseAiService.initializeGeminiAi();
    debugPrint('Firebase AI Service with Gemini initialized successfully');
  } catch (e) {
    debugPrint("Firebase Error: $e");
  }
  runApp(const AiFitnessApp());
}

class AiFitnessApp extends StatelessWidget {
  const AiFitnessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Fitness',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        useMaterial3: true,
        primarySwatch: Colors.blue,
      ),
      // --- AUTO-LOGIN LOGIC ---
      // This checks Firebase Auth state immediately when app starts
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // 1. Waiting for Firebase to check local storage
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              backgroundColor: Color(0xFF121212),
              body: Center(child: CircularProgressIndicator()),
            );
          }
          
          // 2. User is Logged In -> Go straight to Dashboard
          if (snapshot.hasData) {
            return const DashboardScreen();
          }
          
          // 3. User is Logged Out -> Go to Welcome Screen
          return const WelcomeScreen();
        },
      ),
    );
  }
}
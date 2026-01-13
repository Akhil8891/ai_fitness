import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'login_screen.dart';
import 'registration_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    
    // --- OPTION 1: Use your local fitness video (Recommended) ---
    // Ensure 'assets/motivation.mp4' exists in your project folder
    // and is listed in pubspec.yaml
    _controller = VideoPlayerController.asset('assets/motivation.mp4')
    
    // --- OPTION 2: Use a Network URL (If you don't have the file yet) ---
    // Remove the line above and uncomment the lines below to use a gym stock video:
    // _controller = VideoPlayerController.networkUrl(
    //   Uri.parse('https://videos.pexels.com/video-files/5319759/5319759-uhd_2560_1440_25fps.mp4'),
    // )
    ..initialize().then((_) {
        // Settings for "Wallpaper" mode
        _controller.setLooping(true); // Loop forever
        _controller.setVolume(0.0);   // Mute sound
        _controller.play();           // Start playing
        setState(() {
          _isInitialized = true;
        });
      }).catchError((error) {
        debugPrint("Video Player Error: $error");
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // --- Layer 1: The Live Video Background ---
          if (_isInitialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover, // Stretches video to fill screen
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            )
          else
            // Fallback background while video loads
            Container(
              color: const Color(0xFF1A1A2E), 
              child: const Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
            ),

          // --- Layer 2: Black Overlay (Darken) ---
          // Dark overlay to make text pop against the busy gym video
          Container(
            color: Colors.black.withValues(alpha: 0.7), 
          ),

          // --- Layer 3: The UI Content ---
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5), width: 2),
                        boxShadow: [
                           BoxShadow(
                             color: Colors.blueAccent.withValues(alpha: 0.3),
                             blurRadius: 20,
                             spreadRadius: 5,
                           )
                        ],
                      ),
                      child: const Icon(Icons.fitness_center, size: 80, color: Colors.blueAccent),
                    ),
                  ),
                  
                  const Spacer(),

                  const Text(
                    "Welcome to\nAI Fitness",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Your personal AI-powered trainer.\nAnalyze form, track progress, get fit.",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 50),

                  // Login Button
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: () {
                        _controller.pause();
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        ).then((_) => _controller.play());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4361EE),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        elevation: 0,
                      ),
                      child: const Text(
                        "LOGIN",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Sign Up Button
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: OutlinedButton(
                      onPressed: () {
                        _controller.pause();
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RegistrationScreen()),
                        ).then((_) => _controller.play());
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white30, width: 2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      child: const Text(
                        "CREATE ACCOUNT",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
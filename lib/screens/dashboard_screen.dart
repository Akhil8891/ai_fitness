import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart'; 
import 'workout_menu_screen.dart';
import 'video_screen.dart';
import 'goal_setting_screen.dart';
import 'settings_screen.dart';
import 'gemini_food_detector_screen.dart';
import 'diet_plan_screen.dart';
import '../services/ai_workout_summary_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Check if AI is supported (Mobile only)
    bool isAiSupported = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    
    // Get User Data
    final User? user = FirebaseAuth.instance.currentUser;
    final String displayName = user?.displayName ?? "Fitness Hero";
    
    // Get Current Date
    final String dateString = DateFormat('EEEE, d MMMM').format(DateTime.now());

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F172A), // Slate Dark
              Color(0xFF1E293B), // Slate Grey
              Color(0xFF000000), // Pure Black
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- 1. HEADER ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateString.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "Hello, $displayName",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.blueAccent, width: 2),
                          ),
                          child: const CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.white24,
                            child: Icon(Icons.person, color: Colors.white),
                          ),
                        ),
                        Positioned(
                          right: 0, top: 0,
                          child: Container(
                            width: 12, height: 12,
                            decoration: const BoxDecoration(color: Colors.greenAccent, shape: BoxShape.circle),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
                
                const SizedBox(height: 30),

                // --- 2. HERO STAT (Calories Ring) ---
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        height: 100, width: 100,
                        child: Stack(
                          children: [
                            const SizedBox(
                              width: 100, height: 100,
                              child: CircularProgressIndicator(
                                value: 0.0, 
                                strokeWidth: 10,
                                backgroundColor: Colors.white10,
                                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFF72585)),
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.local_fire_department, color: Colors.white24, size: 24),
                                  Text("0%", style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontWeight: FontWeight.bold)),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Calories Burned", style: TextStyle(color: Colors.white54, fontSize: 14)),
                          SizedBox(height: 5),
                          Text("0", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                          Text("Goal: 800 kcal", style: TextStyle(color: Colors.white30, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // --- 3. SECONDARY STATS ---
                const Row(
                  children: [
                    Expanded(child: _RealisticStatCard(title: "Steps", value: "0", unit: "", icon: Icons.directions_walk, color: Color(0xFF4361EE))),
                    SizedBox(width: 12),
                    Expanded(child: _RealisticStatCard(title: "Heart", value: "--", unit: "bpm", icon: Icons.favorite, color: Colors.redAccent)),
                    SizedBox(width: 12),
                    Expanded(child: _RealisticStatCard(title: "Water", value: "0", unit: "L", icon: Icons.water_drop, color: Colors.cyanAccent)),
                  ],
                ),

                const SizedBox(height: 30),
                
                // --- AI WORKOUT SUMMARY ---
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.purpleAccent.withValues(alpha: 0.1),
                        Colors.cyanAccent.withValues(alpha: 0.05),
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.purpleAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.auto_awesome, color: Colors.purpleAccent, size: 24),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "AI Workout Summary",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  "Your performance insights",
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Text(
                        AiWorkoutSummaryService.generateSummary(),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lightbulb, color: Colors.cyanAccent, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AiWorkoutSummaryService.getImprovement(),
                                style: const TextStyle(
                                  color: Colors.cyanAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                const Text(
                  "Quick Actions",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),

                // --- 4. ACTION LIST ---
                
                // AI Camera
                _ActionListTile(
                  title: "Start AI Workout",
                  subtitle: "Pose Detection • Camera",
                  icon: Icons.camera_alt_outlined,
                  color: const Color(0xFF4CC9F0),
                  onTap: isAiSupported
                      ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WorkoutMenuScreen()))
                      : () => _showNotSupportedDialog(context),
                  isFeatured: true,
                ),

                const SizedBox(height: 15),


                // AI Food Detector (Free)
                _ActionListTile(
                  title: "AI Food Detector",
                  subtitle: "Advanced AI Analysis • FREE",
                  icon: Icons.smart_toy,
                  color: const Color(0xFF4285F4), // Google Blue
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GeminiFoodDetector())),
                ),

                const SizedBox(height: 15),

                _ActionListTile(
                  title: "Personalised Diet Plan",
                  subtitle: "Goal + height + weight • AI meal plan",
                  icon: Icons.restaurant_menu,
                  color: Colors.teal,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DietPlanScreen())),
                ),

                const SizedBox(height: 15),

                _ActionListTile(
                  title: "Video Tutorials",
                  subtitle: "Learn Form • Library",
                  icon: Icons.play_circle_outline,
                  color: const Color(0xFF7209B7),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoScreen())),
                ),

                const SizedBox(height: 15),

                // Set Goals
                _ActionListTile(
                  title: "Set Fitness Goals",
                  subtitle: "BMI Calculator • Planner",
                  icon: Icons.track_changes,
                  color: const Color(0xFFF72585),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalSettingScreen())),
                ),

                const SizedBox(height: 15),

                // Settings
                _ActionListTile(
                  title: "Settings",
                  subtitle: "Profile • Notifications",
                  icon: Icons.settings_outlined,
                  color: Colors.grey,
                  onTap: () {
                     Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                  },
                ),
                
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNotSupportedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("Mobile Only"),
        content: const Text("AI features are optimized for Android & iOS.", style: TextStyle(color: Colors.white70)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
      ),
    );
  }
}

// --- STAT CARD ---
class _RealisticStatCard extends StatelessWidget {
  final String title, value, unit;
  final IconData icon;
  final Color color;

  const _RealisticStatCard({required this.title, required this.value, required this.unit, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 15),
          Text(title, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 2),
              Text(unit, style: const TextStyle(color: Colors.white30, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// --- LIST TILE ---
class _ActionListTile extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isFeatured;

  const _ActionListTile({required this.title, required this.subtitle, required this.icon, required this.color, required this.onTap, this.isFeatured = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: isFeatured ? color.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: isFeatured ? Border.all(color: color.withValues(alpha: 0.5)) : Border.all(color: Colors.transparent),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: isFeatured ? color : Colors.black26, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white30, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
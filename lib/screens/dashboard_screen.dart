import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'ai_workout_screen.dart';
import 'video_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Check compatibility for AI features
    bool isAiSupported = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1A2E), // Deep Dark Blue
              Color(0xFF16213E), // Dark Blue
              Color(0xFF000000), // Black
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                
                // --- 1. Header Section ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Today's Activity",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          "Fitness Hero",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(Icons.person, color: Colors.white, size: 28),
                    )
                  ],
                ),
                
                const SizedBox(height: 25),

                // --- 2. NEW: Daily Stats Row (Steps & Calories) ---
                const Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: "Steps",
                        value: "6,540", // Dummy data (Replace with Pedometer package later)
                        unit: "/ 10k",
                        icon: Icons.directions_walk,
                        color: Color(0xFFF72585), // Pink
                      ),
                    ),
                    SizedBox(width: 15),
                    Expanded(
                      child: _StatCard(
                        label: "Calories",
                        value: "450",   // Dummy data
                        unit: "kcal",
                        icon: Icons.local_fire_department_rounded,
                        color: Color(0xFFFF9F1C), // Orange
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 25),
                const Text(
                  "Start Training",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 15),

                // --- 3. Main Action Grid ---
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 0.9, // Adjusted ratio to fit screen better
                    children: [
                      // AI Workout
                      _DashboardCard(
                        title: "AI Camera\nWorkout",
                        subtitle: "Pose Detection",
                        icon: Icons.camera_alt_outlined,
                        color1: const Color(0xFF4361EE),
                        color2: const Color(0xFF3A0CA3),
                        onTap: isAiSupported
                            ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiWorkoutScreen()))
                            : () => _showNotSupportedDialog(context),
                      ),

                      // Tutorials
                      _DashboardCard(
                        title: "Video\nTutorials",
                        subtitle: "Learn Form",
                        icon: Icons.play_circle_outline,
                        color1: const Color(0xFF7209B7),
                        color2: const Color(0xFF560BAD),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoScreen())),
                      ),

                      // Weekly Progress
                      _DashboardCard(
                        title: "Weekly\nProgress",
                        subtitle: "View History",
                        icon: Icons.bar_chart_rounded,
                        color1: const Color(0xFF4CC9F0),
                        color2: const Color(0xFF4895EF),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("History module coming soon!")),
                          );
                        },
                      ),

                      // Settings
                      _DashboardCard(
                        title: "App\nSettings",
                        subtitle: "Goals & Profile",
                        icon: Icons.settings_outlined,
                        color1: const Color(0xFF484848),
                        color2: const Color(0xFF2B2B2B),
                        onTap: () {
                           ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Settings coming soon!")),
                          );
                        },
                      ),
                    ],
                  ),
                ),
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
        title: const Text("Not Supported", style: TextStyle(color: Colors.white)),
        content: const Text(
          "AI features require Android or iOS.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK", style: TextStyle(color: Colors.blueAccent)),
          )
        ],
      ),
    );
  }
}

// --- Widget 1: The Small Top Stats Card (Steps/Calories) ---
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "$label $unit",
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- Widget 2: The Big Action Grid Card ---
class _DashboardCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color1;
  final Color color2;
  final VoidCallback onTap;

  const _DashboardCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color1,
    required this.color2,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color1, color2],
            ),
            boxShadow: [
              BoxShadow(
                color: color1.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
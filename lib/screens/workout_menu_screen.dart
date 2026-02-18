import 'package:flutter/material.dart';
import 'ai_workout_screen.dart';

class WorkoutMenuScreen extends StatelessWidget {
  const WorkoutMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F172A),
              Color(0xFF1E293B),
              Color(0xFF000000),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "AI Workouts",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                const Text(
                  "Get real-time AI guidance for perfect form",
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                
                const SizedBox(height: 28),

                // FEATURED WORKOUT - Advanced AI Workout
                _WorkoutCard(
                  title: "Advanced AI Workout",
                  subtitle: "Full Body Real-Time Feedback",
                  description: "Choose your workout and get real-time AI guidance with form scoring, automated rep counting, and personalized feedback.",
                  icon: Icons.fitness_center,
                  color: const Color(0xFF00D9FF),
                  features: const [
                    "✓ 6+ workout types supported",
                    "✓ Form score 0-100%",
                    "✓ Real-time posture feedback",
                    "✓ Calorie estimation",
                    "✓ AI-powered tips",
                  ],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AiWorkoutScreen()),
                  ),
                  isFeatured: true,
                ),



                const SizedBox(height: 28),

                // AI TIPS SECTION
                const Text(
                  "How AI Helps You",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                const _TipCard(
                  icon: Icons.check_circle,
                  title: "Form Correction",
                  description: "AI analyzes your body position and suggests improvements in real-time",
                  color: Colors.greenAccent,
                ),

                const SizedBox(height: 12),

                const _TipCard(
                  icon: Icons.trending_up,
                  title: "Rep Counting",
                  description: "Automatic rep detection using pose keypoints - no manual counting needed",
                  color: Colors.blueAccent,
                ),

                const SizedBox(height: 12),

                const _TipCard(
                  icon: Icons.timer,
                  title: "Workout Duration",
                  description: "Track workout time automatically while the AI detects your movements",
                  color: Colors.orangeAccent,
                ),

                const SizedBox(height: 12),

                const _TipCard(
                  icon: Icons.lightbulb,
                  title: "Smart Suggestions",
                  description: "Get contextual tips based on your current posture and movement",
                  color: Colors.yellowAccent,
                ),

                const SizedBox(height: 28),

                // WORKOUT TYPES
                const Text(
                  "Supported Exercises",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                const Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _ExerciseTag("Push Ups", Icons.fitness_center),
                    _ExerciseTag("Squats", Icons.accessibility),
                    _ExerciseTag("Bicep Curls", Icons.pan_tool),
                    _ExerciseTag("Planks", Icons.dashboard),
                    _ExerciseTag("Jumping Jacks", Icons.directions_run),
                    _ExerciseTag("Lunges", Icons.format_align_center),
                  ],
                ),

                const SizedBox(height: 28),

                // REQUIREMENTS
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.cyanAccent, size: 20),
                          SizedBox(width: 8),
                          Text(
                            "Getting Started",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      _RequirementItem("Ensure good lighting"),
                      SizedBox(height: 8),
                      _RequirementItem("Keep entire body visible"),
                      SizedBox(height: 8),
                      _RequirementItem("Maintain 2-3 meters distance"),
                      SizedBox(height: 8),
                      _RequirementItem("Wear fitting clothes for better detection"),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final List<String> features;
  final VoidCallback onTap;
  final bool isFeatured;

  const _WorkoutCard({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.features,
    required this.onTap,
    required this.isFeatured,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: isFeatured
              ? LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.2),
                    color.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: !isFeatured ? Colors.white.withValues(alpha: 0.05) : null,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFeatured ? color.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.1),
            width: isFeatured ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, color: color, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isFeatured)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              "Popular",
                              style: TextStyle(
                                color: color,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
                    ),
                  ],
                ),
                Icon(Icons.arrow_forward_ios, color: color, size: 16),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: features
                  .map((feature) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          feature,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Text(
                "Start Workout",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _TipCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseTag extends StatelessWidget {
  final String label;
  final IconData icon;

  const _ExerciseTag(this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.cyanAccent, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequirementItem extends StatelessWidget {
  final String text;

  const _RequirementItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

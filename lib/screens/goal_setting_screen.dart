import 'package:flutter/material.dart';
import '../services/database_service.dart';
import 'ai_workout_screen.dart';

class GoalSettingScreen extends StatefulWidget {
  final Widget? nextScreen;
  final String? continueButtonLabel;

  const GoalSettingScreen({
    super.key,
    this.nextScreen,
    this.continueButtonLabel,
  });

  @override
  State<GoalSettingScreen> createState() => _GoalSettingScreenState();
}

class _GoalSettingScreenState extends State<GoalSettingScreen> {
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  
  // 1 = Fat Loss (Lime), 2 = Muscle (Purple)
  int _selectedGoal = 0; 
  
  double? _bmi;
  String _resultTitle = "";
  String _resultDesc = "";
  Color _resultColor = Colors.white;

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  // --- LOGIC ENGINE ---
  void _calculate() {
    if (_selectedGoal == 0) {
      _showSnack("Select a goal first!");
      return;
    }
    if (_heightController.text.isEmpty || _weightController.text.isEmpty) {
      _showSnack("Enter Height & Weight");
      return;
    }

    try {
      double h = double.parse(_heightController.text);
      double w = double.parse(_weightController.text);

      // Validate realistic ranges
      if (h < 100 || h > 250) {
        _showSnack("Height must be between 100-250 cm");
        return;
      }
      if (w < 30 || w > 200) {
        _showSnack("Weight must be between 30-200 kg");
        return;
      }

      h = h / 100; // Convert to meters
      double bmi = w / (h * h);

      String title = "";
      String desc = "";
      Color col = Colors.white;

      if (bmi < 18.5) {
        title = "Underweight Strategy";
        desc = _selectedGoal == 1 
            ? "Focus on nutrition first. Avoid heavy cardio." 
            : "Hypertrophy: Heavy lifts + Caloric Surplus.";
        col = const Color(0xFFF8D664); // Yellow
      } else if (bmi < 24.9) {
        title = "Optimal Zone";
        desc = _selectedGoal == 1 
            ? "HIIT & Toning: Jump Squats & fast-paced flows." 
            : "Strength: Progressive overload on Squats.";
        col = const Color(0xFFD0FD3E); // Lime
      } else {
        title = "Burn Strategy";
        desc = _selectedGoal == 1 
            ? "Cardio Focus: High reps, low rest time." 
            : "Recomp: Lift heavy, strict diet control.";
        col = const Color(0xFFC5ACF9); // Purple
      }

      setState(() {
        _bmi = bmi;
        _resultTitle = title;
        _resultDesc = desc;
        _resultColor = col;
      });
    } on FormatException {
      _showSnack("Please enter valid numbers only");
    } catch (e) {
      _showSnack("An error occurred. Please try again.");
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: const Color(0xFF2C2C2E),
      content: Text(msg, style: const TextStyle(color: Colors.white)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // True Black Background
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HEADER ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xFF1C1C1E)),
                  ),
                  const Text("MY PLAN", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 40), // Balance spacing
                ],
              ),
              const SizedBox(height: 25),

              const Text("What is your\nMain Goal?", style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, height: 1.1)),
              
              const SizedBox(height: 25),

              // --- GOAL SELECTOR (Big Bento Cards) ---
              Row(
                children: [
                  Expanded(
                    child: _GoalCard(
                      title: "Fat Loss",
                      subtitle: "Burn & Tone",
                      icon: Icons.local_fire_department,
                      color: const Color(0xFFD0FD3E), // Neon Lime
                      isSelected: _selectedGoal == 1,
                      onTap: () => setState(() => _selectedGoal = 1),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _GoalCard(
                      title: "Muscle",
                      subtitle: "Build & Bulk",
                      icon: Icons.fitness_center,
                      color: const Color(0xFFC5ACF9), // Lavender
                      isSelected: _selectedGoal == 2,
                      onTap: () => setState(() => _selectedGoal = 2),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),
              const Text("Your Stats", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),

              // --- INPUTS (Dark Grey Cards) ---
              Row(
                children: [
                  Expanded(child: _StatInput(label: "Height", unit: "cm", controller: _heightController)),
                  const SizedBox(width: 15),
                  Expanded(child: _StatInput(label: "Weight", unit: "kg", controller: _weightController)),
                ],
              ),

              const SizedBox(height: 30),

              // --- ANALYZE BUTTON ---
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  onPressed: _calculate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text("CREATE PLAN", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),

              const SizedBox(height: 30),

              // --- RESULT CARD (Appears after calculation) ---
              if (_bmi != null)
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: _resultColor, // Dynamic Color (Lime/Purple/Yellow)
                    borderRadius: BorderRadius.circular(35),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("AI RECOMMENDATION", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)),
                            child: Text("BMI ${_bmi!.toStringAsFixed(1)}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          )
                        ],
                      ),
                      const SizedBox(height: 15),
                      Text(_resultTitle, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.0)),
                      const SizedBox(height: 10),
                      Text(_resultDesc, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 25),
                      
                      // Start Button
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            // Get NavigatorState before async gap
                            final navigator = Navigator.of(context);
                            
                            // Extract values before async operation
                            double height = double.parse(_heightController.text);
                            double weight = double.parse(_weightController.text);
                            int goalType = _selectedGoal;
                            bool hasNextScreen = widget.nextScreen != null;
                            Widget? nextScreen = widget.nextScreen;
                            String recommendedWorkout = _selectedGoal == 1
                                ? "BURPEE"
                                : "PUSH_UP";

                            // Save goal data to Firebase
                            try {
                              final dbService = DatabaseService();
                              await dbService.saveFitnessGoal(
                                height: height,
                                weight: weight,
                                goalType: goalType,
                              );
                            } catch (e) {
                              debugPrint('Error saving fitness goal: $e');
                            }

                            // After async operation, check mounted and use stored navigator
                            if (!mounted) return;

                            if (hasNextScreen) {
                              navigator.pushReplacement(
                                MaterialPageRoute(builder: (_) => nextScreen!),
                              );
                              return;
                            }

                            navigator.pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => AiWorkoutScreen(
                                  workoutType: recommendedWorkout,
                                  goalHeight: height,
                                  goalWeight: weight,
                                  goalType: goalType,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          icon: const Icon(Icons.play_circle_fill, color: Colors.white),
                          label: Text(
                            widget.continueButtonLabel ?? "START AI CAM",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
                
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

// --- WIDGET: The Goal Option Card (Lime/Purple) ---
class _GoalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _GoalCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        height: 160,
        decoration: BoxDecoration(
          color: isSelected ? color : const Color(0xFF1C1C1E), // Bright if selected, Dark if not
          borderRadius: BorderRadius.circular(30),
          border: isSelected ? null : Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black.withValues(alpha: 0.1) : Colors.black,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isSelected ? Colors.black : Colors.white, size: 24),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: isSelected ? Colors.black : Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                Text(subtitle, style: TextStyle(color: isSelected ? Colors.black54 : Colors.white54, fontSize: 13)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

// --- WIDGET: Height/Weight Input ---
class _StatInput extends StatelessWidget {
  final String label;
  final String unit;
  final TextEditingController controller;

  const _StatInput({required this.label, required this.unit, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E), // Dark Card
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 14)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: "0",
                    hintStyle: TextStyle(color: Colors.white12),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Text(unit, style: const TextStyle(color: Colors.white30, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}
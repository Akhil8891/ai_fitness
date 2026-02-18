/// Model for storing workout session data
class WorkoutSession {
  final String exerciseType;
  final int perfectReps; // 95%+ form
  final int highFormReps; // 80%+ form
  final int goodFormReps; // 65%+ form
  final double avgFormScore; // Average form quality
  final int caloriesBurned;
  final Duration duration;
  final DateTime timestamp;

  WorkoutSession({
    required this.exerciseType,
    required this.perfectReps,
    required this.highFormReps,
    required this.goodFormReps,
    required this.avgFormScore,
    required this.caloriesBurned,
    required this.duration,
    required this.timestamp,
  });

  int get totalReps => perfectReps + highFormReps + goodFormReps;

  double get formPercentage {
    if (totalReps == 0) return 0;
    return (perfectReps * 1.0 + highFormReps * 0.85 + goodFormReps * 0.65) / totalReps / 1.0 * 100;
  }
}

/// AI-powered workout summary generator
class AiWorkoutSummaryService {
  static final List<WorkoutSession> _workoutHistory = [];

  /// Add a completed workout session to history
  static void addWorkoutSession(
    String exerciseType,
    int perfectReps,
    int highFormReps,
    int goodFormReps,
    double avgFormScore,
    int caloriesBurned,
    Duration duration,
  ) {
    _workoutHistory.add(
      WorkoutSession(
        exerciseType: exerciseType,
        perfectReps: perfectReps,
        highFormReps: highFormReps,
        goodFormReps: goodFormReps,
        avgFormScore: avgFormScore,
        caloriesBurned: caloriesBurned,
        duration: duration,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Get the best performing exercise
  static String getBestExercise() {
    if (_workoutHistory.isEmpty) return "No workouts yet";
    
    final exerciseStats = <String, double>{};
    for (var session in _workoutHistory) {
      exerciseStats[session.exerciseType] =
          (exerciseStats[session.exerciseType] ?? 0) + session.formPercentage;
    }
    
    return exerciseStats.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  /// Get the exercise needing most improvement
  static String getWeakestExercise() {
    if (_workoutHistory.isEmpty) return "No data available";
    
    final exerciseStats = <String, double>{};
    for (var session in _workoutHistory) {
      final current = exerciseStats[session.exerciseType] ?? 100;
      exerciseStats[session.exerciseType] = (current + session.formPercentage) / 2;
    }
    
    return exerciseStats.entries
        .reduce((a, b) => a.value < b.value ? a : b)
        .key;
  }

  /// Get average form quality
  static double getAverageFormScore() {
    if (_workoutHistory.isEmpty) return 0;
    return _workoutHistory.fold<double>(
      0,
      (sum, session) => sum + session.avgFormScore,
    ) / _workoutHistory.length;
  }

  /// Get total reps completed
  static int getTotalRepsCompleted() {
    return _workoutHistory.fold<int>(
      0,
      (sum, session) => sum + session.totalReps,
    );
  }

  /// Get total calories burned
  static int getTotalCaloriesBurned() {
    return _workoutHistory.fold<int>(
      0,
      (sum, session) => sum + session.caloriesBurned,
    );
  }

  /// Generate AI workout summary with insights
  static String generateSummary() {
    if (_workoutHistory.isEmpty) {
      return "Start your first workout to get AI insights! 💪";
    }

    final lastSession = _workoutHistory.last;
    final avgForm = getAverageFormScore();
    final bestExercise = getBestExercise();
    final weakestExercise = getWeakestExercise();
    final totalReps = getTotalRepsCompleted();
    final totalCals = getTotalCaloriesBurned();

    // Generate personalized insights
    String insight = "";
    
    if (lastSession.formPercentage >= 90) {
      insight = "🔥 Excellent form! You're crushing it!";
    } else if (lastSession.formPercentage >= 80) {
      insight = "✅ Great form quality! Keep it consistent!";
    } else if (lastSession.formPercentage >= 65) {
      insight = "💪 Good effort! Focus on form for better results!";
    } else {
      insight = "📈 Form needs work. Slow down and focus on control!";
    }

    return """
$insight

📊 Session Stats:
• Form: ${lastSession.formPercentage.toStringAsFixed(0)}% quality
• Reps: ${lastSession.totalReps} (${lastSession.perfectReps} perfect)
• Calories: ${lastSession.caloriesBurned} kcal

🏆 Overall Progress:
• Best at: $bestExercise
• Need work: $weakestExercise
• Avg Form: ${avgForm.toStringAsFixed(1)}%
• Total Reps: $totalReps | Calories: $totalCals
""";
  }

  /// Get form improvement recommendation
  static String getImprovement() {
    if (_workoutHistory.isEmpty) return "Start working out!";
    
    final lastSession = _workoutHistory.last;
    
    if (lastSession.perfectReps == 0 && lastSession.highFormReps == 0) {
      return "⚠️ Focus on form! Even one perfect rep beats 10 bad ones.";
    }
    
    if (lastSession.goodFormReps > lastSession.perfectReps * 2) {
      return "💡 You're close! Tighten your form to unlock perfect reps.";
    }
    
    if (lastSession.highFormReps > lastSession.perfectReps) {
      return "✨ You're improving! One more push for perfect form!";
    }
    
    if (lastSession.perfectReps > 0) {
      return "🎯 Solid! Maintain this perfect form consistently!";
    }
    
    return "Keep practicing! Form improves with consistency.";
  }

  /// Clear workout history (for testing)
  static void clearHistory() {
    _workoutHistory.clear();
  }

  /// Get last N sessions
  static List<WorkoutSession> getRecentSessions(int count) {
    return _workoutHistory.length > count
        ? _workoutHistory.sublist(_workoutHistory.length - count)
        : _workoutHistory;
  }
}

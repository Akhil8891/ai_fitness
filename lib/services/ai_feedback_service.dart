/// Service for generating real-time AI feedback during workouts
class AIFeedbackService {
  /// Generate feedback for push-ups based on form analysis
  static String generatePushUpFeedback({
    required double leftArmAngle,
    required double rightArmAngle,
    required double shoulderToHipDistance,
    required int reps,
    required double formScore,
  }) {
    final avgArmAngle = (leftArmAngle + rightArmAngle) / 2;

    // Check alignment issues
    if (shoulderToHipDistance > 80) {
      return '⚠️ Keep your body straight! Avoid hip sagging - engage your core';
    }
    if (shoulderToHipDistance < 20) {
      return '💡 Lower your hips slightly for better body alignment';
    }

    // Check arm position
    if (avgArmAngle < 45) {
      return '💪 Go deeper! Lower yourself more for a full push-up';
    }
    if (avgArmAngle > 140) {
      return '✅ Great! Push up - nearly full extension';
    }
    if (avgArmAngle > 130) {
      return '🎯 Excellent form! Nice controlled push-up';
    }
    if (avgArmAngle > 100) {
      return '📈 Good progress! Try to extend a bit more for full range';
    }
    if (avgArmAngle > 90) {
      return '⏸️ Halfway there! Continue pushing up';
    }

    // Check arm balance
    final armAngleDiff = (leftArmAngle - rightArmAngle).abs();
    if (armAngleDiff > 15) {
      return '⚖️ Balance your arms - one side is lagging behind';
    }

    if (formScore > 90) {
      return '🏆 Perfect form! Keep it up';
    }
    if (formScore > 75) {
      return '👍 Good form! Minor adjustments needed';
    }

    return '💡 Focus on core stability and controlled movement';
  }

  /// Generate feedback for squats
  static String generateSquatFeedback({
    required double leftKneeAngle,
    required double rightKneeAngle,
    required double formScore,
    required int reps,
  }) {
    final avgKneeAngle = (leftKneeAngle + rightKneeAngle) / 2;
    final kneeDiff = (leftKneeAngle - rightKneeAngle).abs();

    if (kneeDiff > 20) {
      return '⚖️ Balance your knees - they should bend evenly';
    }

    if (avgKneeAngle < 60) {
      return '🎯 Excellent! You\'re going deep';
    }
    if (avgKneeAngle < 90) {
      return '💪 Great depth! You\'re doing well';
    }
    if (avgKneeAngle < 110) {
      return '📈 Go lower for better results';
    }
    if (avgKneeAngle < 140) {
      return '⬇️ Lower yourself more - aim for 90 degrees';
    }

    if (formScore > 85) {
      return '🏆 Perfect squat form!';
    }

    return '💡 Keep chest up and focus on depth';
  }

  /// Generate feedback for planks
  static String generatePlankFeedback({
    required double bodyAlignment,
    required double formScore,
    required int secondsHeld,
  }) {
    if (bodyAlignment < 30) {
      return '🎯 Perfect alignment! Body is straight';
    }
    if (bodyAlignment < 50) {
      return '✅ Great! Body alignment is good';
    }
    if (bodyAlignment < 80) {
      return '⚠️ Slight sag detected - engage your core';
    }
    if (bodyAlignment >= 100) {
      return '⬆️ Lift your hips up - maintain a straight line';
    }

    if (secondsHeld > 60) {
      return '🏆 Excellent endurance! Keep holding';
    }

    return '💡 Keep your body in a straight line from head to heels';
  }

  /// Generate feedback for jumping jacks
  static String generateJumpingJackFeedback({
    required double wristHeight,
    required double noseHeight,
    required int reps,
    required double formScore,
  }) {
    final heightDiff = noseHeight - wristHeight;

    if (heightDiff > 150) {
      return '🎯 Perfect! Arms raised high enough';
    }
    if (heightDiff > 100) {
      return '📈 Raise your arms a bit higher';
    }
    if (heightDiff < 50) {
      return '⬆️ Lift your arms higher for proper form';
    }

    if (formScore > 85) {
      return '✅ Nice jumping jack form!';
    }

    return '💡 Synchronize your arm and leg movements';
  }

  /// Generate feedback for bicep curls
  static String generateBicepCurlFeedback({
    required double bicepAngle,
    required int reps,
    required double formScore,
  }) {
    if (bicepAngle < 40) {
      return '💪 Excellent! Full contraction at the top';
    }
    if (bicepAngle < 70) {
      return '🎯 Great! Nice curl position';
    }
    if (bicepAngle < 100) {
      return '📈 Continue curling up for better form';
    }
    if (bicepAngle < 140) {
      return '⬆️ Lift higher - bring it closer to your chest';
    }
    if (bicepAngle >= 140) {
      return '⬇️ Lower and curl - keep tension in the bicep';
    }

    if (formScore > 90) {
      return '🏆 Perfect bicep curl form!';
    }

    return '💡 Keep your elbow stable and move only at the forearm';
  }

  /// Generate feedback for lunges
  static String generateLungeFeedback({
    required double kneeDepth,
    required int reps,
    required double formScore,
  }) {
    if (kneeDepth > 120) {
      return '🎯 Excellent depth! Great lunge';
    }
    if (kneeDepth > 100) {
      return '💪 Good depth! You\'re doing well';
    }
    if (kneeDepth > 80) {
      return '📈 Go lower for better activation';
    }
    if (kneeDepth > 50) {
      return '⬇️ Lower yourself more - get a deeper lunge';
    }
    if (kneeDepth < 30) {
      return '⬇️ You need to lower more for a proper lunge';
    }

    if (formScore > 85) {
      return '🏆 Perfect lunge form!';
    }

    return '💡 Keep your front knee over your ankle';
  }

  /// Generic form feedback
  static String getGeneralFeedback({
    required double formScore,
    required String workoutType,
  }) {
    if (formScore > 90) {
      return '🏆 Excellent form! You\'re a pro!';
    }
    if (formScore > 75) {
      return '👍 Good form! Minor tweaks needed';
    }
    if (formScore > 50) {
      return '📈 Room for improvement - focus on your form';
    }
    return '💡 Take your time and focus on proper form over speed';
  }

  /// Get motivational message based on progress
  static String getMotivation({
    required int reps,
    required int caloriesBurned,
    required double avgFormScore,
  }) {
    if (reps == 0) {
      return '🚀 Let\'s get started! Execute your first rep with perfect form';
    }
    if (reps < 5) {
      return '💪 Great start! Keep the momentum going';
    }
    if (reps < 10) {
      return '🔥 You\'re crushing it! Keep up the pace';
    }
    if (reps < 15) {
      return '⚡ Fantastic effort! You\'re on fire';
    }
    if (reps >= 15) {
      return '🏆 Incredible! You\'re a machine!';
    }
    return '💯 Amazing work! Keep pushing';
  }
}

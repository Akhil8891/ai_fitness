import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert' as convert;

/// Firebase AI Service for managing AI Fitness data and Gemini AI integration
class FirebaseAiService {
  static final FirebaseAiService _instance = FirebaseAiService._internal();
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final GenerativeModel _geminiModel;
  
  // AI Configuration constants
  static const double minPoseConfidence = 0.5;
  static const int armRaiseAngleThreshold = 140;
  static const int squatDepthThreshold = 50;
  static const String aiModelVersion = '1.0';
  
  factory FirebaseAiService() {
    return _instance;
  }

  FirebaseAiService._internal();

  /// Initialize Gemini AI via Firebase AI
  Future<void> initializeGeminiAi() async {
    try {
      // Initialize Firebase AI with Google AI backend
      final firebaseAI = FirebaseAI.googleAI(auth: _auth);
      
      // Create Gemini model
      _geminiModel = firebaseAI.generativeModel(
        model: 'gemini-flash-lite-latest',
      );
      
      debugPrint('Firebase AI (Gemini) initialized successfully');
    } catch (e) {
      debugPrint('Error initializing Firebase AI: $e');
    }
  }

  /// Get AI-generated feedback using Gemini
  Future<String> generateAiFeedback({
    required String workoutType,
    required int reps,
    required double averageAngle,
    required String postureStatus,
  }) async {
    try {
      final prompt = '''You are an expert fitness coach. Based on the following workout metrics, 
      provide brief, actionable feedback for improvement:
      
      Workout Type: $workoutType
      Reps Completed: $reps
      Average Angle: ${averageAngle.toStringAsFixed(1)}°
      Current Posture Status: $postureStatus
      
      Provide a single sentence of practical improvement advice. Keep it under 20 words.''';
      
      final content = [Content.text(prompt)];
      final response = await _geminiModel.generateContent(content);
      
      return response.text ?? 'Great workout! Keep pushing!';
    } catch (e) {
      debugPrint('Error generating AI feedback: $e');
      return 'Great form! Continue your workout.';
    }
  }

  /// Get AI-powered posture correction suggestions
  Future<String> generatePostureCorrection({
    required String currentPosture,
    required double hipDistance,
    required bool isSitting,
  }) async {
    try {
      final prompt = '''As a fitness form expert, analyze this posture data and provide ONE specific correction:
      
      Current Status: $currentPosture
      Hip Width Distance: ${hipDistance.toStringAsFixed(1)}px
      Body Position: ${isSitting ? 'Seated' : 'Standing'}
      
      Respond with a single actionable correction in under 15 words.''';
      
      final content = [Content.text(prompt)];
      final response = await _geminiModel.generateContent(content);
      
      return response.text ?? 'Adjust your position';
    } catch (e) {
      debugPrint('Error generating posture correction: $e');
      return 'Adjust your form';
    }
  }

  /// Get AI-powered workout suggestions
  Future<String> generateWorkoutSuggestion({
    required String workoutType,
    required List<Map<String, dynamic>> recentWorkouts,
  }) async {
    try {
      final workoutSummary = recentWorkouts.map((w) => 
        '${w['type']}: ${w['reps']} reps'
      ).join(', ');
      
      final prompt = '''As a personal trainer, based on these recent workouts: $workoutSummary
      
      Suggest the next best workout to try. Respond with just the workout name (e.g., "Squats", "Push-ups").
      Keep response to 3 words maximum.''';
      
      final content = [Content.text(prompt)];
      final response = await _geminiModel.generateContent(content);
      
      return response.text ?? 'Burpees';
    } catch (e) {
      debugPrint('Error generating workout suggestion: $e');
      return 'Continue with current workout';
    }
  }

  /// Analyze food image using Gemini Vision
  /// Uses InlineDataPart for proper Firebase AI image handling
  Future<Map<String, dynamic>> analyzeFoodImage(String base64Image) async {
    try {
      // Decode base64 to get actual image bytes
      final Uint8List imageBytes = convert.base64Decode(base64Image);

      final prompt = TextPart('''You are an expert nutritionist and food analyst. Carefully examine this food image and provide accurate nutritional analysis.

IMPORTANT: Focus on what you actually see in the image. Do not guess or assume.

Provide ONLY a valid JSON response with NO markdown, NO code blocks, and NO extra text:
{
  "food_name": "exact name of the food item you see",
  "portion_size": "estimated portion in grams or standard serving",
  "confidence": 0.95,
  "calories": 120,
  "protein_g": 10,
  "carbs_g": 15,
  "fat_g": 5,
  "fiber_g": 2,
  "description": "detailed description of exactly what you observe in the image"
}''');

      // Create image part using InlineDataPart - the proper Firebase AI way
      final imagePart = InlineDataPart('image/jpeg', imageBytes);

      // Create content with text prompt and image
      final response = await _geminiModel.generateContent([
        Content.multi([prompt, imagePart]),
      ]);

      if (response.text != null) {
        // Extract JSON from response, removing markdown formatting if present
        String jsonText = response.text!.trim();

        debugPrint('Raw Gemini response: $jsonText');

        // Remove markdown code block formatting if present
        if (jsonText.startsWith('```json')) {
          jsonText = jsonText.substring(7); // Remove ```json
        }
        if (jsonText.startsWith('```')) {
          jsonText = jsonText.substring(3); // Remove ```
        }
        if (jsonText.endsWith('```')) {
          jsonText = jsonText.substring(0, jsonText.length - 3);
        }
        jsonText = jsonText.trim();

        debugPrint('Cleaned JSON: $jsonText');

        // Parse JSON - handle both int and double values
        final foodJson = convert.jsonDecode(jsonText);
        return {
          'success': true,
          'food_name': foodJson['food_name'] ?? 'Unknown Food',
          'portion_size': foodJson['portion_size'] ?? 'N/A',
          'confidence': _toDouble(foodJson['confidence'] ?? 0),
          'calories': _toInt(foodJson['calories'] ?? 0),
          'protein': _toInt(foodJson['protein_g'] ?? 0),
          'carbs': _toInt(foodJson['carbs_g'] ?? 0),
          'fat': _toInt(foodJson['fat_g'] ?? 0),
          'fiber': _toInt(foodJson['fiber_g'] ?? 0),
          'description': foodJson['description'] ?? 'No description',
        };
      }

      return {'success': false, 'error': 'No response from Gemini'};
    } catch (e) {
      debugPrint('Error analyzing food image: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Generate a personalized diet plan using Gemini
  Future<Map<String, dynamic>> generatePersonalizedDietPlan({
    required String goal,
    int? dailyCalories,
    required List<String> dietaryPreferences,
    required List<String> allergies,
    required String activityLevel,
    int mealsPerDay = 4,
    int days = 3,
    double? heightCm,
    double? weightKg,
  }) async {
    try {
      final preferenceText = dietaryPreferences.isEmpty
          ? 'No specific preferences'
          : dietaryPreferences.join(', ');

      final allergyText = allergies.isEmpty ? 'No allergies reported' : allergies.join(', ');
      final hasBodyMetrics = heightCm != null && weightKg != null && heightCm > 0 && weightKg > 0;
      final bodyMetricsText = hasBodyMetrics
          ? 'Height: ${heightCm.toStringAsFixed(1)} cm | Weight: ${weightKg.toStringAsFixed(1)} kg'
          : 'Height/Weight not provided';
      final bmiText = hasBodyMetrics
          ? (weightKg / ((heightCm / 100) * (heightCm / 100))).toStringAsFixed(1)
          : 'N/A';
        final caloriesText = dailyCalories != null && dailyCalories > 0
          ? '$dailyCalories kcal'
          : 'Not provided (estimate from goal, body metrics, and activity level)';

      final prompt = '''You are a sports nutritionist. Create a practical meal plan the user can cook with minimal guesswork.

User Goal: $goal
    Daily Calories Target: $caloriesText
Dietary Preferences: $preferenceText
Allergies: $allergyText
Activity Level: $activityLevel
Body Metrics: $bodyMetricsText
BMI: $bmiText
Meals Per Day: $mealsPerDay
Days to Plan: $days

Rules:
- Keep meals realistic with common ingredients.
- Balance macros for energy and recovery.
- Respect allergies and preferences strictly.
- Use body metrics (height/weight/BMI) to personalize calories and macro split when available.
- If calorie target is not provided, calculate a reasonable target and return it in target_calories.
- Include hydration and snack guidance.
- Keep instructions short (<= 18 words each).

Return JSON ONLY (no markdown, no code fences) with this exact shape:
{
  "target_calories": 2200,
  "macros": {"protein_g": 160, "carbs_g": 230, "fat_g": 70, "fiber_g": 30},
  "daily_breakdown": [
    {
      "day": 1,
      "meals": [
        {"name": "Greek yogurt bowl", "calories": 420, "protein_g": 35, "carbs_g": 45, "fat_g": 12, "description": "Greek yogurt, berries, chia"}
      ],
      "snacks": ["Apple + peanut butter"],
      "hydration_tips": "3L water, add electrolytes after workouts"
    }
  ],
  "shopping_list": ["oats", "chicken breast", "greens", "eggs"],
  "notes": "Adjust carbs around training days"
}''';

      final content = [Content.text(prompt)];
      final response = await _geminiModel.generateContent(content);

      if (response.text == null) {
        return {
          'success': false,
          'error': 'No response from Gemini',
        };
      }

      var jsonText = response.text!.trim();

      // Strip any accidental markdown fences
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final decoded = convert.jsonDecode(jsonText) as Map<String, dynamic>;

      final macros = decoded['macros'] as Map<String, dynamic>? ?? {};
      final rawDays = decoded['daily_breakdown'] as List<dynamic>? ?? [];

      final parsedDays = rawDays.map<Map<String, dynamic>>((day) {
        final map = day is Map ? Map<dynamic, dynamic>.from(day) : <dynamic, dynamic>{};
        final meals = map['meals'] as List<dynamic>? ?? [];
        return {
          'day': _toInt(map['day'] ?? 1),
          'meals': meals.map((meal) {
            final mealMap = meal as Map<dynamic, dynamic>;
            return {
              'name': mealMap['name'] ?? 'Meal',
              'calories': _toInt(mealMap['calories'] ?? 0),
              'protein': _toInt(mealMap['protein_g'] ?? mealMap['protein'] ?? 0),
              'carbs': _toInt(mealMap['carbs_g'] ?? mealMap['carbs'] ?? 0),
              'fat': _toInt(mealMap['fat_g'] ?? mealMap['fat'] ?? 0),
              'description': mealMap['description'] ?? '',
            };
          }).toList(),
          'snacks': (map['snacks'] as List<dynamic>? ?? []).map((s) => s.toString()).toList(),
          'hydration': map['hydration_tips'] ?? map['hydration'] ?? '',
        };
      }).toList();

      return {
        'success': true,
        'plan': {
          'targetCalories': _toInt(decoded['target_calories'] ?? dailyCalories ?? 0),
          'macros': {
            'protein': _toInt(macros['protein_g'] ?? macros['protein'] ?? 0),
            'carbs': _toInt(macros['carbs_g'] ?? macros['carbs'] ?? 0),
            'fat': _toInt(macros['fat_g'] ?? macros['fat'] ?? 0),
            'fiber': _toInt(macros['fiber_g'] ?? macros['fiber'] ?? 0),
          },
          'days': parsedDays,
          'shoppingList': (decoded['shopping_list'] as List<dynamic>? ?? [])
              .map((item) => item.toString())
              .toList(),
          'notes': decoded['notes'] ?? '',
        },
      };
    } catch (e) {
      debugPrint('Error generating diet plan: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Helper method to convert values to double
  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // Helper method to convert values to int
  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  /// Get AI configuration (uses constants instead of Remote Config)
  Map<String, dynamic> getAiConfig() {
    return {
      'poseDetectionEnabled': true,
      'repCountingEnabled': true,
      'postureFeedbackEnabled': true,
      'minPoseConfidence': minPoseConfidence,
      'armRaiseAngleThreshold': armRaiseAngleThreshold,
      'squatDepthThreshold': squatDepthThreshold,
      'aiModelVersion': aiModelVersion,
    };
  }

  /// Save workout session to Firestore
  Future<String> saveWorkoutSession({
    required String workoutType,
    required int reps,
    required Duration duration,
    required double averageAngle,
    required bool wasSuccessful,
    required List<String> feedback,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final workoutData = {
        'userId': userId,
        'workoutType': workoutType,
        'reps': reps,
        'duration': duration.inSeconds,
        'averageAngle': averageAngle,
        'wasSuccessful': wasSuccessful,
        'feedback': feedback,
        'timestamp': FieldValue.serverTimestamp(),
        'date': Timestamp.fromDate(DateTime.now()),
      };

      final docRef = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .add(workoutData);

      debugPrint('Workout session saved: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      debugPrint('Error saving workout session: $e');
      rethrow;
    }
  }

  /// Get user's workout history
  Future<List<Map<String, dynamic>>> getWorkoutHistory({int limit = 10}) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('Error getting workout history: $e');
      return [];
    }
  }

  /// Get workout statistics for the user
  Future<Map<String, dynamic>> getWorkoutStats() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'totalWorkouts': 0,
          'totalReps': 0,
          'totalDuration': 0,
          'successRate': 0.0,
          'averageAngle': 0.0,
        };
      }

      int totalWorkouts = snapshot.docs.length;
      int totalReps = 0;
      int totalDuration = 0;
      int successCount = 0;
      double totalAngle = 0.0;

      for (var doc in snapshot.docs) {
        totalReps += doc['reps'] as int? ?? 0;
        totalDuration += doc['duration'] as int? ?? 0;
        if (doc['wasSuccessful'] as bool? ?? false) {
          successCount++;
        }
        totalAngle += doc['averageAngle'] as double? ?? 0.0;
      }

      return {
        'totalWorkouts': totalWorkouts,
        'totalReps': totalReps,
        'totalDuration': totalDuration,
        'successRate': (successCount / totalWorkouts * 100).toStringAsFixed(1),
        'averageAngle': (totalAngle / totalWorkouts).toStringAsFixed(1),
      };
    } catch (e) {
      debugPrint('Error getting workout stats: $e');
      return {
        'totalWorkouts': 0,
        'totalReps': 0,
        'totalDuration': 0,
        'successRate': '0.0',
        'averageAngle': '0.0',
      };
    }
  }

  /// Save AI-generated feedback for a workout using Gemini
  Future<void> saveAiFeedback({
    required String workoutId,
    required String workoutType,
    required int reps,
    required double averageAngle,
    required String postureStatus,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Generate AI feedback using Gemini
      final feedbackMessage = await generateAiFeedback(
        workoutType: workoutType,
        reps: reps,
        averageAngle: averageAngle,
        postureStatus: postureStatus,
      );

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .doc(workoutId)
          .collection('aiFeedback')
          .add({
        'type': 'form',
        'message': feedbackMessage,
        'workoutType': workoutType,
        'reps': reps,
        'angle': averageAngle,
        'status': postureStatus,
        'timestamp': FieldValue.serverTimestamp(),
      });

      debugPrint('AI feedback saved for workout: $workoutId');
    } catch (e) {
      debugPrint('Error saving AI feedback: $e');
    }
  }

  /// Get AI feedback for a workout
  Future<List<Map<String, dynamic>>> getAiFeedback(String workoutId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workouts')
          .doc(workoutId)
          .collection('aiFeedback')
          .orderBy('timestamp', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      debugPrint('Error getting AI feedback: $e');
      return [];
    }
  }

  /// Update user's AI preferences
  Future<void> updateAiPreferences({
    required bool enablePoseDetection,
    required bool enableRepCounting,
    required bool enablePostureFeedback,
    required double minPoseConfidence,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      await _firestore.collection('users').doc(userId).update({
        'aiPreferences': {
          'enablePoseDetection': enablePoseDetection,
          'enableRepCounting': enableRepCounting,
          'enablePostureFeedback': enablePostureFeedback,
          'minPoseConfidence': minPoseConfidence,
        },
      });

      debugPrint('AI preferences updated');
    } catch (e) {
      debugPrint('Error updating AI preferences: $e');
    }
  }

  /// Get user's AI preferences
  Future<Map<String, dynamic>> getAiPreferences() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final doc = await _firestore.collection('users').doc(userId).get();
      
      if (!doc.exists) {
        return {
          'enablePoseDetection': true,
          'enableRepCounting': true,
          'enablePostureFeedback': true,
          'minPoseConfidence': 0.5,
        };
      }

      final data = doc.data() ?? {};
      return data['aiPreferences'] ?? {
        'enablePoseDetection': true,
        'enableRepCounting': true,
        'enablePostureFeedback': true,
        'minPoseConfidence': 0.5,
      };
    } catch (e) {
      debugPrint('Error getting AI preferences: $e');
      return {
        'enablePoseDetection': true,
        'enableRepCounting': true,
        'enablePostureFeedback': true,
        'minPoseConfidence': 0.5,
      };
    }
  }

  /// Log AI model performance metrics
  Future<void> logAiMetrics({
    required String metricType,
    required double value,
    required String model,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _firestore
          .collection('ai_metrics')
          .add({
        'userId': userId,
        'metricType': metricType,
        'value': value,
        'model': model,
        'timestamp': FieldValue.serverTimestamp(),
      });

      debugPrint('AI metric logged: $metricType = $value');
    } catch (e) {
      debugPrint('Error logging AI metrics: $e');
    }
  }

  /// Check if AI features are available for user
  Future<bool> isAiFeaturesAvailable() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final doc = await _firestore.collection('users').doc(userId).get();
      
      if (!doc.exists) {
        return true; // Enable by default for new users
      }

      return doc.data()?['aiFeatureEnabled'] ?? true;
    } catch (e) {
      debugPrint('Error checking AI features availability: $e');
      return false;
    }
  }
}

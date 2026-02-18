import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../services/ai_feedback_service.dart';

/// AI-powered workout screen with real-time body detection and feedback
class AiWorkoutScreen extends StatefulWidget {
  final String? workoutType;
  final double? goalHeight; // cm
  final double? goalWeight; // kg
  final int? goalType; // 1 = Fat Loss, 2 = Muscle
  
  const AiWorkoutScreen({
    super.key,
    this.workoutType,
    this.goalHeight,
    this.goalWeight,
    this.goalType,
  });

  @override
  State<AiWorkoutScreen> createState() => _AiWorkoutScreenState();
}

class _AiWorkoutScreenState extends State<AiWorkoutScreen> {
  static const int _repCooldownMs = 800; // Minimum time between counted reps
  // Camera setup
  CameraController? _controller;
  PoseDetector? _poseDetector;
  bool _isBusy = false;
  bool _isFrontCamera = true;
  List<CameraDescription> _availableCameras = [];
  List<Pose> _detectedPoses = [];
  DateTime? _lastFrameProcessedTime;

  // Fitness profile from goal setting
  late double _goalHeight; // cm
  late double _goalWeight; // kg
  late int _goalType; // 1 = Fat Loss, 2 = Muscle
  double? _calculatedBmi;
  String _bmiCategory = '';

  // Workout tracking
  int _reps = 0;
  Color _statusColor = Colors.white;
  double _formScore = 0.0; // 0-100 form quality score
  bool _isWorkoutActive = false;
  DateTime? _lastRepTime; // Track time of last counted rep
  bool _hasReachedStartPosition = false; // Ensures full movement cycle before counting
  
  // Workout types and detection
  String _selectedWorkout = "PUSH_UP";
  

  
  // Timing
  DateTime? _sessionStartTime;
  double _caloriesBurned = 0.0;
  int _lastCaloriesReps = 0; // Reps already included in calorie calculation
  
  // Advanced metrics
  final List<double> _formScores = [];
  bool _showPoseSkeleton = true;
  
  // AI Feedback
  String _currentFeedback = '🚀 Ready to start your workout!';
  final List<String> _feedbackHistory = [];
  DateTime? _lastFeedbackTime;

  @override
  void initState() {
    super.initState();
    _selectedWorkout = widget.workoutType ?? "PUSH_UP";
    _goalHeight = widget.goalHeight ?? 170.0;
    _goalWeight = widget.goalWeight ?? 70.0;
    _goalType = widget.goalType ?? 1;
    
    // Calculate BMI and category
    _calculateBmiCategory();
    
    // Set personalized initial feedback based on goal
    _currentFeedback = _getPersonalizedInitialFeedback();
    
    _sessionStartTime = DateTime.now();
    _initializePoseDetector();
    _initializeCamera();
    _startTimeUpdater();
  }

  /// Calculate BMI and determine category
  void _calculateBmiCategory() {
    double heightM = _goalHeight / 100;
    _calculatedBmi = _goalWeight / (heightM * heightM);
    
    if (_calculatedBmi! < 18.5) {
      _bmiCategory = 'Underweight';
    } else if (_calculatedBmi! < 24.9) {
      _bmiCategory = 'Optimal';
    } else if (_calculatedBmi! < 29.9) {
      _bmiCategory = 'Overweight';
    } else {
      _bmiCategory = 'Critical';
    }
  }

  /// Get personalized initial feedback based on fitness goal & BMI
  String _getPersonalizedInitialFeedback() {
    String goalDescription = _goalType == 1 ? 'Fat Loss' : 'Muscle Gain';
    String bmiNote = _bmiCategory == 'Optimal' 
        ? 'You\'re in great shape! Focus on consistency.' 
        : _bmiCategory == 'Overweight' 
            ? 'Great choice starting now! Stay consistent.' 
            : _bmiCategory == 'Underweight'
                ? 'Build strength with proper nutrition too!'
                : 'No excuses - let\'s get to work!';
    return '🎯 $goalDescription • $_bmiCategory BMI\n$bmiNote';
  }

  /// Generate personalized workout recommendations based on fitness profile
  String getPersonalizedWorkoutTip() {
    String goalTip = '';
    String bmiBased = '';

    // Goal-based tips
    if (_goalType == 1) {
      // Fat Loss goal
      goalTip = _selectedWorkout == 'BURPEE'
          ? '💪 BURPEES for Max Calorie Burn - High Intensity, Full Body!'
          : '🔥 Keep high reps, shorter rest. Target 3+ sets of 15+ reps.';
    } else {
      // Muscle Gain goal
      goalTip = _selectedWorkout == 'PUSH_UP'
          ? '💪 PUSH-UPS for Chest & Arms - Lower reps, perfect form is KEY!'
          : '🎯 Focus on controlled movement. Aim for 3-4 sets of 8-12 reps.';
    }

    // BMI-based recommendations
    if (_bmiCategory == 'Underweight') {
      bmiBased = '\n🥗 Eat 500+ extra calories daily for muscle building.';
    } else if (_bmiCategory == 'Overweight') {
      bmiBased = '\n🏃 Combine with light cardio between sets.';
    } else if (_bmiCategory == 'Critical') {
      bmiBased = '\n⚠️ Start slow, perfect your form. Build consistency.';
    }

    return goalTip + bmiBased;
  }


  void _startTimeUpdater() {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _caloriesBurned = _calculateAccurateCalories();
        });
      }
      if (mounted) {
        _startTimeUpdater();
      }
    });
  }

  String _getElapsedTimeText() {
    if (_sessionStartTime == null) return '00:00';
    final duration = DateTime.now().difference(_sessionStartTime!);
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Calculate calories burned based on workout type, reps, form score, and time
  double _calculateAccurateCalories() {
    if (_sessionStartTime == null) return 0.0;

    // Special case: plank uses time-based calories (no reps)
    if (_selectedWorkout == 'PLANK') {
      final elapsedSeconds = DateTime.now().difference(_sessionStartTime!).inSeconds;
      final elapsedMinutes = elapsedSeconds / 60;

      double baseCaloriesPerMin = 5.0; // Moderate intensity hold
      double formQualityFactor = (_formScore / 100).clamp(0.0, 1.0);

      final totalCalories = baseCaloriesPerMin * elapsedMinutes * formQualityFactor;
      return totalCalories;
    }

    // For rep-based workouts, add calories only when new reps are completed
    final int totalReps = _reps;
    final int newReps = totalReps - _lastCaloriesReps;
    
    // Per-rep calories by workout type
    double caloriesPerRep;
    switch (_selectedWorkout) {
      case 'PUSH_UP':
        caloriesPerRep = 0.45;
        break;
      case 'SQUAT':
        caloriesPerRep = 0.6;
        break;
      case 'BURPEE':
        caloriesPerRep = 1.0;
        break;
      case 'JUMPING_JACK':
        caloriesPerRep = 0.35;
        break;
      case 'BICEP_CURL':
        caloriesPerRep = 0.25;
        break;
      case 'LUNGE':
        caloriesPerRep = 0.6;
        break;
      default:
        caloriesPerRep = 0.5;
    }

    // Scale calories by current form quality (bad form = little/no calories)
    double formQualityFactor;
    if (_formScore >= 90) {
      formQualityFactor = 1.0;
    } else if (_formScore >= 75) {
      formQualityFactor = 0.8;
    } else if (_formScore >= 60) {
      formQualityFactor = 0.5;
    } else {
      formQualityFactor = 0.0; // Very poor form → no calorie credit
    }

    // DEBUG LOGGING
    if (newReps > 0 || _formScore > 0) {
      debugPrint('💪 CALORIES_DEBUG: Workout=$_selectedWorkout | TotalReps=$totalReps | NewReps=$newReps | FormScore=${_formScore.toStringAsFixed(1)}% | Factor=$formQualityFactor | CalPerRep=$caloriesPerRep');
    }

    if (newReps <= 0) {
      if (_formScore > 0) {
        debugPrint('⚠️ No new reps counted. TotalReps=$totalReps, LastCaloriesReps=$_lastCaloriesReps, FormScore=${_formScore.toStringAsFixed(1)}%');
      }
      return _caloriesBurned;
    }

    final addedCalories = newReps * caloriesPerRep * formQualityFactor;
    _lastCaloriesReps = totalReps;
    final updatedTotal = _caloriesBurned + addedCalories;
    
    debugPrint('✅ CALORIES_ADDED: +${addedCalories.toStringAsFixed(2)} cal ($newReps reps × ${caloriesPerRep.toStringAsFixed(2)} per rep × ${formQualityFactor}x form) = ${updatedTotal.toStringAsFixed(2)} total');

    return updatedTotal;
  }

  Future<void> _initializePoseDetector() async {
    try {
      debugPrint('🚀 Initializing AI Pose Detector...');
      final options = PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      );
      _poseDetector = PoseDetector(options: options);
      debugPrint('✅ AI Pose Detector initialized');
    } catch (e) {
      debugPrint("❌ Pose detector error: $e");
      _showSnackbar("Error initializing pose detector: $e");
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _availableCameras = await availableCameras();
      final camera = _isFrontCamera
          ? _availableCameras.firstWhere(
              (c) => c.lensDirection == CameraLensDirection.front,
              orElse: () => _availableCameras.first,
            )
          : _availableCameras.firstWhere(
              (c) => c.lensDirection == CameraLensDirection.back,
              orElse: () => _availableCameras.first,
            );

      if (_controller != null) {
        await _controller!.dispose();
      }

      _controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );

      await _controller!.initialize();
      if (!mounted) return;

      _controller!.startImageStream(_processImage);
      setState(() {});
    } catch (e) {
      debugPrint("❌ Camera Error: $e");
      _showSnackbar("Camera initialization failed");
    }
  }

  Future<void> _switchCamera() async {
    _isFrontCamera = !_isFrontCamera;
    await _initializeCamera();
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isBusy || _poseDetector == null) return;

    // Throttle processing to reduce lag (process at most ~8 frames/second)
    final now = DateTime.now();
    if (_lastFrameProcessedTime != null &&
        now.difference(_lastFrameProcessedTime!).inMilliseconds < 120) {
      return;
    }
    _lastFrameProcessedTime = now;
    _isBusy = true;

    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final Size imageSize = Size(image.width.toDouble(), image.height.toDouble());

      final InputImageRotation imageRotation = Platform.isAndroid
          ? InputImageRotationValue.fromRawValue(_controller!.description.sensorOrientation) ?? InputImageRotation.rotation0deg
          : InputImageRotation.rotation0deg;

      final InputImageFormat inputImageFormat = Platform.isAndroid
          ? InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21
          : InputImageFormat.bgra8888;

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: imageSize,
          rotation: imageRotation,
          format: inputImageFormat,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );

      final poses = await _poseDetector!.processImage(inputImage);

      if (mounted) {
        setState(() {
          _detectedPoses = poses;
        });

        if (poses.isNotEmpty) {
          await _analyzeWorkoutForm(poses.first);
        } else {
          setState(() {
            _statusColor = Colors.orangeAccent;
            _formScore = 0.0;
          });
        }
      }
    } catch (e) {
      debugPrint("❌ Pose processing error: $e");
    } finally {
      _isBusy = false;
    }
  }

  Future<void> _analyzeWorkoutForm(Pose pose) async {
    try {
      final landmarks = pose.landmarks;
      if (landmarks.isEmpty) {
        setState(() {
          _statusColor = Colors.redAccent;
          _formScore = 0.0;
        });
        return;
      }

      // Analyze based on selected workout
      _analyzeWorkoutSpecific(landmarks);
    } catch (e) {
      debugPrint('❌ Form analysis error: $e');
    }
  }

  void _analyzeWorkoutSpecific(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    double formScore = 75.0; // Base form score
    
    try {
      switch (_selectedWorkout) {
        case "PUSH_UP":
          _analyzePushUp(landmarks, formScore);
          break;
        case "SQUAT":
          _analyzeSquat(landmarks);
          break;
        case "PLANK":
          _analyzePlank(landmarks);
          break;
        case "JUMPING_JACK":
          _analyzeJumpingJack(landmarks);
          break;
        case "BICEP_CURL":
          _analyzeBicepCurl(landmarks);
          break;
        case "LUNGES":
          _analyzeLunges(landmarks);
          break;
        default:
          break;
      }
    } catch (e) {
      debugPrint('Analysis error: $e');
    }
  }

  void _analyzePushUp(Map<PoseLandmarkType, PoseLandmark> landmarks, double baseFormScore) {
    final leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = landmarks[PoseLandmarkType.rightShoulder];
    final leftElbow = landmarks[PoseLandmarkType.leftElbow];
    final rightElbow = landmarks[PoseLandmarkType.rightElbow];
    final leftWrist = landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = landmarks[PoseLandmarkType.rightWrist];
    final leftHip = landmarks[PoseLandmarkType.leftHip];
    final rightHip = landmarks[PoseLandmarkType.rightHip];

    if (leftShoulder == null || rightShoulder == null || leftElbow == null || 
        rightElbow == null || leftWrist == null || rightWrist == null ||
        leftHip == null || rightHip == null) {
      setState(() {
        _statusColor = Colors.redAccent;
        _currentFeedback = '📱 Move into frame for detection';
      });
      return;
    }

    // Calculate arm angles
    double leftArmAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
    double rightArmAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);
    double avgArmAngle = (leftArmAngle + rightArmAngle) / 2;

    // Check body alignment
    double shoulderToHipDistance = ((leftShoulder.y - leftHip.y).abs() + 
                                   (rightShoulder.y - rightHip.y).abs()) / 2;

    double formScore = baseFormScore;

    final bool goodAlignment = shoulderToHipDistance > 20 && shoulderToHipDistance < 80;

    // Evaluate form and enforce full cycle: DOWN (bent) -> UP (extended)
    if (avgArmAngle < 90 && goodAlignment) {
      // Bottom position (down phase)
      _hasReachedStartPosition = true;
      formScore += 10;
      setState(() {
        _statusColor = Colors.lightGreenAccent;
      });
    } else if (avgArmAngle > 130 && goodAlignment) {
      formScore += 15; // Full extension
      // Only count rep if user previously reached the bottom position
      if (_hasReachedStartPosition) {
        final now = DateTime.now();
        if (_lastRepTime == null || now.difference(_lastRepTime!).inMilliseconds > _repCooldownMs) {
          _hasReachedStartPosition = false;
          _lastRepTime = now;
          _reps++;
          _updateFeedback(
            feedback: 'Rep $_reps completed! ✅',
            isRepCompletion: true,
          );
        }
      }
      setState(() {
        _statusColor = Colors.greenAccent;
      });
    } else if (avgArmAngle > 90) {
      formScore += 5;
      setState(() {
        _statusColor = Colors.orangeAccent;
        _isWorkoutActive = false;
      });
    } else if (avgArmAngle > 45) {
      formScore += 10;
      setState(() {
        _statusColor = Colors.lightGreenAccent;
        _isWorkoutActive = false;
      });
    } else {
      formScore -= 10;
      setState(() {
        _statusColor = Colors.redAccent;
        _isWorkoutActive = false;
        _hasReachedStartPosition = false;
      });
    }

    // Check spine alignment
    if (shoulderToHipDistance > 20 && shoulderToHipDistance < 80) {
      formScore += 10;
    } else if (shoulderToHipDistance > 80) {
      formScore -= 15;
    }

    setState(() {
      _formScore = formScore.clamp(0, 100);
      _formScores.add(_formScore);
      if (_formScores.length > 10) _formScores.removeAt(0);
    });
    
    // Generate real-time feedback
    _updateFeedback(
      feedback: AIFeedbackService.generatePushUpFeedback(
        leftArmAngle: leftArmAngle,
        rightArmAngle: rightArmAngle,
        shoulderToHipDistance: shoulderToHipDistance,
        reps: _reps,
        formScore: _formScore,
      ),
    );
  }

  void _analyzeSquat(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    final leftHip = landmarks[PoseLandmarkType.leftHip];
    final rightHip = landmarks[PoseLandmarkType.rightHip];
    final leftKnee = landmarks[PoseLandmarkType.leftKnee];
    final rightKnee = landmarks[PoseLandmarkType.rightKnee];
    final leftAnkle = landmarks[PoseLandmarkType.leftAnkle];
    final rightAnkle = landmarks[PoseLandmarkType.rightAnkle];

    if (leftHip == null || rightHip == null || leftKnee == null || rightKnee == null) return;

    double leftKneeAngle = _calculateAngle(leftHip, leftKnee, leftAnkle ?? leftKnee);
    double rightKneeAngle = _calculateAngle(rightHip, rightKnee, rightAnkle ?? rightKnee);
    double avgKneeAngle = (leftKneeAngle + rightKneeAngle) / 2;

    double formScore = 75.0;

    if (avgKneeAngle > 160) {
      // Standing tall = start position
      _hasReachedStartPosition = true;
      setState(() {
        _statusColor = Colors.blueAccent;
      });
    } else if (avgKneeAngle < 85) {
      formScore += 25; // Deep squat
      // Only count rep when coming from full standing position
      if (_hasReachedStartPosition) {
        final now = DateTime.now();
        if (_lastRepTime == null || now.difference(_lastRepTime!).inMilliseconds > _repCooldownMs) {
          _hasReachedStartPosition = false;
          _lastRepTime = now;
          _reps++;
          _updateFeedback(
            feedback: 'Rep $_reps completed! ✅',
            isRepCompletion: true,
          );
        }
      }
      setState(() {
        _statusColor = Colors.greenAccent;
      });
    } else if (avgKneeAngle < 110) {
      formScore += 15;
      setState(() {
        _statusColor = Colors.orangeAccent;
        _isWorkoutActive = false;
      });
    } else {
      setState(() {
        _statusColor = Colors.blueAccent;
        _isWorkoutActive = false;
        _hasReachedStartPosition = false;
      });
    }

    setState(() {
      _formScore = formScore.clamp(0, 100);
      _formScores.add(_formScore);
      if (_formScores.length > 10) _formScores.removeAt(0);
    });
    
    // Generate real-time feedback
    _updateFeedback(
      feedback: AIFeedbackService.generateSquatFeedback(
        leftKneeAngle: leftKneeAngle,
        rightKneeAngle: rightKneeAngle,
        formScore: _formScore,
        reps: _reps,
      ),
    );
  }

  void _analyzePlank(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    final leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
    final leftHip = landmarks[PoseLandmarkType.leftHip];

    if (leftShoulder == null || leftHip == null) return;

    double bodyAlignment = (leftShoulder.y - leftHip.y).abs();
    int secondsHeld = _isWorkoutActive ? DateTime.now().difference(_sessionStartTime!).inSeconds : 0;

    if (bodyAlignment < 50) {
      setState(() {
        _statusColor = Colors.greenAccent;
        _formScore = 95.0;
        if (!_isWorkoutActive) {
          _isWorkoutActive = true;
        }
      });
    } else if (bodyAlignment < 100) {
      setState(() {
        _statusColor = Colors.orangeAccent;
        _formScore = 70.0;
      });
    } else {
      setState(() {
        _statusColor = Colors.redAccent;
        _formScore = 40.0;
      });
    }
    
    // Generate real-time feedback
    _updateFeedback(
      feedback: AIFeedbackService.generatePlankFeedback(
        bodyAlignment: bodyAlignment,
        formScore: _formScore,
        secondsHeld: secondsHeld,
      ),
    );
  }

  void _analyzeJumpingJack(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    final leftWrist = landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = landmarks[PoseLandmarkType.rightWrist];
    final nose = landmarks[PoseLandmarkType.nose];

    if (leftWrist == null || rightWrist == null || nose == null) return;

    double wristHeight = max(leftWrist.y, rightWrist.y);
    double noseHeight = nose.y;

    // Arms down (near body) = start position
    if (wristHeight > noseHeight - 20) {
      _hasReachedStartPosition = true;
      setState(() {
        _statusColor = Colors.blueAccent;
        _formScore = 60.0;
      });
    } else if (wristHeight < noseHeight - 100) {
      // Only count rep with EXCELLENT form (arms raised very high)
      if (wristHeight < noseHeight - 180 && _hasReachedStartPosition) {
        // Rep completed - check if enough time has passed since last rep
        final now = DateTime.now();
        if (_lastRepTime == null || now.difference(_lastRepTime!).inMilliseconds > _repCooldownMs) {
          _hasReachedStartPosition = false;
          _lastRepTime = now;
          _reps++;
          _updateFeedback(
            feedback: 'Rep $_reps completed! ✅',
            isRepCompletion: true,
          );
        }
        setState(() {
          _statusColor = Colors.greenAccent;
          _formScore = 90.0;
        });
      } else if (wristHeight >= noseHeight - 150) {
        setState(() {
          _statusColor = Colors.redAccent;
          _formScore = 50.0;
          _isWorkoutActive = false;
        });
      }
    } else {
      setState(() {
        _statusColor = Colors.blueAccent;
        _formScore = 60.0;
        _isWorkoutActive = false;
      });
    }
    
    // Generate real-time feedback
    _updateFeedback(
      feedback: AIFeedbackService.generateJumpingJackFeedback(
        wristHeight: wristHeight,
        noseHeight: noseHeight,
        reps: _reps,
        formScore: _formScore,
      ),
    );
  }

  void _analyzeBicepCurl(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    final leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = landmarks[PoseLandmarkType.rightShoulder];
    final rightElbow = landmarks[PoseLandmarkType.rightElbow];
    final leftElbow = landmarks[PoseLandmarkType.leftElbow];
    final leftWrist = landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = landmarks[PoseLandmarkType.rightWrist];
    final leftHip = landmarks[PoseLandmarkType.leftHip];
    final rightHip = landmarks[PoseLandmarkType.rightHip];

    if (leftShoulder == null || rightShoulder == null || leftElbow == null || rightElbow == null || leftWrist == null || rightWrist == null) {
      setState(() {
        _statusColor = Colors.redAccent;
        _formScore = 35.0;
      });
      _updateFeedback(feedback: '⚠️ Keep both arms in camera view. Single-hand curls are not counted.');
      return;
    }

    final double leftBicepAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
    final double rightBicepAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);
    final double bicepAngle = (leftBicepAngle + rightBicepAngle) / 2;
    final double shoulderWidth = (leftShoulder.x - rightShoulder.x).abs().clamp(20.0, 220.0);
    final double elbowTorsoDistance = leftHip != null
        ? (leftElbow.x - leftHip.x).abs()
        : (leftElbow.x - leftShoulder.x).abs();
    final double rightElbowTorsoDistance = rightHip != null
        ? (rightElbow.x - rightHip.x).abs()
        : (rightElbow.x - rightShoulder.x).abs();
    final bool elbowTooHigh = leftElbow.y < leftShoulder.y - (shoulderWidth * 0.12);
    final bool rightElbowTooHigh = rightElbow.y < rightShoulder.y - (shoulderWidth * 0.12);
    final bool elbowTooFarFromBody = elbowTorsoDistance > (shoulderWidth * 0.75);
    final bool rightElbowTooFarFromBody = rightElbowTorsoDistance > (shoulderWidth * 0.75);
    final bool wristSwingingWide = (leftWrist.x - leftElbow.x).abs() > (shoulderWidth * 0.95);
    final bool rightWristSwingingWide = (rightWrist.x - rightElbow.x).abs() > (shoulderWidth * 0.95);
    final bool leftHasStrictForm = !elbowTooHigh && !elbowTooFarFromBody && !wristSwingingWide;
    final bool rightHasStrictForm = !rightElbowTooHigh && !rightElbowTooFarFromBody && !rightWristSwingingWide;
    final bool hasStrictForm = leftHasStrictForm && rightHasStrictForm;
    final bool bothExtended = leftBicepAngle > 150 && rightBicepAngle > 150;
    final bool bothContracted = leftBicepAngle < 55 && rightBicepAngle < 55;

    debugPrint('💪 BICEP_CURL_DEBUG: L=${leftBicepAngle.toStringAsFixed(1)}° R=${rightBicepAngle.toStringAsFixed(1)}° | HasReachedStart=$_hasReachedStartPosition | Reps=$_reps | StrictForm=$hasStrictForm');

    if (bothExtended) {
      // Both arms fully extended = start position
      _hasReachedStartPosition = hasStrictForm;
      setState(() {
        _statusColor = hasStrictForm ? Colors.blueAccent : Colors.redAccent;
        _formScore = hasStrictForm ? 78.0 : 45.0;
      });
      debugPrint('📍 BOTH EXTENDED detected → ReachStart=$_hasReachedStartPosition, FormScore=${_formScore.toStringAsFixed(1)}%');
    } else if (bothContracted) {
      // Both arms fully contracted - count rep only if came from proper extension
      debugPrint('💪 BOTH CONTRACTED (angles < 55°) | HasReachedStart=$_hasReachedStartPosition | StrictForm=$hasStrictForm');
      if (_hasReachedStartPosition && hasStrictForm) {
        final now = DateTime.now();
        final timeSinceLastRep = _lastRepTime != null ? now.difference(_lastRepTime!).inMilliseconds : 9999;
        debugPrint('⏱️ Time check: timeSinceLastRep=$timeSinceLastRep ms, cooldown=$_repCooldownMs ms');
        if (_lastRepTime == null || timeSinceLastRep > _repCooldownMs) {
          _hasReachedStartPosition = false;
          _lastRepTime = now;
          _reps++;
          debugPrint('✅✅✅ REP COUNTED! Now at $_reps total reps');
          _updateFeedback(
            feedback: 'Rep $_reps completed! ✅',
            isRepCompletion: true,
          );
        } else {
          debugPrint('⏳ Cooldown active, skipping rep count');
        }
      } else if (!hasStrictForm) {
        _updateFeedback(feedback: '⚠️ Keep both elbows fixed near torso. Only strict 2-arm reps count.');
      } else {
        debugPrint('❌ Skipped: HasReachedStart=false (must extend first)');
      }
      setState(() {
        _statusColor = hasStrictForm ? Colors.greenAccent : Colors.redAccent;
        _formScore = hasStrictForm ? 92.0 : 42.0;
      });
      debugPrint('✅ BOTH FULL CONTRACTION: FormScore=${_formScore.toStringAsFixed(1)}%');
    } else if ((leftBicepAngle < 55 && rightBicepAngle >= 55) || (rightBicepAngle < 55 && leftBicepAngle >= 55)) {
      setState(() {
        _statusColor = Colors.redAccent;
        _formScore = 45.0;
      });
      _updateFeedback(feedback: '⚠️ Single-arm curl detected. Use both arms together for counted reps.');
      debugPrint('❌ SINGLE-ARM contraction detected: rep not counted');
    } else if (bicepAngle < 100) {
      // Mid-range movement
      setState(() {
        _statusColor = hasStrictForm ? Colors.orangeAccent : Colors.redAccent;
        _formScore = hasStrictForm ? 75.0 : 50.0;
      });
      debugPrint('📊 MID-RANGE (55-100°): FormScore=${_formScore.toStringAsFixed(1)}%');
    } else {
      // Partial flexion
      setState(() {
        _statusColor = hasStrictForm ? Colors.yellowAccent : Colors.redAccent;
        _formScore = hasStrictForm ? 65.0 : 48.0;
      });
      debugPrint('⚠️ PARTIAL FLEX (100-150°): FormScore=${_formScore.toStringAsFixed(1)}%');
    }
    
    // Generate real-time feedback
    _updateFeedback(
      feedback: AIFeedbackService.generateBicepCurlFeedback(
        bicepAngle: bicepAngle,
        reps: _reps,
        formScore: _formScore,
      ),
    );
  }

  void _analyzeLunges(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    final leftKnee = landmarks[PoseLandmarkType.leftKnee];
    final rightKnee = landmarks[PoseLandmarkType.rightKnee];
    final leftAnkle = landmarks[PoseLandmarkType.leftAnkle];

    if (leftKnee == null || rightKnee == null) return;

    double kneeDepth = (leftKnee.y - leftAnkle!.y).abs();

    if (kneeDepth < 60) {
      // Near standing = start position
      _hasReachedStartPosition = true;
      setState(() {
        _statusColor = Colors.blueAccent;
        _formScore = 60.0;
      });
    } else if (kneeDepth > 120) {
      // Only count rep with proper deep lunge form (strict depth requirement)
      if (_hasReachedStartPosition) {
        final now = DateTime.now();
        if (_lastRepTime == null || now.difference(_lastRepTime!).inMilliseconds > _repCooldownMs) {
          _hasReachedStartPosition = false;
          _lastRepTime = now;
          _reps++;
          _updateFeedback(
            feedback: 'Rep $_reps completed! ✅',
            isRepCompletion: true,
          );
        }
      }
      setState(() {
        _statusColor = Colors.greenAccent;
        _formScore = 95.0;
      });
    } else if (kneeDepth > 50) {
      setState(() {
        _statusColor = Colors.orangeAccent;
        _formScore = 70.0;
      });
    } else {
      setState(() {
        _statusColor = Colors.redAccent;
        _formScore = 40.0;
      });
    }
    
    // Generate real-time feedback
    _updateFeedback(
      feedback: AIFeedbackService.generateLungeFeedback(
        kneeDepth: kneeDepth,
        reps: _reps,
        formScore: _formScore,
      ),
    );
  }

  double _calculateAngle(PoseLandmark first, PoseLandmark mid, PoseLandmark last) {
    double radians = atan2(last.y - mid.y, last.x - mid.x) - 
                     atan2(first.y - mid.y, first.x - mid.x);
    double degrees = radians * 180 / pi;
    degrees = degrees.abs();
    if (degrees > 180) {
      degrees = 360 - degrees;
    }
    return degrees;
  }

  void _updateFeedback({required String feedback, bool isRepCompletion = false}) {
    // Only update if enough time has passed to avoid too much flickering
    final now = DateTime.now();
    if (_lastFeedbackTime != null && now.difference(_lastFeedbackTime!).inMilliseconds < 500 && !isRepCompletion) {
      return;
    }
    
    _lastFeedbackTime = now;
    
    setState(() {
      _currentFeedback = feedback;
      if (isRepCompletion) {
        _feedbackHistory.insert(0, feedback);
        if (_feedbackHistory.length > 5) {
          _feedbackHistory.removeAt(_feedbackHistory.length - 1);
        }
      }
    });
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.grey[800],
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    _poseDetector?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              CircularProgressIndicator(color: Colors.blueAccent),
              SizedBox(height: 16),
              Text(
                'Initializing AI Pose Detection...',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(_controller!),
          
          // Pose skeleton overlay
          if (_showPoseSkeleton)
            CustomPaint(
              painter: WorkoutPosePainter(
                poses: _detectedPoses,
                imageSize: Size(
                  _controller!.value.previewSize!.height,
                  _controller!.value.previewSize!.width,
                ),
                isFrontCamera: _isFrontCamera,
              ),
            ),

          SafeArea(
            child: Column(
              children: [
                // Top: AI Feedback Display
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.purpleAccent, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purpleAccent.withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI Coach',
                        style: TextStyle(
                          color: Colors.purpleAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _currentFeedback,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                
                // Metrics display (REPS, FORM, CALORIES)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _statusColor, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMetricBox('REPS', '$_reps', Colors.cyanAccent),
                      _buildMetricBox('FORM', '${_formScore.toStringAsFixed(0)}%', _statusColor),
                      _buildMetricBox(
                        'CALORIES',
                        _caloriesBurned.toStringAsFixed(1),
                        Colors.orangeAccent,
                        subtitle: _getElapsedTimeText(),
                      ),
                    ],
                  ),
                ),

                // Personalized Fitness Tips
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _goalType == 1 
                        ? const Color(0xFFD0FD3E).withValues(alpha: 0.15) // Lime for Fat Loss
                        : const Color(0xFFC5ACF9).withValues(alpha: 0.15), // Purple for Muscle
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _goalType == 1 ? const Color(0xFFD0FD3E) : const Color(0xFFC5ACF9),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    getPersonalizedWorkoutTip(),
                    style: TextStyle(
                      color: _goalType == 1 ? const Color(0xFFD0FD3E) : const Color(0xFFC5ACF9),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),

                const Spacer(),

                // Bottom: Workout selection
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.8),
                        Colors.blue.withValues(alpha: 0.6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blueAccent, width: 2),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Select Workout',
                              style: TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                            Text(
                              _selectedWorkout,
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        color: Colors.grey[900],
                        onSelected: (value) {
                          setState(() {
                            _selectedWorkout = value;
                            _reps = 0;
                            _formScores.clear();
                            _sessionStartTime = DateTime.now();
                            _caloriesBurned = 0.0;
                            _lastCaloriesReps = 0;
                            _lastRepTime = null;
                            _formScore = 0.0;
                            _hasReachedStartPosition = false;
                          });
                        },
                        itemBuilder: (BuildContext context) => [
                          const PopupMenuItem(value: 'PUSH_UP', child: Text('Push Up', style: TextStyle(color: Colors.white))),
                          const PopupMenuItem(value: 'SQUAT', child: Text('Squat', style: TextStyle(color: Colors.white))),
                          const PopupMenuItem(value: 'BICEP_CURL', child: Text('Bicep Curl', style: TextStyle(color: Colors.white))),
                          const PopupMenuItem(value: 'PLANK', child: Text('Plank', style: TextStyle(color: Colors.white))),
                          const PopupMenuItem(value: 'JUMPING_JACK', child: Text('Jumping Jack', style: TextStyle(color: Colors.white))),
                          const PopupMenuItem(value: 'LUNGES', child: Text('Lunges', style: TextStyle(color: Colors.white))),
                        ],
                        icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Back button
          Positioned(
            top: 16,
            left: 16,
            child: SafeArea(
              child: FloatingActionButton.small(
                backgroundColor: Colors.red.withValues(alpha: 0.8),
                onPressed: () => Navigator.pop(context),
                child: const Icon(Icons.close),
              ),
            ),
          ),

          // Camera switch button
          Positioned(
            bottom: 16,
            right: 16,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.blue,
              onPressed: _switchCamera,
              tooltip: 'Switch Camera',
              child: Icon(_isFrontCamera ? Icons.camera_front : Icons.camera_rear),
            ),
          ),

          // Skeleton toggle button
          Positioned(
            bottom: 80,
            right: 16,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.purple,
              onPressed: () => setState(() => _showPoseSkeleton = !_showPoseSkeleton),
              tooltip: 'Toggle Skeleton',
              child: const Icon(Icons.visibility),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBox(String label, String value, Color color, {String? subtitle}) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }
}

// Pose painter for skeleton visualization
class WorkoutPosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final bool isFrontCamera;

  WorkoutPosePainter({
    required this.poses,
    required this.imageSize,
    this.isFrontCamera = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final landmarkPaint = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 5
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = Colors.green
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    for (final pose in poses) {
      // Draw landmarks
      pose.landmarks.forEach((type, landmark) {
        double x = landmark.x * size.width / imageSize.width;
        final y = landmark.y * size.height / imageSize.height;
        // Mirror horizontally for front camera
        if (isFrontCamera) {
          x = size.width - x;
        }
        canvas.drawCircle(Offset(x, y), 6, landmarkPaint);
      });

      // Draw connections
      _drawLine(canvas, pose, PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.leftHip, PoseLandmarkType.rightHip, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee, size, linePaint);
      _drawLine(canvas, pose, PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle, size, linePaint);
    }
  }

  void _drawLine(Canvas canvas, Pose pose, PoseLandmarkType type1, PoseLandmarkType type2, Size size, Paint paint) {
    final landmark1 = pose.landmarks[type1];
    final landmark2 = pose.landmarks[type2];

    if (landmark1 != null && landmark2 != null) {
      double x1 = landmark1.x * size.width / imageSize.width;
      final y1 = landmark1.y * size.height / imageSize.height;
      double x2 = landmark2.x * size.width / imageSize.width;
      final y2 = landmark2.y * size.height / imageSize.height;
      
      // Mirror horizontally for front camera
      if (isFrontCamera) {
        x1 = size.width - x1;
        x2 = size.width - x2;
      }
      
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
    }
  }

  @override
  bool shouldRepaint(WorkoutPosePainter oldDelegate) => true;
}

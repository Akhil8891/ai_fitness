import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../services/firebase_ai_service.dart';

class MediaPipeWorkoutScreen extends StatefulWidget {
  const MediaPipeWorkoutScreen({super.key});

  @override
  State<MediaPipeWorkoutScreen> createState() => _MediaPipeWorkoutScreenState();
}

class _MediaPipeWorkoutScreenState extends State<MediaPipeWorkoutScreen> {
  CameraController? _controller;
  PoseDetector? _poseDetector;
  bool _isBusy = false;
  bool _isFrontCamera = true;
  List<CameraDescription> _availableCameras = [];
  
  // Firebase AI Service
  final FirebaseAiService _aiService = FirebaseAiService();
  String _aiFeedback = "";
  bool _isGeneratingFeedback = false;
  
  // Workout tracking
  int _reps = 0;
  String _postureStatus = "STAND STILL";
  Color _statusColor = Colors.white;
  double _currentAngle = 0.0;
  bool _isSitting = false;
  String _workoutType = "NONE";
  String _workoutSuggestion = "📍 Position yourself in front of camera";
  
  DateTime? _workoutStartTime;
  bool _isArmRaised = false;
  List<Pose> _detectedPoses = [];

  @override
  void initState() {
    super.initState();
    _initializePoseDetector();
    _initializeCamera();
    _startTimeUpdater();
  }
  
  void _startTimeUpdater() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _workoutStartTime != null) {
        setState(() {});
      }
      if (mounted) {
        _startTimeUpdater();
      }
    });
  }

  Future<void> _initializePoseDetector() async {
    try {
      debugPrint('🚀 Initializing MediaPipe Pose Detector...');
      final options = PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      );
      _poseDetector = PoseDetector(options: options);
      debugPrint('✅ MediaPipe initialized successfully');
    } catch (e) {
      debugPrint("❌ Pose detector initialization error: $e");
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
        ResolutionPreset.high, 
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid 
            ? ImageFormatGroup.nv21 
            : ImageFormatGroup.bgra8888, 
      );

      await _controller!.initialize();
      if (!mounted) return;

      _controller!.startImageStream(_processImage);
      setState(() {});
    } catch (e) {
      debugPrint("Camera Error: $e");
    }
  }

  Future<void> _switchCamera() async {
    _isFrontCamera = !_isFrontCamera;
    await _initializeCamera();
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isBusy || _poseDetector == null) return;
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
      
      debugPrint('📊 MediaPipe detected ${poses.length} poses');
      
      if (mounted) {
        setState(() {
          _detectedPoses = poses;
        });
        
        if (poses.isNotEmpty) {
          _analyzePosture(poses.first);
        } else {
          setState(() {
            _postureStatus = 'NO BODY DETECTED';
            _statusColor = Colors.orangeAccent;
          });
        }
      }
    } catch (e) {
      debugPrint("Error processing pose: $e");
    } finally {
      _isBusy = false;
    }
  }
  
  void _analyzePosture(Pose pose) {
    try {
      final landmarks = pose.landmarks;
      
      if (landmarks.isEmpty) {
        setState(() {
          _postureStatus = 'NO LANDMARKS';
          _statusColor = Colors.redAccent;
        });
        return;
      }

      debugPrint('✅ Found ${landmarks.length} landmarks');

      // MediaPipe landmark indices
      final leftHip = landmarks[PoseLandmarkType.leftHip];
      final rightHip = landmarks[PoseLandmarkType.rightHip];
      final leftKnee = landmarks[PoseLandmarkType.leftKnee];
      final rightKnee = landmarks[PoseLandmarkType.rightKnee];
      final leftShoulder = landmarks[PoseLandmarkType.leftShoulder];
      final rightShoulder = landmarks[PoseLandmarkType.rightShoulder];
      final leftElbow = landmarks[PoseLandmarkType.leftElbow];
      final rightElbow = landmarks[PoseLandmarkType.rightElbow];
      final leftWrist = landmarks[PoseLandmarkType.leftWrist];
      final rightWrist = landmarks[PoseLandmarkType.rightWrist];

      if (leftHip == null || rightHip == null) {
        setState(() {
          _postureStatus = 'BODY NOT VISIBLE';
          _statusColor = Colors.redAccent;
        });
        return;
      }

      // Calculate positions
      double avgHipY = (leftHip.y + rightHip.y) / 2;
      double avgKneeY = ((leftKnee?.y ?? avgHipY) + (rightKnee?.y ?? avgHipY)) / 2;

      debugPrint('📌 Hip Y: $avgHipY, Knee Y: $avgKneeY');

      bool isSittingNow = avgKneeY > avgHipY - 50;

      if (isSittingNow) {
        final leftShoulderY = leftShoulder?.y ?? 0;
        final rightShoulderY = rightShoulder?.y ?? 0;
        double avgShoulderY = (leftShoulderY + rightShoulderY) / 2;
        
        double hipToShoulderDistance = (avgHipY - avgShoulderY).abs();
        
        setState(() {
          _isSitting = true;
          _workoutType = 'SEATED_TWIST';
          
          if (hipToShoulderDistance < 100) {
            _postureStatus = '✓ GOOD POSTURE';
            _statusColor = Colors.greenAccent;
          } else if (hipToShoulderDistance < 150) {
            _postureStatus = '⚠ SIT UP STRAIGHTER';
            _statusColor = Colors.orangeAccent;
            _workoutSuggestion = "📍 Sit up straighter for better form";
          } else {
            _postureStatus = '✗ SLOUCHING DETECTED';
            _statusColor = Colors.redAccent;
            _workoutSuggestion = "📍 Improve your posture to continue";
          }
          
          _workoutStartTime ??= DateTime.now();
        });
      } else {
        double hipDistance = (leftHip.x - rightHip.x).abs();
        
        debugPrint('📏 Hip distance: ${hipDistance.toStringAsFixed(1)}');
        
        if (leftShoulder != null && rightShoulder != null && 
            leftElbow != null && rightElbow != null && 
            leftWrist != null && rightWrist != null) {
          
          double leftArmAngle = _calculateAngle(leftShoulder, leftElbow, leftWrist);
          double rightArmAngle = _calculateAngle(rightShoulder, rightElbow, rightWrist);
          double avgArmAngle = (leftArmAngle + rightArmAngle) / 2;
          
          setState(() {
            _isSitting = false;
            _currentAngle = avgArmAngle;
            
            if (avgArmAngle > 140) {
              if (!_isArmRaised) {
                _reps++;
                _isArmRaised = true;
                if (_reps % 5 == 0) {
                  _generateAiFeedback();
                }
              }
              _postureStatus = '✓ ARM RAISE PERFECT';
              _statusColor = Colors.greenAccent;
              _workoutType = 'ARM_RAISE';
              _workoutSuggestion = "📍 Great form! Keep going";
            } else if (avgArmAngle > 100) {
              _postureStatus = '⚠ RAISE HIGHER';
              _statusColor = Colors.orangeAccent;
              _workoutType = 'ARM_RAISE';
              _workoutSuggestion = "📍 Raise your arms higher";
              _isArmRaised = false;
            } else {
              _isArmRaised = false;
              if (hipDistance > 50 && hipDistance < 200) {
                _postureStatus = '✓ READY FOR WORKOUT';
                _statusColor = Colors.greenAccent;
                _workoutType = 'STANDING_SQUAT';
                _workoutSuggestion = "📍 Position yourself in front of camera";
              } else if (hipDistance < 50) {
                _postureStatus = '⚠ STAND WIDER';
                _statusColor = Colors.orangeAccent;
                _workoutSuggestion = "📍 Stand wider for better form";
              }
            }
            
            _workoutStartTime ??= DateTime.now();
          });
        } else {
          setState(() {
            _isSitting = false;
            _workoutType = 'STANDING_SQUAT';
            _postureStatus = '✓ READY FOR WORKOUT';
            _statusColor = Colors.greenAccent;
            _workoutStartTime ??= DateTime.now();
          });
        }
      }
    } catch (e) {
      debugPrint('Posture analysis error: $e');
      setState(() {
        _postureStatus = 'ANALYSIS ERROR';
        _statusColor = Colors.redAccent;
      });
    }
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

  Future<void> _generateAiFeedback() async {
    if (_isGeneratingFeedback || _reps == 0) return;
    
    setState(() => _isGeneratingFeedback = true);
    
    try {
      final feedback = await _aiService.generateAiFeedback(
        workoutType: _workoutType,
        reps: _reps,
        averageAngle: _currentAngle,
        postureStatus: _postureStatus,
      );
      
      setState(() {
        _aiFeedback = feedback;
        _workoutSuggestion = feedback;
      });
    } catch (e) {
      debugPrint('Error generating AI feedback: $e');
    } finally {
      setState(() => _isGeneratingFeedback = false);
    }
  }

  Future<void> _saveWorkout() async {
    if (_workoutStartTime == null || _reps == 0) return;
    
    try {
      final duration = DateTime.now().difference(_workoutStartTime!);
      final isSuccessful = _postureStatus.contains('✓');
      final feedback = _aiFeedback.isNotEmpty ? [_aiFeedback] : ['Workout completed'];
      
      final workoutId = await _aiService.saveWorkoutSession(
        workoutType: _workoutType,
        reps: _reps,
        duration: duration,
        averageAngle: _currentAngle,
        wasSuccessful: isSuccessful,
        feedback: feedback,
      );
      
      if (_aiFeedback.isNotEmpty) {
        await _aiService.saveAiFeedback(
          workoutId: workoutId,
          workoutType: _workoutType,
          reps: _reps,
          averageAngle: _currentAngle,
          postureStatus: _postureStatus,
        );
      }
      
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.grey[900],
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 28),
                SizedBox(width: 12),
                Text('Workout Saved!', style: TextStyle(color: Colors.white)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Type: $_workoutType', style: TextStyle(color: Colors.white70)),
                Text('Reps: $_reps', style: TextStyle(color: Colors.white70)),
                Text('Duration: ${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}', 
                     style: TextStyle(color: Colors.white70)),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Close', style: TextStyle(color: Colors.blueAccent)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      debugPrint('Error saving workout: $e');
    }
  }

  String _formatElapsedTime() {
    if (_workoutStartTime == null) return "00:00";
    
    final elapsed = DateTime.now().difference(_workoutStartTime!);
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    
    return "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}";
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
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.blueAccent),
              SizedBox(height: 16),
              Text(
                'Initializing MediaPipe...',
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
          
          // Pose overlay will be drawn here
          CustomPaint(
            painter: MediaPipePosePainter(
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
                Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blueAccent),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        children: [
                          const Text("REPS", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(
                            "$_reps", 
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)
                          ),
                          Text(
                            _isSitting ? "(SEATED)" : "(STANDING)",
                            style: TextStyle(
                              color: _isSitting ? Colors.blueAccent : Colors.orangeAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      
                      Column(
                        children: [
                          const Text("TIME", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(
                            _formatElapsedTime(), 
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)
                          ),
                          Text(
                            _workoutType,
                            style: const TextStyle(color: Colors.cyan, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            "STATUS", 
                            style: TextStyle(color: _statusColor, fontSize: 12, fontWeight: FontWeight.bold)
                          ),
                          Text(
                            _postureStatus, 
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.right,
                          ),
                          Text(
                            "Angle: ${_currentAngle.toStringAsFixed(0)}°", 
                            style: const TextStyle(color: Colors.white30, fontSize: 12)
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (_aiFeedback.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8, left: 16, right: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.purple.withValues(alpha: 0.8), Colors.blue.withValues(alpha: 0.8)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.psychology, color: Colors.white, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '🤖 AI: $_aiFeedback',
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            maxLines: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                Container(
                  margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blueAccent.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb, color: Colors.yellow, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _workoutSuggestion,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _reps > 0 ? _saveWorkout : null,
                          icon: const Icon(Icons.save),
                          label: const Text('Save'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: (_reps > 0 && !_isGeneratingFeedback) ? _generateAiFeedback : null,
                          icon: const Icon(Icons.psychology),
                          label: const Text('AI Tips'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FloatingActionButton(
                        mini: true,
                        backgroundColor: Colors.blue,
                        onPressed: _switchCamera,
                        child: Icon(_isFrontCamera ? Icons.camera_front : Icons.camera_rear),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}

class MediaPipePosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final bool isFrontCamera;

  MediaPipePosePainter({
    required this.poses,
    required this.imageSize,
    this.isFrontCamera = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 4
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = Colors.green
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    for (final pose in poses) {
      // Draw landmarks
      pose.landmarks.forEach((type, landmark) {
        final x = landmark.x * size.width / imageSize.width;
        final y = landmark.y * size.height / imageSize.height;
        canvas.drawCircle(Offset(x, y), 5, paint);
      });

      // Draw skeleton connections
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
      final x1 = landmark1.x * size.width / imageSize.width;
      final y1 = landmark1.y * size.height / imageSize.height;
      final x2 = landmark2.x * size.width / imageSize.width;
      final y2 = landmark2.y * size.height / imageSize.height;
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
    }
  }

  @override
  bool shouldRepaint(MediaPipePosePainter oldDelegate) => true;
}

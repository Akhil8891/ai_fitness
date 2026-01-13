import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PosePainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;

  PosePainter({
    required this.poses,
    required this.imageSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final landmarkPaint = Paint()
      ..color = Colors.greenAccent
      ..strokeWidth = 4
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = Colors.green
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    for (final pose in poses) {
      // Draw landmarks
      for (final landmark in pose.landmarks.values) {
        final x = landmark.x * size.width / imageSize.width;
        final y = landmark.y * size.height / imageSize.height;
        canvas.drawCircle(Offset(x, y), 4, landmarkPaint);
      }

      // Draw skeleton connections
      _drawLine(canvas, pose,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.leftElbow,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.leftElbow,
          PoseLandmarkType.leftWrist,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.rightShoulder,
          PoseLandmarkType.rightElbow,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.rightElbow,
          PoseLandmarkType.rightWrist,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.leftHip,
          PoseLandmarkType.leftKnee,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.leftKnee,
          PoseLandmarkType.leftAnkle,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.rightHip,
          PoseLandmarkType.rightKnee,
          size, linePaint);

      _drawLine(canvas, pose,
          PoseLandmarkType.rightKnee,
          PoseLandmarkType.rightAnkle,
          size, linePaint);
    }
  }

  void _drawLine(
    Canvas canvas,
    Pose pose,
    PoseLandmarkType type1,
    PoseLandmarkType type2,
    Size size,
    Paint paint,
  ) {
    final p1 = pose.landmarks[type1];
    final p2 = pose.landmarks[type2];
    if (p1 == null || p2 == null) return;

    final x1 = p1.x * size.width / imageSize.width;
    final y1 = p1.y * size.height / imageSize.height;
    final x2 = p2.x * size.width / imageSize.width;
    final y2 = p2.y * size.height / imageSize.height;

    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

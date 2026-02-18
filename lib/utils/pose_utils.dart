import 'dart:math' as math;

class PoseUtils {
  /// Calculates the angle between three points (A, B, C).
  /// Example: Shoulder(A), Elbow(B), Wrist(C)
  static double calculateAngle(dynamic first, dynamic middle, dynamic last) {
    // Get coordinates
    double x1 = first.x;
    double y1 = first.y;
    double x2 = middle.x;
    double y2 = middle.y;
    double x3 = last.x;
    double y3 = last.y;

    // Calculate angle in radians
    double angle = math.atan2(y3 - y2, x3 - x2) - math.atan2(y1 - y2, x1 - x2);
    
    // Convert to degrees
    double degrees = angle * 180 / math.pi;

    // Normalize to 0-180 range
    degrees = degrees.abs();
    if (degrees > 180.0) {
      degrees = 360.0 - degrees;
    }

    return degrees;
  }
}
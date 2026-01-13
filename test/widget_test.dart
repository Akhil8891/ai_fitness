import 'package:flutter_test/flutter_test.dart';
import 'package:ai_fitness/main.dart'; // Imports your main.dart

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // We updated this to use 'AiFitnessApp' instead of 'FitnessApp'
    await tester.pumpWidget(const AiFitnessApp());
  });
}
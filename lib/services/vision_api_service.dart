import 'dart:convert';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;

class VisionApiService {
  // Replace with your actual API key from Firebase Console
  // Get it from: Project Settings → Service Accounts → Generate new private key
  static const String _apiKey = 'AIzaSyCGparulfyqlvF6wOUAV4azlKgQTJDXshM';
  static const String _endpoint =
      'https://vision.googleapis.com/v1/images:annotate?key=$_apiKey';

  /// Detect food labels using Google Cloud Vision API
  /// Returns a list of detected labels with confidence scores
  static Future<List<FoodLabel>> detectFoodLabels(File imageFile) async {
    try {
      developer.log('Calling Cloud Vision API...', name: 'VisionAPI');

      // Read image as base64
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Prepare request
      final requestBody = {
        "requests": [
          {
            "image": {
              "content": base64Image,
            },
            "features": [
              {
                "type": "LABEL_DETECTION",
                "maxResults": 10,
              },
              {
                "type": "OBJECT_LOCALIZATION",
                "maxResults": 5,
              }
            ],
          }
        ]
      };

      // Make API call
      final response = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      developer.log('Vision API Response: ${response.statusCode}',
          name: 'VisionAPI');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);

        // Parse labels
        final labels = <FoodLabel>[];
        final responses = json['responses'] as List?;

        if (responses != null && responses.isNotEmpty) {
          final responseData = responses[0] as Map<String, dynamic>;

          // Get label annotations
          if (responseData.containsKey('labelAnnotations')) {
            final labelAnnotations =
                responseData['labelAnnotations'] as List<dynamic>;

            for (final label in labelAnnotations) {
              final foodLabel = FoodLabel(
                description: label['description'] ?? '',
                confidence: (label['score'] as num?)?.toDouble() ?? 0.0,
              );
              labels.add(foodLabel);

              developer.log(
                  'Detected: ${foodLabel.description} (${(foodLabel.confidence * 100).toStringAsFixed(1)}%)',
                  name: 'VisionAPI');
            }
          }

          // Get object localization (more specific food detection)
          if (responseData.containsKey('localizedObjectAnnotations')) {
            final objects =
                responseData['localizedObjectAnnotations'] as List<dynamic>;

            for (final obj in objects) {
              final foodLabel = FoodLabel(
                description: obj['name'] ?? '',
                confidence: (obj['score'] as num?)?.toDouble() ?? 0.0,
                isObjectDetection: true,
              );
              labels.add(foodLabel);

              developer.log(
                  'Detected Object: ${foodLabel.description} (${(foodLabel.confidence * 100).toStringAsFixed(1)}%)',
                  name: 'VisionAPI');
            }
          }
        }

        return labels;
      } else {
        final error = jsonDecode(response.body);
        developer.log('Vision API Error: ${error['error']['message']}',
            name: 'VisionAPI');
        throw Exception(
            'Vision API Error: ${error['error']['message'] ?? 'Unknown error'}');
      }
    } catch (e) {
      developer.log('ERROR calling Vision API: $e', name: 'VisionAPI');
      rethrow;
    }
  }
}

class FoodLabel {
  final String description;
  final double confidence;
  final bool isObjectDetection;

  FoodLabel({
    required this.description,
    required this.confidence,
    this.isObjectDetection = false,
  });
}

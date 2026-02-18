import 'dart:io';
import 'dart:developer' as developer;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../services/firebase_ai_service.dart';

class GeminiFoodDetector extends StatefulWidget {
  const GeminiFoodDetector({super.key});

  @override
  State<GeminiFoodDetector> createState() => _GeminiFoodDetectorState();
}

class _GeminiFoodDetectorState extends State<GeminiFoodDetector> {
  File? _image;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _foodData;
  final ImagePicker _picker = ImagePicker();
  final FirebaseAiService _aiService = FirebaseAiService();
  bool _apiKeySet = true; // Firebase AI handles auth, no manual API key needed
  static const List<String> _nonFoodDescriptionPhrases = [
    'no food',
    'no food items',
    'no edible',
    'nothing to eat',
    'not a food',
    'no meals',
    'no meal',
    'no dishes',
    'no food visible',
  ];

  bool _descriptionIndicatesNoFood(String description) {
    final normalized = description.toLowerCase();
    if (normalized.trim().isEmpty) return false;
    return _nonFoodDescriptionPhrases.any((phrase) => normalized.contains(phrase));
  }

  @override
  void initState() {
    super.initState();
    _initializeFirebaseAi();
  }

  Future<void> _initializeFirebaseAi() async {
    try {
      await _aiService.initializeGeminiAi();
      setState(() {
        _apiKeySet = true;
      });
      developer.log('Firebase AI initialized', name: 'GeminiFoodDetector');
    } catch (e) {
      developer.log('Firebase AI init error: $e', name: 'GeminiFoodDetector');
      if (mounted) {
        _showSnackbar('Failed to initialize AI. Check your Firebase setup.', Colors.red);
      }
    }
  }

  void _showSnackbar(String message, Color? bgColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: bgColor ?? Colors.grey[800],
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showApiKeyDialog() {
    // Firebase AI handles authentication automatically
    // This dialog is kept for UI consistency but Firebase handles the API key
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        title: const Text(
          'Firebase AI Configuration',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Firebase AI automatically handles authentication through your Firebase project. '
          'Make sure your Firebase project is properly configured with Gemini API enabled.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: Color(0xFF4285F4))),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!_apiKeySet) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please set your Gemini API key first'),
          backgroundColor: Colors.orange[700],
          action: SnackBarAction(
            label: 'SET KEY',
            onPressed: () {
              if (mounted) _showApiKeyDialog();
            },
          ),
        ),
      );
      return;
    }

    try {
      developer.log('Picking image for Gemini food analysis', name: 'GeminiFoodDetector');
      
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (!mounted) return;

      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _foodData = null;
        });
        _analyzeWithGemini();
      }
    } catch (e) {
      developer.log('ERROR picking image: $e', name: 'GeminiFoodDetector');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red[800],
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _analyzeWithGemini({int retryCount = 0, int maxRetries = 3}) async {
    if (_image == null) return;

    setState(() => _isAnalyzing = true);

    try {
      developer.log('Starting Firebase AI food analysis (Attempt ${retryCount + 1}/$maxRetries)', name: 'GeminiFoodDetector');

      // Read image and convert to base64
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Use Firebase AI Service for analysis
      final result = await _aiService.analyzeFoodImage(base64Image);

      if (!mounted) return;

      if (result['success'] == true) {
        final description = (result['description'] ?? '').toString();
        if (_descriptionIndicatesNoFood(description)) {
          setState(() {
            _isAnalyzing = false;
            _image = null;
            _foodData = null;
          });
          if (!mounted) return;
          _showSnackbar('No food detected. Please try another image.', Colors.orange);
          return;
        }
        setState(() {
          _isAnalyzing = false;
          _foodData = {
            'food_name': result['food_name'],
            'portion_size': result['portion_size'],
            'confidence': result['confidence'],
            'calories': result['calories'],
            'protein': result['protein'],
            'carbs': result['carbs'],
            'fat': result['fat'],
            'fiber': result['fiber'],
            'description': result['description'],
          };
        });

        _showSnackbar('✓ Gemini analyzed your food!', Colors.green);
      } else if (result['error']?.toString().contains('429') == true) {
        // Rate limit error - implement exponential backoff retry
        if (retryCount < maxRetries) {
          final waitSeconds = (pow(2, retryCount.toDouble()).toInt()).clamp(1, 30);
          developer.log('Rate limited. Retrying in ${waitSeconds}s...', name: 'GeminiFoodDetector');
          
          if (!mounted) return;
          _showSnackbar('⏳ Rate limited. Retrying in $waitSeconds seconds... (${retryCount + 1}/$maxRetries)', Colors.orange);
          
          await Future.delayed(Duration(seconds: waitSeconds));
          
          // Recursive retry call
          await _analyzeWithGemini(retryCount: retryCount + 1, maxRetries: maxRetries);
        } else {
          throw Exception('Rate Limited: Too many requests. Please wait 5 minutes before trying again.');
        }
      } else {
        throw Exception('Analysis failed: ${result['error']}');
      }
    } catch (e) {
      developer.log('ERROR during Gemini analysis: $e', name: 'GeminiFoodDetector');
      setState(() => _isAnalyzing = false);
      if (!mounted) return;
      
      _showSnackbar('Analysis failed: $e', Colors.red);
    }
  }

  Widget _buildSetupScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF4285F4).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF4285F4), width: 2),
              ),
              child: const Icon(
                Icons.smart_toy,
                size: 60,
                color: Color(0xFF4285F4),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Setup Required',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'AI Food Detector - FREE tier available',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.lightBlue, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Setup Steps:',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _setupStep(1, 'Visit aistudio.google.com/app/apikey'),
                  const SizedBox(height: 8),
                  _setupStep(2, 'Sign in with your Google account'),
                  const SizedBox(height: 8),
                  _setupStep(3, 'Click "Create API Key"'),
                  const SizedBox(height: 8),
                  _setupStep(4, 'Copy the key and paste below'),
                  const SizedBox(height: 8),
                  _setupStep(5, 'Start analyzing food!'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green, width: 1),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Free tier: 60 requests/min, 1,500 requests/day',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showApiKeyDialog,
                icon: const Icon(Icons.key),
                label: const Text('SET API KEY'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4285F4),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your API key is stored locally on your device',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _setupStep(int number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFF4285F4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'AI Food Detector',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _showApiKeyDialog,
            tooltip: 'Set API Key',
          ),
        ],
      ),
      body: !_apiKeySet
          ? _buildSetupScreen()
          : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // IMAGE PREVIEW
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white12),
                  image: _image != null
                      ? DecorationImage(image: FileImage(_image!), fit: BoxFit.cover)
                      : null,
                ),
                child: _image == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 60),
                          SizedBox(height: 10),
                          Text('Scan Food with Gemini AI', style: TextStyle(color: Colors.white54)),
                        ],
                      )
                    : null,
              ),
            ),

            const SizedBox(height: 20),

            // RESULTS CARD
            if (_isAnalyzing)
              const Expanded(
                flex: 2,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Color(0xFF4285F4)),
                      SizedBox(height: 15),
                      Text(
                        'Gemini is analyzing...',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              )
            else if (_foodData != null)
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF4285F4), Color(0xFF1F5FCE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Food name with confidence
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.auto_awesome,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _foodData!['food_name'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Confidence: ${((_foodData!['confidence'] ?? 0) * 100).toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Description
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _foodData!['description'] ?? '',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Main calorie display
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Total Calories',
                                style: TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_foodData!['calories']} kcal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 42,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_foodData!['portion_size']} portion',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Macronutrients
                        const Text(
                          'Macronutrients',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _MacroBox(
                              label: 'Protein',
                              value: '${_foodData!['protein']}g',
                              icon: Icons.egg,
                              color: Colors.yellow,
                            ),
                            _MacroBox(
                              label: 'Carbs',
                              value: '${_foodData!['carbs']}g',
                              icon: Icons.grain,
                              color: Colors.amber,
                            ),
                            _MacroBox(
                              label: 'Fat',
                              value: '${_foodData!['fat']}g',
                              icon: Icons.opacity,
                              color: Colors.orange,
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Fiber
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.eco, color: Colors.lightGreen, size: 20),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Fiber',
                                    style: TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                  Text(
                                    '${_foodData!['fiber']}g',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Gemini Badge
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.smart_toy, color: Colors.lightBlueAccent, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Powered by Google Gemini AI',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              const Expanded(flex: 2, child: SizedBox()),

            const SizedBox(height: 20),

            // ACTION BUTTONS
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera),
                    label: const Text('CAMERA'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.image),
                    label: const Text('GALLERY'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1C1C1E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _MacroBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MacroBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

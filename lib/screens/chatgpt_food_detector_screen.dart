import 'dart:io';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ChatGPTFoodDetector extends StatefulWidget {
  const ChatGPTFoodDetector({super.key});

  @override
  State<ChatGPTFoodDetector> createState() => _ChatGPTFoodDetectorState();
}

class _ChatGPTFoodDetectorState extends State<ChatGPTFoodDetector> {
  File? _image;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _foodData;
  final ImagePicker _picker = ImagePicker();
  String _apiKey = '';
  bool _apiKeySet = false;
  static const List<String> _nonFoodDescriptionPhrases = [
    'no food',
    'no food items',
    'no food is visible',
    'no meals visible',
    'nothing to eat',
    'not a food',
    'not a food item',
    'no edible',
    'no meal',
  ];

  @override
  void initState() {
    super.initState();
    _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _apiKey = prefs.getString('openai_api_key') ?? '';
      _apiKeySet = _apiKey.isNotEmpty;
    });
    developer.log('API Key loaded: ${_apiKeySet ? 'Yes' : 'No'}', name: 'ChatGPTFoodDetector');
  }

  void _showApiKeyDialog() {
    if (!mounted) return;
    final controller = TextEditingController(text: _apiKey);
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('OpenAI API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your OpenAI API key\n(Get it from https://platform.openai.com/api-keys)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(
                hintText: 'sk-...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                prefixIcon: const Icon(Icons.key),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('openai_api_key', controller.text);
              if (!mounted) return;
              Navigator.pop(context);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✓ API Key saved!'),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 2),
                ),
              );
              if (mounted) {
                setState(() {
                  _apiKey = controller.text;
                  _apiKeySet = _apiKey.isNotEmpty;
                });
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  bool _descriptionIndicatesNoFood(String description) {
    final normalized = description.toLowerCase();
    if (normalized.trim().isEmpty) return false;
    return _nonFoodDescriptionPhrases.any((phrase) => normalized.contains(phrase));
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!_apiKeySet) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please set your OpenAI API key first'),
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
      developer.log('Picking image for ChatGPT food analysis', name: 'ChatGPTFoodDetector');
      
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
        _analyzeWithChatGPT();
      }
    } catch (e) {
      developer.log('ERROR picking image: $e', name: 'ChatGPTFoodDetector');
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

  Future<void> _analyzeWithChatGPT() async {
    if (_image == null) return;

    setState(() => _isAnalyzing = true);

    try {
      developer.log('Starting ChatGPT food analysis', name: 'ChatGPTFoodDetector');

      // Read image and convert to base64
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Create request to OpenAI
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o',
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/jpeg;base64,$base64Image',
                  },
                },
                {
                  'type': 'text',
                  'text': '''Analyze this food image and provide nutritional information in JSON format.
Response format (ONLY JSON, no markdown or extra text):
{
  "food_name": "name of the food",
  "portion_size": "estimated portion in grams",
  "confidence": 0.85,
  "calories": 250,
  "protein_g": 25,
  "carbs_g": 30,
  "fat_g": 8,
  "fiber_g": 3,
  "description": "brief description of what you see"
}''',
                }
              ],
            }
          ],
          'max_tokens': 500,
        }),
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final content = jsonResponse['choices'][0]['message']['content'];
        
        developer.log('ChatGPT Response: $content', name: 'ChatGPTFoodDetector');

        // Parse JSON from response
        final foodJson = jsonDecode(content);
        final description = (foodJson['description'] ?? 'No description').toString();

        if (_descriptionIndicatesNoFood(description)) {
          setState(() {
            _isAnalyzing = false;
            _image = null;
            _foodData = null;
          });
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No food detected. Please try a different image.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }

        setState(() {
          _isAnalyzing = false;
          _foodData = {
            'food_name': foodJson['food_name'] ?? 'Unknown Food',
            'portion_size': foodJson['portion_size'] ?? 'N/A',
            'confidence': (foodJson['confidence'] ?? 0).toDouble(),
            'calories': foodJson['calories'] ?? 0,
            'protein': foodJson['protein_g'] ?? 0,
            'carbs': foodJson['carbs_g'] ?? 0,
            'fat': foodJson['fat_g'] ?? 0,
            'fiber': foodJson['fiber_g'] ?? 0,
            'description': description,
          };
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ ChatGPT analyzed your food!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API Key. Please add your OpenAI API key.');
      } else if (response.statusCode == 429) {
        final error = jsonDecode(response.body);
        final errorType = error['error']?['type'] ?? 'unknown';
        if (errorType == 'insufficient_quota') {
          throw Exception('OpenAI Quota Exceeded: Your account has hit the API usage limit. Please check your OpenAI billing and plan at https://platform.openai.com/account/billing/overview');
        } else {
          throw Exception('Rate Limited: Too many requests. Please try again in a moment.');
        }
      } else {
        throw Exception('Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      developer.log('ERROR during ChatGPT analysis: $e', name: 'ChatGPTFoodDetector');
      setState(() => _isAnalyzing = false);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Analysis failed: $e'),
          backgroundColor: Colors.red[800],
          duration: const Duration(seconds: 4),
        ),
      );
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
                color: const Color(0xFF10A37F).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10A37F), width: 2),
              ),
              child: const Icon(
                Icons.psychology,
                size: 60,
                color: Color(0xFF10A37F),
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
              'ChatGPT Food Detector needs your OpenAI API key',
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
                  _setupStep(1, 'Visit platform.openai.com/api-keys'),
                  const SizedBox(height: 8),
                  _setupStep(2, 'Create or copy your API key'),
                  const SizedBox(height: 8),
                  _setupStep(3, 'Tap the button below to paste key'),
                  const SizedBox(height: 8),
                  _setupStep(4, 'Start analyzing food!'),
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
                  backgroundColor: const Color(0xFF10A37F),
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
            color: const Color(0xFF10A37F),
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
          'ChatGPT Food Detector',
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
                          Text('Scan Food with ChatGPT AI', style: TextStyle(color: Colors.white54)),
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
                      CircularProgressIndicator(color: Color(0xFF10A37F)),
                      SizedBox(height: 15),
                      Text(
                        'ChatGPT is analyzing...',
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
                        colors: [Color(0xFF10A37F), Color(0xFF0D7E62)],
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

                        // ChatGPT Badge
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.psychology, color: Colors.lightBlueAccent, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Powered by OpenAI GPT-4 Vision',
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

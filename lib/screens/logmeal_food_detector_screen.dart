import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class LogMealFoodDetector extends StatefulWidget {
  const LogMealFoodDetector({super.key});

  @override
  State<LogMealFoodDetector> createState() => _LogMealFoodDetectorState();
}

class _LogMealFoodDetectorState extends State<LogMealFoodDetector> {
  File? _image;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _foodData;
  final ImagePicker _picker = ImagePicker();
  String _apiKey = '';
  bool _apiKeySet = false;

  // Non-food items to reject - COMPREHENSIVE list for strict food-only validation
  final Set<String> _nonFoodKeywords = {
    // People & Body
    'person', 'people', 'human', 'face', 'head', 'hand', 'finger', 'body', 'male', 'female', 'boy', 'girl', 'man', 'woman', 'child', 'adult',
    // Vehicles
    'car', 'vehicle', 'bike', 'motorcycle', 'truck', 'bus', 'bicycle', 'scooter', 'ktm', 'harley',
    // Animals
    'dog', 'cat', 'animal', 'pet', 'bird', 'fish', 'cow', 'horse', 'sheep', 'pig', 'chicken',
    // Furniture & Rooms
    'table', 'chair', 'furniture', 'wall', 'door', 'window', 'room', 'house', 'building', 'outdoor', 'indoor',
    // Electronics
    'phone', 'computer', 'laptop', 'keyboard', 'mouse', 'electronics', 'screen', 'monitor', 'camera',
    // Objects & Things
    'book', 'paper', 'document', 'text', 'writing', 'pen', 'pencil', 'toy', 'ball', 'bottle',
    // Nature
    'landscape', 'sky', 'tree', 'plant', 'flower', 'grass', 'rock', 'mountain', 'road', 'street', 'beach', 'water', 'ocean', 'river', 'lake', 'forest', 'nature',
    // Clothing
    'shirt', 'pants', 'shoe', 'hat', 'dress', 'coat', 'clothing', 'clothes',
    // Misc
    'background', 'outdoor setting', 'blurred', 'visible', 'display', 'image',
  };

  @override
  void initState() {
    super.initState();
    _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _apiKey = prefs.getString('logmeal_api_key') ?? '';
      _apiKeySet = _apiKey.isNotEmpty;
    });
  }

  void _showApiKeyDialog() {
    if (!mounted) return;
    final controller = TextEditingController(text: _apiKey);
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('LogMeal API Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your LogMeal API key\n(Get it from https://apptestuser.logmeal.es)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(
                hintText: 'Your API key...',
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
              await prefs.setString('logmeal_api_key', controller.text);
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

  Future<void> _pickImage(ImageSource source) async {
    if (!_apiKeySet) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please set your LogMeal API key first'),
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
        _analyzeWithLogMeal();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Error: Unable to pick image'),
          backgroundColor: Colors.red[800],
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _analyzeWithLogMeal() async {
    if (_image == null) return;

    setState(() => _isAnalyzing = true);

    try {
      // Read image and convert to base64
      final bytes = await _image!.readAsBytes();
      final base64Image = base64Encode(bytes);

      // Create request to LogMeal API
      final response = await http.post(
        Uri.parse('https://api.logmeal.es/v2/image/recognition/recognize'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'image': base64Image,
        }),
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);

        // Parse nutritional information from response
        List<dynamic> foods = jsonResponse['foods'] ?? [];
        
        if (foods.isNotEmpty) {
          final food = foods[0];
          final foodName = food['food_info']?['name'] ?? 'Unknown';
          
          // Validate that detected item is actually food
          if (_isNonFood(foodName)) {
            setState(() => _isAnalyzing = false);
            // No message shown - completely silent
            return;
          }
          
          setState(() {
            _isAnalyzing = false;
            _foodData = {
              'food_name': foodName,
              'portion_size': food['nutritional_info']?['serving_size'] ?? 'N/A',
              'calories': food['nutritional_info']?['kcal'] ?? 0,
              'protein': food['nutritional_info']?['protein'] ?? 0,
              'carbs': food['nutritional_info']?['carbs'] ?? 0,
              'fat': food['nutritional_info']?['fat'] ?? 0,
              'fiber': food['nutritional_info']?['fiber'] ?? 0,
              'confidence': (food['probability'] ?? 0).toDouble(),
            };
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✓ Food recognized: $foodName'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          throw Exception('❌ No food detected in the image. Please take a food photo.');
        }
      } else if (response.statusCode == 401) {
        throw Exception('Invalid API Key. Please check your LogMeal API key.');
      } else if (response.statusCode == 429) {
        throw Exception('Rate Limited: Too many requests. Please try again in a moment.');
      } else {
        throw Exception('Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      setState(() => _isAnalyzing = false);
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Analysis failed: Unable to process image'),
          backgroundColor: Colors.red[800],
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  /// Validates if a detected item is actually food
  bool _isNonFood(String itemName) {
    final itemLower = itemName.toLowerCase();
    return _nonFoodKeywords.any((keyword) => 
        itemLower.contains(keyword) || keyword.contains(itemLower));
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
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Image.asset(
                'assets/fitness_logo.png.jpg',
                width: 120,
                height: 120,
                fit: BoxFit.contain,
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
              'LogMeal Food AI needs your API key',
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
                  _setupStep(1, 'Visit https://apptestuser.logmeal.es'),
                  const SizedBox(height: 8),
                  _setupStep(2, 'Create account or login'),
                  const SizedBox(height: 8),
                  _setupStep(3, 'Get your API key'),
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
                  backgroundColor: const Color(0xFFFF6B35),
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
            color: const Color(0xFFFF6B35),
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
          'LogMeal Food AI',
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
                          Text('Scan Food with LogMeal AI', style: TextStyle(color: Colors.white54)),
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
                      CircularProgressIndicator(color: Color(0xFFFF6B35)),
                      SizedBox(height: 15),
                      Text(
                        'LogMeal is analyzing...',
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
                        colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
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
                              child: Image.asset(
                                'assets/fitness_logo.png.jpg',
                                width: 28,
                                height: 28,
                                fit: BoxFit.contain,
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

                        // LogMeal Badge
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.restaurant_menu, color: Colors.orangeAccent, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Powered by LogMeal AI',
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

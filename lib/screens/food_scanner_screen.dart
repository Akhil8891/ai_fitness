import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class FoodScannerScreen extends StatefulWidget {
  const FoodScannerScreen({super.key});

  @override
  State<FoodScannerScreen> createState() => _FoodScannerScreenState();
}

class _FoodScannerScreenState extends State<FoodScannerScreen> {
  File? _image;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _nutritionData;

  final ImagePicker _picker = ImagePicker();

  // 1. Pick Image Logic
  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(source: source);

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _nutritionData = null; // Reset previous result
      });
      _analyzeFood();
    }
  }

  // 2. Mock AI Analysis Logic
  Future<void> _analyzeFood() async {
    setState(() => _isAnalyzing = true);

    // Simulate Network Delay (2.5 seconds)
    await Future.delayed(const Duration(milliseconds: 2500));

    // Demo Data
    setState(() {
      _isAnalyzing = false;
      _nutritionData = {
        "name": "Grilled Chicken Salad",
        "calories": 350,
        "protein": "32g",
        "carbs": "12g",
        "fat": "18g",
        "healthScore": "A+"
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("AI Nutrition Scanner", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // --- IMAGE PREVIEW AREA ---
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
                    // --- FIX: Added 'const' here ---
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 60),
                          SizedBox(height: 10),
                          Text("No Image Selected", style: TextStyle(color: Colors.white54)),
                        ],
                      )
                    : null,
              ),
            ),

            const SizedBox(height: 20),

            // --- RESULT CARD (Animated) ---
            if (_isAnalyzing)
              // --- FIX: Added 'const' here ---
              const Expanded(
                flex: 2,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Color(0xFFD0FD3E)),
                      SizedBox(height: 15),
                      Text("Analyzing Food...", style: TextStyle(color: Colors.white, fontSize: 16)),
                    ],
                  ),
                ),
              )
            else if (_nutritionData != null)
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD0FD3E), // Lime Green
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _nutritionData!['name'],
                            style: const TextStyle(color: Colors.black, fontSize: 22, fontWeight: FontWeight.w900),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(15)),
                            child: Text(_nutritionData!['healthScore'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          )
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text("${_nutritionData!['calories']} kcal", style: const TextStyle(color: Colors.black54, fontSize: 18, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      
                      // Macros Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _MacroItem(label: "Protein", value: _nutritionData!['protein']),
                          _MacroItem(label: "Carbs", value: _nutritionData!['carbs']),
                          _MacroItem(label: "Fat", value: _nutritionData!['fat']),
                        ],
                      )
                    ],
                  ),
                ),
              )
            else
              const Expanded(flex: 2, child: SizedBox()),

            const SizedBox(height: 20),

            // --- ACTION BUTTONS ---
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera),
                    label: const Text("CAMERA"),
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
                    label: const Text("GALLERY"),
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

class _MacroItem extends StatelessWidget {
  final String label;
  final String value;

  const _MacroItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
      ],
    );
  }
}
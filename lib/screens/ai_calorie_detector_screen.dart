import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

class AICalorieDetector extends StatefulWidget {
  const AICalorieDetector({super.key});

  @override
  State<AICalorieDetector> createState() => _AICalorieDetectorState();
}

class _AICalorieDetectorState extends State<AICalorieDetector> {
  File? _image;
  bool _isAnalyzing = false;
  Map<String, dynamic>? _calorieData;
  final ImagePicker _picker = ImagePicker();
  final ImageLabeler _imageLabeler = ImageLabeler(options: ImageLabelerOptions(confidenceThreshold: 0.5));

  // Non-food items to reject - EXPANDED LIST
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
    'landscape', 'sky', 'tree', 'plant', 'flower', 'grass', 'rock', 'mountain', 'road', 'street',
    'beach', 'water', 'ocean', 'river', 'lake', 'forest', 'nature',
    // Clothing
    'shirt', 'pants', 'shoe', 'hat', 'dress', 'coat', 'clothing', 'clothes',
    // Misc
    'background', 'outdoor setting', 'blurred', 'visible', 'display', 'image',
  };

  // Comprehensive Calorie Database with ML-optimized keywords
  final Map<String, Map<String, dynamic>> _calorieDatabase = {
    // PROTEINS
    'chicken_breast': {
      'name': 'Chicken Breast',
      'caloriesPerGram': 1.65,
      'defaultGrams': 150,
      'protein': 31,
      'carbs': 0,
      'fat': 3.6,
      'icon': Icons.restaurant,
      'color': Colors.brown,
      'keywords': ['chicken', 'poultry', 'breast', 'grilled', 'roasted', 'meat', 'fowl', 'bird'],
    },
    'salmon': {
      'name': 'Salmon Fillet',
      'caloriesPerGram': 2.08,
      'defaultGrams': 150,
      'protein': 25,
      'carbs': 0,
      'fat': 11,
      'icon': Icons.food_bank,
      'color': Colors.pink,
      'keywords': ['salmon', 'fish', 'seafood', 'fillet', 'trout', 'pink fish', 'oily fish'],
    },
    'beef': {
      'name': 'Beef Steak',
      'caloriesPerGram': 2.71,
      'defaultGrams': 150,
      'protein': 26,
      'carbs': 0,
      'fat': 17,
      'icon': Icons.restaurant,
      'color': Colors.deepOrange,
      'keywords': ['beef', 'steak', 'meat', 'red meat', 'sirloin', 'ribeye', 'ground beef'],
    },
    'egg': {
      'name': 'Egg (Large)',
      'caloriesPerGram': 1.55,
      'defaultGrams': 50,
      'protein': 6,
      'carbs': 0.6,
      'fat': 5,
      'icon': Icons.egg,
      'color': Colors.yellow,
      'keywords': ['egg', 'eggs', 'boiled', 'fried', 'scrambled', 'omelette', 'yolk'],
    },
    'tuna': {
      'name': 'Tuna (Canned)',
      'caloriesPerGram': 0.99,
      'defaultGrams': 100,
      'protein': 26,
      'carbs': 0,
      'fat': 0.5,
      'icon': Icons.food_bank,
      'color': Colors.blue,
      'keywords': ['tuna', 'fish', 'canned', 'seafood', 'flaked'],
    },
    'shrimp': {
      'name': 'Shrimp',
      'caloriesPerGram': 0.99,
      'defaultGrams': 100,
      'protein': 24,
      'carbs': 0,
      'fat': 0.3,
      'icon': Icons.food_bank,
      'color': Colors.orange,
      'keywords': ['shrimp', 'prawn', 'seafood', 'shellfish'],
    },
    'pork': {
      'name': 'Pork Chop',
      'caloriesPerGram': 2.42,
      'defaultGrams': 150,
      'protein': 27,
      'carbs': 0,
      'fat': 14,
      'icon': Icons.restaurant,
      'color': Colors.brown,
      'keywords': ['pork', 'chop', 'loin', 'ribs', 'ham'],
    },
    'turkey': {
      'name': 'Turkey Breast',
      'caloriesPerGram': 1.29,
      'defaultGrams': 150,
      'protein': 29,
      'carbs': 0,
      'fat': 1.3,
      'icon': Icons.restaurant,
      'color': Colors.amber,
      'keywords': ['turkey', 'poultry', 'breast', 'ground turkey'],
    },
    
    // GRAINS & CARBS
    'rice_white': {
      'name': 'White Rice (Cooked)',
      'caloriesPerGram': 1.3,
      'defaultGrams': 150,
      'protein': 2.7,
      'carbs': 28,
      'fat': 0.3,
      'icon': Icons.rice_bowl,
      'color': Colors.amber,
      'keywords': ['rice', 'white rice', 'grain', 'cooked rice', 'steamed'],
    },
    'rice_brown': {
      'name': 'Brown Rice (Cooked)',
      'caloriesPerGram': 1.12,
      'defaultGrams': 150,
      'protein': 3.5,
      'carbs': 24,
      'fat': 1,
      'icon': Icons.rice_bowl,
      'color': Colors.brown,
      'keywords': ['brown rice', 'rice', 'grain', 'whole grain'],
    },
    'pasta': {
      'name': 'Pasta (Cooked)',
      'caloriesPerGram': 1.31,
      'defaultGrams': 150,
      'protein': 5,
      'carbs': 25,
      'fat': 1.1,
      'icon': Icons.lunch_dining,
      'color': Colors.orange,
      'keywords': ['pasta', 'noodle', 'spaghetti', 'penne', 'linguine', 'cooked pasta'],
    },
    'bread': {
      'name': 'Whole Wheat Bread',
      'caloriesPerGram': 2.85,
      'defaultGrams': 35,
      'protein': 4,
      'carbs': 14,
      'fat': 1,
      'icon': Icons.bakery_dining,
      'color': Colors.brown,
      'keywords': ['bread', 'toast', 'wheat', 'slice', 'loaf', 'baked'],
    },
    'oats': {
      'name': 'Oatmeal (Cooked)',
      'caloriesPerGram': 0.68,
      'defaultGrams': 150,
      'protein': 2.4,
      'carbs': 12,
      'fat': 1.4,
      'icon': Icons.breakfast_dining,
      'color': Colors.amber,
      'keywords': ['oats', 'oatmeal', 'porridge', 'cereal', 'breakfast'],
    },
    'potato': {
      'name': 'Baked Potato',
      'caloriesPerGram': 0.77,
      'defaultGrams': 150,
      'protein': 2,
      'carbs': 17,
      'fat': 0.1,
      'icon': Icons.lunch_dining,
      'color': Colors.brown,
      'keywords': ['potato', 'baked', 'sweet potato', 'tuber', 'starch'],
    },
    'quinoa': {
      'name': 'Quinoa (Cooked)',
      'caloriesPerGram': 1.2,
      'defaultGrams': 150,
      'protein': 8,
      'carbs': 22,
      'fat': 2,
      'icon': Icons.grain,
      'color': Colors.orange,
      'keywords': ['quinoa', 'grain', 'seed', 'superfood'],
    },

    // VEGETABLES
    'broccoli': {
      'name': 'Broccoli',
      'caloriesPerGram': 0.34,
      'defaultGrams': 150,
      'protein': 2.8,
      'carbs': 7,
      'fat': 0.4,
      'icon': Icons.local_florist,
      'color': Colors.green,
      'keywords': ['broccoli', 'florets', 'green', 'cruciferous', 'vegetable'],
    },
    'spinach': {
      'name': 'Spinach',
      'caloriesPerGram': 0.23,
      'defaultGrams': 150,
      'protein': 2.7,
      'carbs': 3.6,
      'fat': 0.4,
      'icon': Icons.local_florist,
      'color': Colors.green,
      'keywords': ['spinach', 'leafy', 'green', 'salad', 'cooked spinach'],
    },
    'carrot': {
      'name': 'Carrot',
      'caloriesPerGram': 0.41,
      'defaultGrams': 100,
      'protein': 0.9,
      'carbs': 10,
      'fat': 0.2,
      'icon': Icons.local_florist,
      'color': Colors.orange,
      'keywords': ['carrot', 'orange vegetable', 'root', 'raw'],
    },
    'tomato': {
      'name': 'Tomato',
      'caloriesPerGram': 0.18,
      'defaultGrams': 150,
      'protein': 0.9,
      'carbs': 3.9,
      'fat': 0.2,
      'icon': Icons.lunch_dining,
      'color': Colors.red,
      'keywords': ['tomato', 'red', 'vegetable', 'fresh'],
    },
    'cucumber': {
      'name': 'Cucumber',
      'caloriesPerGram': 0.15,
      'defaultGrams': 150,
      'protein': 0.65,
      'carbs': 3.6,
      'fat': 0.1,
      'icon': Icons.local_florist,
      'color': Colors.green,
      'keywords': ['cucumber', 'green', 'fresh', 'salad'],
    },
    'bell_pepper': {
      'name': 'Bell Pepper',
      'caloriesPerGram': 0.31,
      'defaultGrams': 150,
      'protein': 1,
      'carbs': 6,
      'fat': 0.3,
      'icon': Icons.local_florist,
      'color': Colors.red,
      'keywords': ['pepper', 'bell pepper', 'capsicum', 'red', 'yellow', 'green pepper'],
    },
    'lettuce': {
      'name': 'Lettuce (Salad)',
      'caloriesPerGram': 0.15,
      'defaultGrams': 150,
      'protein': 1.2,
      'carbs': 2.9,
      'fat': 0.3,
      'icon': Icons.local_florist,
      'color': Colors.lightGreen,
      'keywords': ['lettuce', 'salad', 'greens', 'leafy', 'romaine'],
    },
    'onion': {
      'name': 'Onion',
      'caloriesPerGram': 0.40,
      'defaultGrams': 100,
      'protein': 1.1,
      'carbs': 9,
      'fat': 0.1,
      'icon': Icons.local_florist,
      'color': Colors.amber,
      'keywords': ['onion', 'white', 'red onion', 'cooking'],
    },

    // FRUITS
    'banana': {
      'name': 'Banana',
      'caloriesPerGram': 0.89,
      'defaultGrams': 120,
      'protein': 1.1,
      'carbs': 27,
      'fat': 0.3,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.yellow,
      'keywords': ['banana', 'yellow', 'fruit', 'tropical', 'potassium'],
    },
    'apple': {
      'name': 'Apple',
      'caloriesPerGram': 0.52,
      'defaultGrams': 182,
      'protein': 0.26,
      'carbs': 25,
      'fat': 0.17,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.red,
      'keywords': ['apple', 'red', 'green', 'fruit', 'crisp'],
    },
    'orange': {
      'name': 'Orange',
      'caloriesPerGram': 0.47,
      'defaultGrams': 150,
      'protein': 0.9,
      'carbs': 12,
      'fat': 0.3,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.orange,
      'keywords': ['orange', 'citrus', 'fruit', 'juice'],
    },
    'strawberry': {
      'name': 'Strawberry',
      'caloriesPerGram': 0.32,
      'defaultGrams': 150,
      'protein': 0.8,
      'carbs': 7,
      'fat': 0.3,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.red,
      'keywords': ['strawberry', 'berry', 'red fruit', 'fresh'],
    },
    'blueberry': {
      'name': 'Blueberry',
      'caloriesPerGram': 0.57,
      'defaultGrams': 150,
      'protein': 0.7,
      'carbs': 21,
      'fat': 0.3,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.blue,
      'keywords': ['blueberry', 'berry', 'blue', 'antioxidant'],
    },
    'grape': {
      'name': 'Grapes',
      'caloriesPerGram': 0.67,
      'defaultGrams': 150,
      'protein': 0.6,
      'carbs': 27,
      'fat': 0.3,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.purple,
      'keywords': ['grape', 'grapes', 'fruit', 'purple', 'cluster'],
    },
    'watermelon': {
      'name': 'Watermelon',
      'caloriesPerGram': 0.30,
      'defaultGrams': 150,
      'protein': 0.6,
      'carbs': 11,
      'fat': 0.2,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.red,
      'keywords': ['watermelon', 'melon', 'red', 'summer', 'refreshing'],
    },
    'mango': {
      'name': 'Mango',
      'caloriesPerGram': 0.60,
      'defaultGrams': 165,
      'protein': 0.82,
      'carbs': 25,
      'fat': 0.27,
      'icon': Icons.emoji_food_beverage,
      'color': Colors.orange,
      'keywords': ['mango', 'tropical', 'fruit', 'yellow', 'sweet'],
    },

    // DAIRY
    'yogurt': {
      'name': 'Greek Yogurt',
      'caloriesPerGram': 0.59,
      'defaultGrams': 150,
      'protein': 10,
      'carbs': 3.6,
      'fat': 0.4,
      'icon': Icons.lunch_dining,
      'color': Colors.white,
      'keywords': ['yogurt', 'greek', 'dairy', 'culture', 'plain'],
    },
    'milk': {
      'name': 'Milk (Whole)',
      'caloriesPerGram': 0.64,
      'defaultGrams': 200,
      'protein': 7.6,
      'carbs': 11,
      'fat': 7.4,
      'icon': Icons.local_drink,
      'color': Colors.white,
      'keywords': ['milk', 'dairy', 'whole milk', 'white', 'drink'],
    },
    'cheese': {
      'name': 'Cheddar Cheese',
      'caloriesPerGram': 4.03,
      'defaultGrams': 28,
      'protein': 7,
      'carbs': 0.4,
      'fat': 9.3,
      'icon': Icons.lunch_dining,
      'color': Colors.orange,
      'keywords': ['cheese', 'cheddar', 'dairy', 'slice', 'hard cheese'],
    },

    // NUTS & SEEDS
    'almonds': {
      'name': 'Almonds (1 oz)',
      'caloriesPerGram': 5.85,
      'defaultGrams': 28,
      'protein': 6,
      'carbs': 6,
      'fat': 14,
      'icon': Icons.grain,
      'color': Colors.amber,
      'keywords': ['almond', 'nuts', 'seeds', 'snack', 'tree nut'],
    },
    'peanuts': {
      'name': 'Peanuts',
      'caloriesPerGram': 5.67,
      'defaultGrams': 28,
      'protein': 7,
      'carbs': 5,
      'fat': 14,
      'icon': Icons.grain,
      'color': Colors.brown,
      'keywords': ['peanut', 'nuts', 'legume', 'snack'],
    },
    'peanut_butter': {
      'name': 'Peanut Butter',
      'caloriesPerGram': 5.88,
      'defaultGrams': 32,
      'protein': 8,
      'carbs': 4,
      'fat': 16,
      'icon': Icons.lunch_dining,
      'color': Colors.brown,
      'keywords': ['peanut butter', 'spread', 'butter', 'creamy'],
    },

    // LEGUMES
    'beans': {
      'name': 'Black Beans (Cooked)',
      'caloriesPerGram': 0.84,
      'defaultGrams': 150,
      'protein': 8.9,
      'carbs': 20,
      'fat': 0.5,
      'icon': Icons.lunch_dining,
      'color': Colors.black,
      'keywords': ['beans', 'legume', 'black beans', 'cooked', 'protein'],
    },
    'chickpeas': {
      'name': 'Chickpeas (Cooked)',
      'caloriesPerGram': 1.19,
      'defaultGrams': 150,
      'protein': 15,
      'carbs': 35,
      'fat': 4,
      'icon': Icons.grain,
      'color': Colors.amber,
      'keywords': ['chickpea', 'garbanzo', 'legume', 'hummus'],
    },
    'lentils': {
      'name': 'Lentils (Cooked)',
      'caloriesPerGram': 1.16,
      'defaultGrams': 150,
      'protein': 9,
      'carbs': 20,
      'fat': 0.4,
      'icon': Icons.lunch_dining,
      'color': Colors.red,
      'keywords': ['lentil', 'legume', 'red lentil', 'protein'],
    },

    // PROCESSED
    'pizza': {
      'name': 'Pizza Slice',
      'caloriesPerGram': 2.86,
      'defaultGrams': 100,
      'protein': 12,
      'carbs': 36,
      'fat': 11,
      'icon': Icons.lunch_dining,
      'color': Colors.orange,
      'keywords': ['pizza', 'slice', 'cheese', 'italian', 'crust'],
    },
    'burger': {
      'name': 'Hamburger',
      'caloriesPerGram': 2.17,
      'defaultGrams': 150,
      'protein': 15,
      'carbs': 37,
      'fat': 10,
      'icon': Icons.lunch_dining,
      'color': Colors.brown,
      'keywords': ['burger', 'hamburger', 'sandwich', 'fast food', 'meat'],
    },
    'fries': {
      'name': 'French Fries',
      'caloriesPerGram': 3.17,
      'defaultGrams': 100,
      'protein': 3.4,
      'carbs': 36,
      'fat': 15,
      'icon': Icons.lunch_dining,
      'color': Colors.amber,
      'keywords': ['fries', 'french', 'chips', 'fried', 'potatoes'],
    },
    'salad': {
      'name': 'Mixed Salad',
      'caloriesPerGram': 0.35,
      'defaultGrams': 200,
      'protein': 2,
      'carbs': 5,
      'fat': 0.3,
      'icon': Icons.local_florist,
      'color': Colors.green,
      'keywords': ['salad', 'mixed', 'greens', 'leafy', 'fresh'],
    },
  };

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _calorieData = null;
        });
        _analyzeCalories();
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

  Future<void> _analyzeCalories() async {
    if (_image == null) return;

    setState(() => _isAnalyzing = true);

    try {
      // Use ML Kit to detect labels in the image
      final InputImage inputImage = InputImage.fromFile(_image!);
      final List<ImageLabel> labels = await _imageLabeler.processImage(inputImage);

      if (!mounted) return;

      // Validate that image contains food, not non-food items
      final foodValidation = _validateFoodDetection(labels);
      if (!foodValidation['isFood']) {
        setState(() {
          _isAnalyzing = false;
          _image = null; // Clear the image preview
          _calorieData = null; // Drop stale descriptions
        });
        // No message shown - completely silent
        return;
      }

      // Find best matching food from detected labels
      final detectedFood = _matchFoodFromLabels(labels);

      if (!mounted) return;

      if (detectedFood != null && (detectedFood['confidence'] as double) > 0.35) {
        // Calculate nutritional values for detected portion
        final defaultGrams = (detectedFood['defaultGrams'] as int?) ?? 100;
        final caloriesPerGram = (detectedFood['caloriesPerGram'] as double?) ?? 1.0;
        final totalCalories = (defaultGrams * caloriesPerGram).toStringAsFixed(0);
        final proteinPer100 = ((detectedFood['protein'] as num?) ?? 0).toDouble();
        final carbsPer100 = ((detectedFood['carbs'] as num?) ?? 0).toDouble();
        final fatPer100 = ((detectedFood['fat'] as num?) ?? 0).toDouble();
        
        setState(() {
          _isAnalyzing = false;
          _calorieData = {
            'name': detectedFood['name'],
            'grams': defaultGrams,
            'calories': totalCalories,
            'protein': (proteinPer100 * (defaultGrams / 100)).toStringAsFixed(1),
            'carbs': (carbsPer100 * (defaultGrams / 100)).toStringAsFixed(1),
            'fat': (fatPer100 * (defaultGrams / 100)).toStringAsFixed(1),
            'color': detectedFood['color'],
            'icon': detectedFood['icon'],
            'confidence': detectedFood['confidence'],
            'caloriesPerGram': caloriesPerGram,
          };
        });
        
        final confidencePercent = ((detectedFood['confidence'] as double) * 100).toStringAsFixed(0);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ Food detected ($confidencePercent% confident)! Adjust portion if needed.'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        setState(() {
          _isAnalyzing = false;
          _calorieData = null; // Clear any previous calorie data
        });
        // No message shown - just shows empty state
      }
    } catch (e) {
      setState(() => _isAnalyzing = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('❌ Unable to analyze image. Try another photo.'),
          backgroundColor: Colors.red[800],
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  /// Validates that detected items are food, not other objects - Completely silent rejection
  Map<String, dynamic> _validateFoodDetection(List<ImageLabel> labels) {
    if (labels.isEmpty) {
      return {
        'isFood': false,
        'message': '❌ No food visible in the image.',
      };
    }

    // Simple check: if any high-confidence non-food detected, reject immediately
    for (final label in labels) {
      final labelLower = label.label.toLowerCase();
      if (label.confidence > 0.5 && _nonFoodKeywords.any((keyword) => 
          labelLower.contains(keyword) || keyword.contains(labelLower))) {
        // Silently reject without any details
        return {'isFood': false, 'message': '❌ No food visible in the image.'};
      }
    }

    // Count non-food items
    int nonFoodCount = 0;
    for (final label in labels) {
      final labelLower = label.label.toLowerCase();
      if (_nonFoodKeywords.any((keyword) => 
          labelLower.contains(keyword) || keyword.contains(labelLower))) {
        nonFoodCount++;
      }
    }

    // If too many non-food items, reject
    if (nonFoodCount > labels.length * 0.3) {
      return {'isFood': false, 'message': '❌ No food visible in the image.'};
    }

    // Check if any food-like items exist
    bool hasFoodLike = labels.any((label) {
      final labelLower = label.label.toLowerCase();
      return label.confidence > 0.3 && !_nonFoodKeywords.any((keyword) => 
          labelLower.contains(keyword) || keyword.contains(labelLower));
    });

    if (!hasFoodLike) {
      return {'isFood': false, 'message': '❌ No food visible in the image.'};
    }

    return {'isFood': true, 'message': 'Food detected'};
  }

  // Advanced fuzzy matching algorithm with ML-grade accuracy
  Map<String, dynamic>? _matchFoodFromLabels(List<ImageLabel> labels) {
    if (labels.isEmpty) return null;

    double bestScore = 0;
    Map<String, dynamic>? bestMatch;
    final scoredMatches = <MapEntry<String, double>>[];

    for (final food in _calorieDatabase.values) {
      final keywords = (food['keywords'] as List<String>?)?.map((k) => k.toLowerCase()).toList() ?? [];
      
      double maxScore = 0;
      
      for (final label in labels) {
        final labelText = label.label.toLowerCase();
        final confidence = label.confidence;
        
        // 1. EXACT KEYWORD MATCH - Highest priority (120 points)
        if (keywords.contains(labelText)) {
          final score = confidence * 150 + 120;
          if (score > maxScore) maxScore = score;
        }
        
        // 2. LABEL CONTAINS KEYWORD (100 points)
        for (final keyword in keywords) {
          if (labelText.contains(keyword) && keyword.length > 2) {
            final score = confidence * 120 + 100;
            if (score > maxScore) maxScore = score;
          }
        }
        
        // 3. KEYWORD CONTAINS LABEL (80 points)
        for (final keyword in keywords) {
          if (keyword.contains(labelText) && labelText.length > 2) {
            final score = confidence * 100 + 80;
            if (score > maxScore) maxScore = score;
          }
        }
        
        // 4. SIMILARITY MATCH using Levenshtein distance (60-100 points)
        for (final keyword in keywords) {
          final similarity = _calculateSimilarity(labelText, keyword);
          if (similarity > 0.75) { // >75% similarity
            final score = (confidence * 80) + (similarity * 100);
            if (score > maxScore) maxScore = score;
          }
        }
        
        // 5. PARTIAL WORD MATCH (50 points)
        for (final keyword in keywords) {
          if ((labelText.length > 4 && keyword.contains(labelText.substring(0, labelText.length ~/ 2))) ||
              (keyword.length > 4 && labelText.contains(keyword.substring(0, keyword.length ~/ 2)))) {
            final score = confidence * 60 + 50;
            if (score > maxScore) maxScore = score;
          }
        }
      }
      
      if (maxScore > 0) {
        scoredMatches.add(MapEntry(food['name'], maxScore));
        if (maxScore > bestScore) {
          bestScore = maxScore;
          bestMatch = Map.from(food);
          bestMatch['confidence'] = bestScore / 250; // Normalize to 0-1
        }
      }
    }
    
    // Return best match silently
    return bestMatch;
  }

  // Calculate string similarity using Levenshtein distance
  double _calculateSimilarity(String s1, String s2) {
    final maxLen = (s1.length + s2.length) / 2;
    final distance = _levenshteinDistance(s1, s2);
    return 1.0 - (distance / maxLen);
  }

  // Levenshtein distance algorithm for fuzzy matching
  int _levenshteinDistance(String s1, String s2) {
    final len1 = s1.length;
    final len2 = s2.length;
    final d = List<List<int>>.generate(len1 + 1, (_) => List<int>.filled(len2 + 1, 0));

    for (int i = 0; i <= len1; i++) {
      d[i][0] = i;
    }
    for (int j = 0; j <= len2; j++) {
      d[0][j] = j;
    }

    for (int i = 1; i <= len1; i++) {
      for (int j = 1; j <= len2; j++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        d[i][j] = [d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost].reduce((a, b) => a < b ? a : b);
      }
    }

    return d[len1][len2];
  }

  @override
  void dispose() {
    _imageLabeler.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'AI Calorie Detector',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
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
                          Text('Scan Food to Detect Calories', style: TextStyle(color: Colors.white54)),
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
                      CircularProgressIndicator(color: Color(0xFFFF6B6B)),
                      SizedBox(height: 15),
                      Text(
                        'Analyzing with AI...',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              )
            else if (_calorieData != null)
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B6B),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Food name with icon and confidence
                        Row(
                          children: [
                            Icon(
                              Icons.local_fire_department,
                              color: Colors.white,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _calorieData!['name'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (_calorieData!['confidence'] != null)
                                    Text(
                                      'Confidence: ${(_calorieData!['confidence'] * 100).toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Main calorie display
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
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
                                '${_calorieData!['calories']} kcal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 42,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_calorieData!['grams']}g portion',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Macro breakdown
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
                              value: '${_calorieData!['protein']}g',
                              icon: Icons.egg,
                              color: Colors.yellow,
                            ),
                            _MacroBox(
                              label: 'Carbs',
                              value: '${_calorieData!['carbs']}g',
                              icon: Icons.grain,
                              color: Colors.amber,
                            ),
                            _MacroBox(
                              label: 'Fat',
                              value: '${_calorieData!['fat']}g',
                              icon: Icons.opacity,
                              color: Colors.orange,
                            ),
                          ],
                        ),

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
                ),
              )
            else
              const Expanded(flex: 2, child: SizedBox()),

            const SizedBox(height: 20),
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
          color: Colors.white.withValues(alpha: 0.15),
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

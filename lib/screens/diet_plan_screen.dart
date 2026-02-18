import 'package:flutter/material.dart';
import '../services/firebase_ai_service.dart';

class DietPlanScreen extends StatefulWidget {
  const DietPlanScreen({super.key});

  @override
  State<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  final FirebaseAiService _aiService = FirebaseAiService();
  final TextEditingController _calorieController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _allergyController = TextEditingController();

  final List<String> _goalOptions = const [
    'Fat Loss',
    'Muscle Gain',
    'Maintenance',
    'Recomposition',
    'Personalised Diet Plan',
  ];

  final List<String> _activityOptions = const [
    'Light (1-2x/week)',
    'Moderate (3-4x/week)',
    'Intense (5-6x/week)',
    'Athlete (2x/day)',
  ];

  final List<String> _dietPreferences = const [
    'High-protein',
    'Low-carb',
    'Vegetarian',
    'Vegan',
    'Gluten-free',
    'Dairy-free',
    'Mediterranean',
    'Pescatarian',
  ];

  String _selectedGoal = 'Fat Loss';
  String _activityLevel = 'Moderate (3-4x/week)';
  final Set<String> _selectedPrefs = {'High-protein'};
  int _mealsPerDay = 4;
  int _days = 3;
  bool _aiSuggestCalories = true;
  bool _loading = false;
  Map<String, dynamic>? _plan;
  String? _error;

  @override
  void dispose() {
    _calorieController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _allergyController.dispose();
    super.dispose();
  }

  Future<void> _generatePlan() async {
    final calories = int.tryParse(_calorieController.text.trim());
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());

    if (!_aiSuggestCalories && (calories == null || calories < 1200)) {
      _showSnack('Enter a realistic calorie target (>= 1200)');
      return;
    }

    if (_selectedGoal == 'Personalised Diet Plan') {
      if (height == null || weight == null) {
        _showSnack('Enter valid height and weight for a personalised plan');
        return;
      }

      if (height < 100 || height > 250) {
        _showSnack('Height must be between 100 and 250 cm');
        return;
      }

      if (weight < 30 || weight > 250) {
        _showSnack('Weight must be between 30 and 250 kg');
        return;
      }
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final result = await _aiService.generatePersonalizedDietPlan(
      goal: _selectedGoal,
      dailyCalories: _aiSuggestCalories ? null : calories,
      dietaryPreferences: _selectedPrefs.toList(),
      allergies: _allergyController.text.trim().isEmpty
          ? []
          : _allergyController.text.trim().split(',').map((e) => e.trim()).toList(),
      activityLevel: _activityLevel,
      mealsPerDay: _mealsPerDay,
      days: _days,
      heightCm: height,
      weightKg: weight,
    );

    if (!mounted) return;

    setState(() {
      _loading = false;
      if (result['success'] == true) {
        _plan = result['plan'] as Map<String, dynamic>;
      } else {
        _plan = null;
        _error = result['error']?.toString() ?? 'Unable to generate plan';
      }
    });

    if (_error != null) {
      _showSnack(_error!);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1221),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('AI Diet Planner', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroCard(theme),
            const SizedBox(height: 16),
            _buildInputCard(theme),
            const SizedBox(height: 16),
            _buildPreferencesChips(theme),
            const SizedBox(height: 16),
            _buildGenerateButton(),
            const SizedBox(height: 20),
            if (_loading)
              const Center(child: CircularProgressIndicator()),
            if (!_loading && _plan != null) ...[
              _buildMacroOverview(),
              const SizedBox(height: 12),
              _buildPlanDays(),
              const SizedBox(height: 12),
              _buildShoppingList(),
              if ((_plan?['notes'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                _buildNotes(),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0EA5E9), Color(0xFF6366F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.restaurant, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Personalized diet plan',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'AI builds a structured meal plan with macros, hydration tips, and a shopping list.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedGoal,
                  decoration: const InputDecoration(
                    labelText: 'Goal',
                    filled: true,
                    fillColor: Color(0xFF0F172A),
                  ),
                  items: _goalOptions
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (value) => setState(() => _selectedGoal = value ?? _selectedGoal),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _activityLevel,
                  decoration: const InputDecoration(
                    labelText: 'Activity level',
                    filled: true,
                    fillColor: Color(0xFF0F172A),
                  ),
                  items: _activityOptions
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (value) => setState(() => _activityLevel = value ?? _activityLevel),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _calorieController,
            keyboardType: TextInputType.number,
            enabled: !_aiSuggestCalories,
            decoration: InputDecoration(
              labelText: _aiSuggestCalories ? 'Daily calories target (AI will suggest)' : 'Daily calories target',
              filled: true,
              fillColor: const Color(0xFF0F172A),
              suffixText: 'kcal',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            value: _aiSuggestCalories,
            activeThumbColor: const Color(0xFF22D3EE),
            contentPadding: EdgeInsets.zero,
            title: const Text('AI suggest calories'),
            subtitle: const Text('Uses goal, height, weight and activity level'),
            onChanged: (value) {
              setState(() {
                _aiSuggestCalories = value;
              });
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _heightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Height',
                    filled: true,
                    fillColor: Color(0xFF0F172A),
                    suffixText: 'cm',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Weight',
                    filled: true,
                    fillColor: Color(0xFF0F172A),
                    suffixText: 'kg',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _allergyController,
            decoration: const InputDecoration(
              labelText: 'Allergies or foods to avoid',
              hintText: 'e.g. nuts, shellfish',
              filled: true,
              fillColor: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Meals per day', style: TextStyle(color: Colors.white70)),
                    Slider(
                      value: _mealsPerDay.toDouble(),
                      min: 3,
                      max: 6,
                      divisions: 3,
                      label: '$_mealsPerDay meals',
                      onChanged: (val) => setState(() => _mealsPerDay = val.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Days to plan', style: TextStyle(color: Colors.white70)),
                    Slider(
                      value: _days.toDouble(),
                      min: 3,
                      max: 7,
                      divisions: 4,
                      label: '$_days days',
                      onChanged: (val) => setState(() => _days = val.round()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesChips(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.tune, color: Colors.cyanAccent, size: 20),
              SizedBox(width: 8),
              Text('Diet preferences', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _dietPreferences.map((pref) {
              final isSelected = _selectedPrefs.contains(pref);
              return ChoiceChip(
                label: Text(pref),
                selected: isSelected,
                onSelected: (_) {
                  setState(() {
                    if (isSelected) {
                      _selectedPrefs.remove(pref);
                    } else {
                      _selectedPrefs.add(pref);
                    }
                  });
                },
                selectedColor: Colors.cyanAccent.withValues(alpha: 0.2),
                backgroundColor: const Color(0xFF0F172A),
                labelStyle: TextStyle(color: isSelected ? Colors.cyanAccent : Colors.white70),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF22D3EE),
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: _loading ? null : _generatePlan,
        icon: const Icon(Icons.auto_awesome),
        label: Text(_loading ? 'Generating...' : 'Generate with AI'),
      ),
    );
  }

  Widget _buildMacroOverview() {
    final plan = _plan ?? {};
    final macros = plan['macros'] as Map<String, dynamic>? ?? {};
    final target = plan['targetCalories'] ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, color: Colors.amber, size: 20),
              const SizedBox(width: 8),
              Text('Daily target: $target kcal', style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            children: [
              _macroChip('Protein', macros['protein'] ?? 0, Colors.cyanAccent),
              _macroChip('Carbs', macros['carbs'] ?? 0, Colors.blueAccent),
              _macroChip('Fat', macros['fat'] ?? 0, Colors.pinkAccent),
              _macroChip('Fiber', macros['fiber'] ?? 0, Colors.greenAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroChip(String label, dynamic value, Color color) {
    return Chip(
      label: Text('$label: ${value ?? 0}g'),
      backgroundColor: color.withValues(alpha: 0.15),
      labelStyle: TextStyle(color: color.withValues(alpha: 0.9)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildPlanDays() {
    final days = _plan?['days'] as List<dynamic>? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Daily breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        ...days.asMap().entries.map((entry) {
          final day = entry.value as Map<String, dynamic>;
          final meals = day['meals'] as List<dynamic>? ?? [];
          final snacks = (day['snacks'] as List<dynamic>? ?? []).join(', ');
          final hydration = day['hydration']?.toString() ?? '';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Day ${day['day'] ?? entry.key + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (hydration.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.local_drink, size: 16, color: Colors.lightBlueAccent),
                          const SizedBox(width: 4),
                          Text(hydration, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ...meals.map((meal) {
                  final mealMap = meal as Map<String, dynamic>;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(mealMap['name']?.toString() ?? 'Meal', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('${mealMap['calories'] ?? 0} kcal', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'P:${mealMap['protein'] ?? 0}g  C:${mealMap['carbs'] ?? 0}g  F:${mealMap['fat'] ?? 0}g',
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                        if ((mealMap['description'] as String?)?.isNotEmpty == true) ...[
                          const SizedBox(height: 4),
                          Text(mealMap['description'], style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ],
                    ),
                  );
                }),
                if (snacks.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.cookie, size: 16, color: Colors.orangeAccent),
                      const SizedBox(width: 6),
                      Expanded(child: Text('Snacks: $snacks', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                    ],
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildShoppingList() {
    final items = _plan?['shoppingList'] as List<dynamic>? ?? [];
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.shopping_bag, color: Colors.greenAccent, size: 20),
              SizedBox(width: 8),
              Text('Shopping list', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) => Chip(
              label: Text(item.toString()),
              backgroundColor: Colors.greenAccent.withValues(alpha: 0.15),
              labelStyle: const TextStyle(color: Colors.greenAccent),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            )).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotes() {
    final notes = _plan?['notes']?.toString() ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.info_outline, color: Colors.white70, size: 18),
              SizedBox(width: 6),
              Text('Coach notes', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          Text(notes, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

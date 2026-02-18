/// API Configuration Manager
/// Centralized management for all API keys
class APIConfig {
  // OpenAI GPT-4 Vision API Key
  static String openaiApiKey = '';
  
  // Check if API key is configured
  static bool get isOpenAIConfigured => openaiApiKey.isNotEmpty;
  
  // Initialize from stored preferences (call this in main.dart)
  static Future<void> initialize() async {
    // This will be loaded from SharedPreferences automatically
    // when the ChatGPT detector initializes
  }
}

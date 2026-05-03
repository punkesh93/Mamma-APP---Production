import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:prega_ai/core/constants/api_constants.dart';

class OpenRouterService {
  static final _client = http.Client();
  static const _model = "openai/gpt-3.5-turbo";

  String? get _apiKey {
    final key = dotenv.env['OPENROUTER_API_KEY'];
    if (key == null || key.isEmpty) {
      debugPrint("OPENROUTER_API_KEY not found in .env");
      return null;
    }
    return key;
  }

  /// Send a chat message with optional system prompt for pregnancy-aware context
  Future<String> sendMessage({
    required String message,
    String? systemPrompt,
  }) async {
    final apiKey = _apiKey;
    if (apiKey == null) {
      return _generateFallbackResponse(message);
    }

    try {
      final response = await _client.post(
        Uri.parse(ApiConstants.openRouterBaseUrl),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'HTTP-Referer': ApiConstants.appReferer,
          'X-Title': ApiConstants.appTitle,
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            if (systemPrompt != null)
              {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': message},
          ],
          'temperature': 0.7,
          'max_tokens': 800,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final choices = data['choices'] as List?;
        if (choices != null && choices.isNotEmpty) {
          return choices[0]['message']['content'] ?? _generateFallbackResponse(message);
        }
      }
      debugPrint("OpenRouter API error: ${response.statusCode} ${response.body}");
      return _generateFallbackResponse(message);
    } on TimeoutException {
      debugPrint("OpenRouter API timeout");
      return "I'm taking a bit longer to respond. Please try again in a moment. 💫";
    } catch (e) {
      debugPrint("OpenRouter API error: $e");
      return _generateFallbackResponse(message);
    }
  }

  /// Generate a notification message with baby's weekly info
  Future<String> generateNotificationMessage({
    required int week,
    required String fruit,
    required double cm,
    required String milestone,
  }) async {
    final apiKey = _apiKey;
    if (apiKey == null) {
      return "Week $week — your baby is the size of a $fruit, about $cm cm. $milestone";
    }

    final prompt = "Generate a warm, encouraging pregnancy notification for week $week. Baby is the size of a $fruit ($cm cm). Key milestone: $milestone. Keep it under 100 characters and include an emoji.";
    return sendMessage(message: prompt);
  }

  /// Generate weekly insight notification
  Future<String> generateWeeklyNotification({
    required int nextWeek,
    required String nextFruit,
  }) async {
    final apiKey = _apiKey;
    if (apiKey == null) {
      return "Week $nextWeek starts tomorrow! Baby will be the size of a $nextFruit.";
    }

    final prompt = "Generate an exciting weekly pregnancy transition message. Next week is week $nextWeek and baby will be $nextFruit sized. Keep it under 100 characters with an emoji.";
    return sendMessage(message: prompt);
  }

  /// Get pregnancy-specific tips based on current week
  Future<String> getWeeklyTip(int week) async {
    final apiKey = _apiKey;
    if (apiKey == null) {
      return _getDefaultWeeklyTip(week);
    }

    final prompt = "Give one practical, evidence-based pregnancy tip for week $week. Keep it to 1-2 sentences. Include an emoji.";
    return sendMessage(message: prompt);
  }

  /// Analyze pregnancy health metrics and provide medical insights
  Future<String> analyzeMaternalMetrics({required String metricsPayload}) async {
    final prompt = "Analyze the following pregnancy health metrics and provide concise, supportive medical insights and advice. Remind the user to consult their doctor for personalized medical advice.\n\n$metricsPayload";
    return sendMessage(message: prompt, systemPrompt: "You are a maternal health AI assistant. Analyze metrics and provide supportive advice.");
  }

  /// Generate fallback response when API is unavailable
  String _generateFallbackResponse(String message) {
    final lowerMessage = message.toLowerCase();
    
    if (lowerMessage.contains('food') || lowerMessage.contains('eat') || lowerMessage.contains('diet')) {
      return "🥗 During pregnancy, focus on nutrient-dense foods: leafy greens, lean proteins, whole grains, and healthy fats. Avoid raw fish, unpasteurized dairy, and limit caffeine to 200mg daily. Always consult your doctor for personalized dietary advice.";
    }
    if (lowerMessage.contains('exercise') || lowerMessage.contains('workout') || lowerMessage.contains('yoga')) {
      return "🧘 Moderate exercise is generally safe and beneficial during pregnancy. Walking, swimming, and prenatal yoga are excellent choices. Avoid high-impact sports and exercises with fall risk. Always check with your healthcare provider first.";
    }
    if (lowerMessage.contains('sleep') || lowerMessage.contains('rest')) {
      return "😴 Aim for 7-9 hours of sleep. Left-side sleeping improves circulation. Use pillows between knees and under your belly for comfort. Short daytime naps are perfectly fine!";
    }
    if (lowerMessage.contains('water') || lowerMessage.contains('hydration') || lowerMessage.contains('drink')) {
      return "💧 Aim for 8-10 glasses of water daily during pregnancy. Proper hydration helps with amniotic fluid, nutrient transport, and can reduce swelling and constipation.";
    }
    if (lowerMessage.contains('vitamin') || lowerMessage.contains('supplement')) {
      return "💊 Prenatal vitamins with folic acid (400-800mcg), iron, calcium, and DHA are commonly recommended. Take them as directed by your healthcare provider — they don't replace a balanced diet but fill nutritional gaps.";
    }
    if (lowerMessage.contains('pain') || lowerMessage.contains('cramp') || lowerMessage.contains('ache')) {
      return "🤰 Mild aches and cramps are common as your body changes. Rest, warm compresses, and gentle stretching often help. However, severe or persistent pain should be reported to your doctor immediately.";
    }
    if (lowerMessage.contains('stress') || lowerMessage.contains('anxiety') || lowerMessage.contains('worried')) {
      return "💆 It's completely normal to feel anxious during pregnancy. Try deep breathing, meditation, light walks, or talking to a trusted friend. If stress feels overwhelming, speak with your healthcare provider about additional support.";
    }
    if (lowerMessage.contains('baby') || lowerMessage.contains('size') || lowerMessage.contains('development')) {
      return "👶 Your baby is growing rapidly! By the end of pregnancy, they'll go from a tiny seed to a fully formed little human. Regular prenatal checkups help ensure everything is on track. Ask your doctor about what to expect at each stage!";
    }
    if (lowerMessage.contains('hospital') || lowerMessage.contains('labor') || lowerMessage.contains('delivery')) {
      return "🏥 It's wise to prepare early! Pack essentials: comfortable clothes, toiletries, important documents, and baby supplies. Discuss your birth plan with your healthcare provider and tour the facility if possible.";
    }
    if (lowerMessage.contains('morning sickness') || lowerMessage.contains('nausea')) {
      return "🤢 Morning sickness affects up to 80% of pregnant women. Small, frequent meals, ginger tea, and vitamin B6 can help. If severe, your doctor may prescribe safe anti-nausea medication.";
    }
    if (lowerMessage.contains('breastfeeding') || lowerMessage.contains('nurse')) {
      return "🤱 Breastfeeding provides ideal nutrition and immunity for your baby. Consider attending a lactation class before delivery. Lactation consultants can provide invaluable support in the early days.";
    }
    if (lowerMessage.contains('travel') || lowerMessage.contains('flying')) {
      return "✈️ Travel is generally safe in the second trimester. Always wear a seatbelt, take frequent stretch breaks, stay hydrated, and carry your medical records. Consult your doctor before long trips.";
    }
    if (lowerMessage.contains('sex') || lowerMessage.contains('intimacy')) {
      return "❤️ Intimacy is generally safe during a normal pregnancy. Listen to your body and communicate with your partner. Discuss any concerns with your healthcare provider.";
    }
    
    return "💝 That's a great question about your pregnancy journey! I'd recommend discussing this with your healthcare provider for personalized guidance. In the meantime, stay hydrated, get plenty of rest, and take care of yourself. Is there anything else I can help you with?";
  }

  String _getDefaultWeeklyTip(int week) {
    if (week <= 12) {
      return "🌱 First trimester tip: Take your prenatal vitamin daily and rest when you need to. Fatigue is very normal right now.";
    } else if (week <= 27) {
      return "🌿 Second trimester tip: This is often the most comfortable period! Stay active with walks or prenatal yoga.";
    } else if (week <= 36) {
      return "🌸 Third trimester tip: Practice your breathing exercises and pack your hospital bag. You're getting close!";
    } else {
      return "🎉 Final weeks: Rest as much as possible, eat light meals, and stay in close contact with your healthcare provider.";
    }
  }
}

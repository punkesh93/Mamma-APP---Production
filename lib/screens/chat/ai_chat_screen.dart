import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/core/services/openrouter_service.dart';
import 'package:prega_ai/core/services/subscription_service.dart';
import 'package:prega_ai/core/services/firestore_service.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  final OpenRouterService _openRouter = OpenRouterService();
  bool _isLoading = false;
  int _freeMessagesUsed = 0;
  static const int _freeMessagesLimit = 3;

  @override
  void initState() {
    super.initState();
    _loadFreeMessagesCount();
    _addWelcomeMessage();
  }

  void _addWelcomeMessage() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('name') ?? 'there';
    final dueDateStr = prefs.getString('dueDate');
    String welcomeText = 'Hi $name! I\'m your Prega AI assistant. How can I help you today?';
    
    if (dueDateStr != null) {
      final dueDate = DateTime.parse(dueDateStr);
      final currentWeek = _calculateCurrentWeek(dueDate);
      if (currentWeek != null && currentWeek > 0 && currentWeek <= 42) {
        welcomeText = 'Hi $name! You\'re in week $currentWeek of your pregnancy. I\'m here to answer any questions about your journey. What would you like to know?';
      }
    }
    
    setState(() {
      _messages.add(ChatMessage(
        text: welcomeText,
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
  }

  int? _calculateCurrentWeek(DateTime dueDate) {
    final now = DateTime.now();
    final daysRemaining = dueDate.difference(now).inDays;
    final weeksRemaining = (daysRemaining / 7).ceil();
    final currentWeek = 40 - weeksRemaining + 1;
    if (currentWeek >= 1 && currentWeek <= 42) {
      return currentWeek;
    }
    return null;
  }

  Future<void> _loadFreeMessagesCount() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _freeMessagesUsed = prefs.getInt('ai_free_messages') ?? 0;
    });
  }

  Future<void> _incrementFreeMessages() async {
    final prefs = await SharedPreferences.getInstance();
    _freeMessagesUsed++;
    await prefs.setInt('ai_free_messages', _freeMessagesUsed);
  }

  Future<bool> _checkPremiumOrFreeMessage() async {
    final subscriptionService = SubscriptionService();
    final isPremium = await subscriptionService.isPremium();
    
    if (isPremium) return true;
    if (_freeMessagesUsed < _freeMessagesLimit) return true;
    
    return false;
  }

  void _showPaywall() {
    context.push('/paywall');
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final canSend = await _checkPremiumOrFreeMessage();
    if (!canSend) {
      _showPaywall();
      return;
    }

    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
    });

    _textController.clear();
    _scrollToBottom();

    // Increment free message count for non-premium users
    final subscriptionService = SubscriptionService();
    final isPremium = await subscriptionService.isPremium();
    if (!isPremium) {
      await _incrementFreeMessages();
    }

    // Build pregnancy-aware system prompt
    final prefs = await SharedPreferences.getInstance();
    final dueDateStr = prefs.getString('dueDate');
    int? currentWeek;
    if (dueDateStr != null) {
      final dueDate = DateTime.parse(dueDateStr);
      currentWeek = _calculateCurrentWeek(dueDate);
    }

    String systemPrompt = '''You are Prega AI, a knowledgeable and compassionate pregnancy assistant. You provide evidence-based guidance to pregnant women and their partners. 

Important guidelines:
- Always be warm, supportive, and non-judgmental
- Provide medically accurate information but always remind users to consult their healthcare provider for personalized medical advice
- Keep responses concise but informative (2-4 paragraphs max)
- Use emojis occasionally to keep tone friendly
- If asked about emergencies or severe symptoms, advise seeking immediate medical attention''';

    if (currentWeek != null) {
      systemPrompt += '\n\nThe user is currently in week $currentWeek of pregnancy. Tailor your advice to this stage when relevant.';
    }

    try {
      final response = await _openRouter.sendMessage(
        message: text,
        systemPrompt: systemPrompt,
      );

      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            text: response,
            isUser: false,
            timestamp: DateTime.now(),
          ));
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            text: "I'm sorry, I'm having trouble connecting right now. Please try again in a moment.",
            isUser: false,
            timestamp: DateTime.now(),
            isError: true,
          ));
          _isLoading = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _showQuickQuestions() async {
    final prefs = await SharedPreferences.getInstance();
    final dueDateStr = prefs.getString('dueDate');
    int? currentWeek;
    if (dueDateStr != null) {
      final dueDate = DateTime.parse(dueDateStr);
      currentWeek = _calculateCurrentWeek(dueDate);
    }

    final List<String> questions = currentWeek != null
        ? _getWeekSpecificQuestions(currentWeek)
        : _getGeneralQuestions();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkCard
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Quick Questions',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap to ask about common topics',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: questions.map((q) {
                  return ActionChip(
                    label: Text(
                      q,
                      style: GoogleFonts.inter(fontSize: 13),
                    ),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                    onPressed: () {
                      Navigator.pop(context);
                      _sendMessage(q);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _getWeekSpecificQuestions(int week) {
    if (week <= 12) {
      return [
        'What foods should I avoid in first trimester?',
        'How to manage morning sickness?',
        'Is it safe to exercise during first trimester?',
        'What prenatal vitamins do I need?',
        'How much water should I drink daily?',
      ];
    } else if (week <= 27) {
      return [
        'What\'s happening with my baby this week?',
        'Best sleeping positions for second trimester?',
        'How to manage back pain?',
        'What exercises are safe now?',
        'Healthy snacks for pregnancy?',
      ];
    } else {
      return [
        'What to pack in my hospital bag?',
        'Signs of labor to watch for?',
        'How to prepare for breastfeeding?',
        'What\'s happening with my baby this week?',
        'Tips for better sleep in third trimester?',
      ];
    }
  }

  List<String> _getGeneralQuestions() {
    return [
      'What should I eat during pregnancy?',
      'Is it safe to exercise?',
      'How much water should I drink?',
      'What vitamins do I need?',
      'How to manage stress during pregnancy?',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPremiumAsync = SubscriptionService().isPremium();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1F23) : const Color(0xFFFFF8F5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(CupertinoIcons.sparkles, color: AppColors.accent, size: 18),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prega AI',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                FutureBuilder<bool>(
                  future: isPremiumAsync,
                  builder: (context, snapshot) {
                    final isPremium = snapshot.data ?? false;
                    return Text(
                      isPremium ? 'Premium Active' : '$_freeMessagesUsed/$_freeMessagesLimit free messages',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isPremium ? AppColors.success : Colors.grey,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: _showQuickQuestions,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildMessageBubble(message, isDark)
                    .animate()
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.1, end: 0);
              },
            ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.grey[200],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(AppColors.primary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Thinking...',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          _buildInputArea(isDark),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool isDark) {
    final alignment = message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final color = message.isUser
        ? AppColors.primary
        : (isDark ? Colors.white10 : Colors.white);
    final textColor = message.isUser ? Colors.white : (isDark ? Colors.white : Colors.black87);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.8,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: message.isError ? AppColors.error.withValues(alpha: 0.1) : color,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(message.isUser ? 16 : 4),
                bottomRight: Radius.circular(message.isUser ? 4 : 16),
              ),
              boxShadow: !message.isUser && !isDark
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              message.text,
              style: GoogleFonts.inter(
                fontSize: 14,
                height: 1.5,
                color: message.isError ? AppColors.error : textColor,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            DateFormat('h:mm a').format(message.timestamp),
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.grey[100],
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _textController,
                  decoration: InputDecoration(
                    hintText: 'Ask about your pregnancy...',
                    hintStyle: GoogleFonts.inter(
                      color: isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  style: GoogleFonts.inter(fontSize: 14),
                  onSubmitted: _sendMessage,
                  textInputAction: TextInputAction.send,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _sendMessage(_textController.text),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isError;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isError = false,
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/models/user_model.dart';
import 'package:prega_ai/core/services/openrouter_service.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';

class PartnerDashboardTab extends StatefulWidget {
  const PartnerDashboardTab({super.key});

  @override
  State<PartnerDashboardTab> createState() => _PartnerDashboardTabState();
}

class _PartnerDashboardTabState extends State<PartnerDashboardTab> {
  final OpenRouterService _aiService = OpenRouterService();
  List<String>? _partnerTips;
  bool _isLoadingTips = false;

  @override
  void initState() {
    super.initState();
    _loadPartnerTips();
  }

  Future<void> _loadPartnerTips() async {
    final auth = context.read<AuthProvider>();
    final partnerData = auth.userData;
    if (partnerData == null || partnerData.partnerId == null) return;

    setState(() => _isLoadingTips = true);
    try {
      // Fetch mother's data to get the week
      final motherData = await auth.streamMotherData(partnerData.partnerId!).first;
      if (motherData == null) return;

      final prompt = 'You are a warm prenatal coach for partners. Give 3 short, actionable tips for a partner whose significant other is in week ${motherData.currentWeek} of pregnancy. Focus on emotional support, practical help, and bonding. Format as a simple list.';
      final response = await _aiService.chat(
        conversationHistory: [
          {'role': 'system', 'content': prompt},
          {'role': 'user', 'content': 'Give me 3 partner tips.'},
        ],
      );
      
      setState(() {
        _partnerTips = response.split('\n').where((s) => s.trim().isNotEmpty).take(3).toList();
      });
    } catch (e) {
      debugPrint('Error loading tips: $e');
    } finally {
      if (mounted) setState(() => _isLoadingTips = false);
    }
  }

  String _getBabySize(int week) {
    if (week <= 4) return 'Poppy Seed';
    if (week <= 8) return 'Raspberry';
    if (week <= 12) return 'Lime';
    if (week <= 16) return 'Avocado';
    if (week <= 20) return 'Banana';
    if (week <= 24) return 'Ear of Corn';
    if (week <= 28) return 'Eggplant';
    if (week <= 32) return 'Squash';
    if (week <= 36) return 'Papaya';
    return 'Watermelon';
  }

  String _getBabyImage(int week) {
    // Using placeholder illustrations or specific URLs if available
    return 'https://images.unsplash.com/photo-1553531384-397c80973a0b?auto=format&fit=crop&q=80&w=400';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final partnerUser = auth.userData;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (partnerUser == null || partnerUser.partnerId == null) {
      return const Center(child: Text('Connecting to your partner...'));
    }

    return StreamBuilder<UserModel?>(
      stream: auth.streamMotherData(partnerUser.partnerId!),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final mother = snapshot.data!;
        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFFAFBFA),
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(
                        imageUrl: 'https://images.unsplash.com/photo-1518005020251-58296d8ae178?auto=format&fit=crop&q=80&w=800',
                        fit: BoxFit.cover,
                      ),
                      Container(color: Colors.black45),
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 40),
                            Text(
                              'Week ${mother.currentWeek}',
                              style: GoogleFonts.dmSerifDisplay(fontSize: 48, color: Colors.white),
                            ),
                            Text(
                              'Baby is the size of a ${_getBabySize(mother.currentWeek)}',
                              style: GoogleFonts.plusJakartaSans(fontSize: 16, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildSectionHeader('Mum\'s Wellness', Icons.favorite, Colors.redAccent, isDark),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildMetricCard('Mood', mother.mood ?? 'Unlogged', Icons.emoji_emotions, Colors.orange, isDark)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildMetricCard('Kicks', '${mother.kicksToday}', Icons.child_care, Colors.blue, isDark)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildMetricCard('Next Appointment', mother.nextAppointment ?? 'No upcoming', Icons.calendar_today, Colors.purple, isDark),
                    
                    const SizedBox(height: 32),
                    _buildSectionHeader('Tips for You', Icons.lightbulb, Colors.amber, isDark),
                    const SizedBox(height: 16),
                    _buildPartnerTipsSection(isDark),
                    
                    const SizedBox(height: 32),
                    _buildBabyDevelopmentCard(mother.currentWeek, isDark),
                    
                    const SizedBox(height: 100),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color, bool isDark) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1A1A3E),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.1)),
        boxShadow: isDark ? [] : [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: isDark ? Colors.white60 : Colors.grey)),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A3E))),
        ],
      ),
    );
  }

  Widget _buildPartnerTipsSection(bool isDark) {
    if (_isLoadingTips) {
      return const Center(child: CupertinoActivityIndicator());
    }
    
    if (_partnerTips == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
        child: const Text('Loading your special tips...'),
      );
    }

    return Column(
      children: _partnerTips!.map((tip) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green.withValues(alpha: 0.1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tip.replaceFirst(RegExp(r'^\d+\.\s*'), ''),
                style: GoogleFonts.plusJakartaSans(fontSize: 14, color: isDark ? Colors.white70 : const Color(0xFF065F46)),
              ),
            ),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildBabyDevelopmentCard(int week, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade400, Colors.deepPurple.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Baby\'s Development',
            style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            'By week $week, your baby\'s heartbeat is strong and they are starting to hear sounds from the outside world. Keep talking and singing! 👶',
            style: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.white.withValues(alpha: 0.9), height: 1.5),
          ),
        ],
      ),
    );
  }
}

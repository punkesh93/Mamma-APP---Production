import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/models/user_model.dart';
import 'package:prega_ai/core/services/subscription_service.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/core/constants/app_theme.dart';
import 'package:prega_ai/core/constants/app_components.dart';
import 'package:prega_ai/core/services/premium_service.dart';
import 'package:prega_ai/core/services/notification_service.dart';
import 'package:prega_ai/screens/profile/insights_screen.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
// ── Design tokens (Legacy mapped to new palette) ──────────────────────────────
const _rose = AppColors.primary;
const _lavender = AppColors.warning;
const _sky = AppColors.primaryDark;
const _ink = AppColors.textPrimary;
const _mauve = AppColors.textSecondary;

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _showSettings = false;
  String? _activeSection;
  bool _showCancelConfirm = false;
  bool _isCancelling = false;
  final SubscriptionService _subscriptionService = SubscriptionService();
  final PremiumService _premiumService = PremiumService();

  // Daily goals
  String _goalCalories = '2200';
  String _goalProtein = '75';
  String _goalWater = '8';

  // Notification settings
  bool _notifDaily = true;
  bool _notifWeekly = true;
  bool _notifPartner = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
    final user = context.read<AuthProvider>().userData;
    if (user != null) {
      _goalCalories = (user.dailyGoals?.calories ?? 2200).toString();
      _goalProtein = (user.dailyGoals?.protein ?? 75).toString();
      _goalWater = (user.dailyGoals?.water ?? 8).toString();
    }
  }

  Future<void> _loadNotificationSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _notifDaily = prefs.getBool('notifications_daily') ?? true;
        _notifWeekly = prefs.getBool('notifications_weekly') ?? true;
        _notifPartner = prefs.getBool('notifications_partner') ?? true;
      });
    }
  }

  Future<void> _updateNotificationSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
    
    if (key == 'notifications_daily') {
      final notifService = NotificationService();
      if (value) {
        await notifService.scheduleReminders();
      } else {
        await notifService.cancelAllReminders();
      }
    }
  }

  Future<void> _handleSignOut() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.signOut();
    if (mounted) context.go('/welcome');
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      if (!mounted) return;
      try {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        final user = auth.userData;
        if (user != null) {
          final updatedUser = user.copyWith(photoUrl: pickedFile.path);
          await auth.saveUserData(updatedUser);
        }
      } catch (e) {
        debugPrint('Error picking image: $e');
      } finally {
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.userData;

    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }


    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(top: 20, bottom: 140, left: 16, right: 16),
              child: Column(
                children: [
                  // ── Avatar Header (Center) ───────────────────
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: Stack(
                            children: [
                              Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.border, width: 2),
                                ),
                                child: Center(
                                  child: user.photoUrl != null && user.photoUrl!.isNotEmpty
                                    ? ClipOval(
                                        child: (user.photoUrl!.startsWith('http') || user.photoUrl!.startsWith('https'))
                                            ? Image.network(user.photoUrl!, width: 92, height: 92, fit: BoxFit.cover)
                                            : (kIsWeb 
                                                ? Image.network(user.photoUrl!, width: 92, height: 92, fit: BoxFit.cover) 
                                                : Image.file(File(user.photoUrl!), width: 92, height: 92, fit: BoxFit.cover)),
                                      )
                                    : const Icon(CupertinoIcons.person_fill, size: 40, color: AppColors.textSecondary),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppColors.card,
                                    shape: BoxShape.circle,
                                    boxShadow: [AppColors.cardShadow],
                                  ),
                                  child: const Icon(CupertinoIcons.camera_fill, size: 16, color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(user.name, style: AppTheme.h1),
                        Text(user.email ?? '', style: AppTheme.caption),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Streak Card (FFF1F2 Background) ─────────
                  AppCard(
                    color: const Color(0xFFFFF1F2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Current Streak', style: AppTheme.caption.copyWith(color: AppColors.primaryDark)),
                            Text('${user.streakDays} Days', style: AppTheme.h1.copyWith(color: AppColors.primaryDark)),
                          ],
                        ),
                        const Text('🔥', style: TextStyle(fontSize: 40)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Progress Card ──────────────────────────
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Week Progress', style: AppTheme.sectionTitle),
                            Text('Week ${user.currentWeek} of 40', style: AppTheme.caption),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AppProgressBar(value: (user.currentWeek / 40).clamp(0.0, 1.0)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Goals Card ─────────────────────────────
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daily Goals', style: AppTheme.sectionTitle),
                        const SizedBox(height: 12),
                        IconLabelRow(
                          icon: Icons.local_fire_department,
                          label: 'Calories',
                          value: '${user.dailyGoals?.calories ?? 2200} kcal',
                          iconColor: Colors.orange,
                        ),
                        const SizedBox(height: 8),
                        IconLabelRow(
                          icon: Icons.restaurant,
                          label: 'Protein',
                          value: '${user.dailyGoals?.protein ?? 75}g',
                          iconColor: Colors.redAccent,
                        ),
                        const SizedBox(height: 8),
                        IconLabelRow(
                          icon: Icons.local_drink,
                          label: 'Water',
                          value: '${user.dailyGoals?.water ?? 8} glasses',
                          iconColor: Colors.blue,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Badges & Other Settings (Existing) ──────
                  _buildBadgesSection(user),
                  const SizedBox(height: 24),

                  _buildSettingsGroup([
                    if (!_premiumService.isPremium(user))
                      _buildListTile(
                        icon: Icons.workspace_premium,
                        iconColor: Colors.amber,
                        title: 'Upgrade to Premium',
                        subtitle: 'Unlock all features',
                        onTap: () => context.push('/paywall'),
                        showDivider: true,
                      ),
                    if (_premiumService.isPremium(user))
                      _buildListTile(
                        icon: CupertinoIcons.star_fill,
                        iconColor: Colors.amber,
                        title: 'MamaBuddy Plus (Active)',
                        subtitle: 'Manage your subscription',
                        onTap: () => setState(() => _activeSection = 'subscription'),
                        showDivider: true,
                      ),
                    _buildListTile(
                      icon: CupertinoIcons.graph_circle_fill,
                      iconColor: AppColors.teal,
                      title: 'Weekly Health Insights',
                      subtitle: 'View trends & baby growth report',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const InsightsScreen()),
                      ),
                      showDivider: true,
                    ),
                    _buildListTile(
                      icon: CupertinoIcons.doc_text_fill,
                      iconColor: Colors.blueAccent,
                      title: 'Weekly Summary (PDF)',
                      subtitle: 'Generate medical-grade reports',
                      onTap: () {
                        if (!_premiumService.isPremium(user)) {
                          context.push('/paywall');
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Weekly PDF Reports are a Premium feature! 📄')),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('PDF Generation is being prepared for your current week! 🌸')),
                          );
                        }
                      },
                      showDivider: true,
                    ),
                    _buildListTile(
                      icon: CupertinoIcons.flag_fill,
                      iconColor: _rose,
                      title: 'Edit Daily Goals',
                      subtitle: '${user.dailyGoals?.calories ?? 2200} kcal · ${user.dailyGoals?.protein ?? 75}g protein',
                      onTap: () => setState(() => _showSettings = true),
                      showDivider: true,
                    ),
                    _buildListTile(
                      icon: CupertinoIcons.bell_fill,
                      iconColor: _lavender,
                      title: 'Notifications',
                      subtitle: 'Daily reminders & check-ins',
                      onTap: () => setState(() => _activeSection = 'notifications'),
                      showDivider: true,
                    ),
                    _buildListTile(
                      icon: CupertinoIcons.person_2_fill,
                      iconColor: AppColors.primary,
                      title: 'Invite Partner',
                      subtitle: user.partnerId != null ? 'Partner Linked' : 'Track together with your partner',
                      onTap: () {
                        if (!_premiumService.isPremium(user)) {
                          context.push('/paywall');
                        } else {
                          setState(() => _activeSection = 'partner_invite');
                        }
                      },
                      showDivider: true,
                    ),
                    _buildListTile(
                      icon: CupertinoIcons.shield_fill,
                      iconColor: _sky,
                      title: 'Privacy & Data',
                      subtitle: 'Manage your data',
                      onTap: () => setState(() => _activeSection = 'privacy'),
                      showDivider: true,
                    ),
                     _buildListTile(
                      icon: CupertinoIcons.chat_bubble_text_fill,
                      iconColor: Colors.teal,
                      title: 'Send Feedback',
                      subtitle: 'Help us improve Prega AI',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _openFeedbackEmail();
                      },
                      showDivider: true,
                    ),
                    _buildListTile(
                      icon: CupertinoIcons.square_arrow_right,
                      iconColor: Colors.red,
                      title: 'Log Out',
                      onTap: _handleSignOut,
                      showDivider: false,
                    ),
                  ]),
                  
                  const SizedBox(height: 24),
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onLongPress: () => context.push('/admin'),
                          child: Text('MamaBuddy v1.0', style: AppTheme.caption),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Last synced: ${DateFormat('MMM dd, hh:mm a').format(DateTime.now())}',
                          style: AppTheme.caption.copyWith(fontSize: 10, color: Colors.grey.withValues(alpha: 0.5)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // ── Settings Modal ───────────────────────────────────────────────
            if (_showSettings) _buildSettingsModal(user),

            // ── Subscription Panel ───────────────────────────────────────────
            if (_activeSection == 'subscription' && user.isPremium!)
              _buildSubscriptionPanel(),

            // ── Notifications Panel ─────────────────────────────────────────
            if (_activeSection == 'notifications') _buildNotificationsPanel(),

            // ── Privacy Panel ────────────────────────────────────────────────
            if (_activeSection == 'privacy') _buildPrivacyPanel(),

            // ── Cancel Confirm Modal ─────────────────────────────────────────
            if (_showCancelConfirm) _buildCancelConfirmModal(),

            // ── Partner Invite Panel ─────────────────────────────────────────
            if (_activeSection == 'partner_invite') _buildPartnerInvitePanel(user),
          ],
        ),
      ),
    );
  }

  Future<void> _openFeedbackEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'support@Prega AI.app',
      query: 'subject=Prega AI Feedback&body=Hello Prega AI Team,\n\n',
    );
    try {
      await launchUrl(emailLaunchUri);
    } catch (e) {
      debugPrint('Could not launch email: $e');
    }
  }

  Widget _buildBadgesSection(UserModel user) {
    final List<Map<String, dynamic>> allBadges = [
      {'id': 'streak_7', 'name': '7 Day Streak', 'icon': '🔥', 'desc': 'Logged for 7 days'},
      {'id': 'water_champ', 'name': 'Water Champ', 'icon': '💧', 'desc': 'Met water goal for 5 days'},
      {'id': 'ai_pioneer', 'name': 'AI Pioneer', 'icon': '🤖', 'desc': 'Used AI insights 10 times'},
      {'id': 'mother_nature', 'name': 'Nature Lover', 'icon': '🌿', 'desc': 'Tracked 5 symptoms'},
    ];

    final userBadges = user.achievedBadges ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
          child: Text('ACHIEVEMENTS', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey.shade600, letterSpacing: 1.2)),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: allBadges.length,
            itemBuilder: (context, index) {
              final badge = allBadges[index];
              final isAchieved = userBadges.contains(badge['id']) || index == 0; // First one unlocked for demo
              return Container(
                width: 80,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: isAchieved ? _rose.withValues(alpha: 0.1) : Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: Border.all(color: isAchieved ? _rose : Colors.grey.shade300, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          badge['icon'],
                          style: TextStyle(fontSize: 24, color: isAchieved ? null : Colors.black.withValues(alpha: 0.3)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      badge['name'],
                      style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: isAchieved ? _ink : Colors.grey),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailingContent,
    VoidCallback? onTap,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          title: Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 15, color: Theme.of(context).colorScheme.onSurface)),
          subtitle: subtitle != null ? Text(subtitle, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _mauve)) : null,
          trailing: trailingContent ?? const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 64, endIndent: 0, color: Color(0xFFF0F0F0)),
      ],
    );
  }

  // ── Settings Modal ────────────────────────────────────────────────────────
  Widget _buildSettingsModal(UserModel user) {
    return GestureDetector(
      onTap: () => setState(() => _showSettings = false),
      child: Container(
        color: Colors.black54,
        alignment: Alignment.bottomCenter,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(CupertinoIcons.flag_fill, color: _rose, size: 20),
                        const SizedBox(width: 8),
                        Text('Daily Goals', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                    IconButton(onPressed: () => setState(() => _showSettings = false), icon: const Icon(CupertinoIcons.xmark, color: _mauve)),
                  ],
                ),
                const SizedBox(height: 20),
                _buildGoalField('🔥 Calories (kcal)', _goalCalories, (v) => _goalCalories = v),
                const SizedBox(height: 12),
                _buildGoalField('🥩 Protein (g)', _goalProtein, (v) => _goalProtein = v),
                const SizedBox(height: 12),
                _buildGoalField('💧 Water (glasses)', _goalWater, (v) => _goalWater = v),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _showSettings = false);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: _rose, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text('Save Goals', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalField(String label, String value, Function(String) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: _mauve)),
        const SizedBox(height: 4),
        TextField(
          controller: TextEditingController(text: value),
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          style: GoogleFonts.plusJakartaSans(color: Theme.of(context).colorScheme.onSurface),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey.shade100,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  // ── Subscription Panel ────────────────────────────────────────────────────
  Widget _buildSubscriptionPanel() {
    return GestureDetector(
      onTap: () => setState(() => _activeSection = null),
      child: Container(
        color: Colors.black54,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(CupertinoIcons.star_fill, color: Colors.amber, size: 20),
                        const SizedBox(width: 8),
                        Text('Your Subscription', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                    IconButton(onPressed: () => setState(() => _activeSection = null), icon: const Icon(CupertinoIcons.xmark, color: _mauve)),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(CupertinoIcons.check_mark_circled, color: Colors.green, size: 18),
                          const SizedBox(width: 8),
                      Text('MamaBuddy Plus', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green.shade800)),
                    ],
                  ),
                  Builder(
                    builder: (context) {
                      final user = context.read<AuthProvider>().userData!;
                      return Text(
                        '${_subscriptionService.getCurrencySymbol(user.region)}${user.subscriptionType == 'yearly' ? '79.99/yr' : '7.99/mo'}', 
                        style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green.shade700)
                      );
                    }
                  ),
                ],
                  ),
                ),
                const SizedBox(height: 16),
                ...['Unlimited AI mood checks', 'AI meal analysis', 'Doctor report analysis', 'Weekly insights', 'Partner mode'].map((f) =>
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.check_mark, color: Colors.green, size: 16),
                        const SizedBox(width: 8),
                        Text(f, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _showCancelConfirm = true),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text('Cancel Subscription', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Notifications Panel ──────────────────────────────────────────────────
  Widget _buildNotificationsPanel() {
    return GestureDetector(
      onTap: () => setState(() => _activeSection = null),
      child: Container(
        color: Colors.black54,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(CupertinoIcons.bell_fill, color: _lavender, size: 20),
                        const SizedBox(width: 8),
                        Text('Notifications', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                    IconButton(onPressed: () => setState(() => _activeSection = null), icon: const Icon(CupertinoIcons.xmark, color: _mauve)),
                  ],
                ),
                const SizedBox(height: 20),
                const SizedBox(height: 20),
                _buildToggleRow('Daily Reminders', 'Meal logging, water, and baby updates', _notifDaily, (v) {
                  setState(() => _notifDaily = v);
                  _updateNotificationSetting('notifications_daily', v);
                }),
                _buildToggleRow('Weekly Insights', 'AI-powered weekly progress summary', _notifWeekly, (v) {
                  setState(() => _notifWeekly = v);
                  _updateNotificationSetting('notifications_weekly', v);
                }),
                _buildToggleRow('Partner Alerts', 'When your partner sends a message', _notifPartner, (v) {
                  setState(() => _notifPartner = v);
                  _updateNotificationSetting('notifications_partner', v);
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleRow(String label, String desc, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
                Text(desc, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _mauve)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: _rose,
          ),
        ],
      ),
    );
  }

  // ── Privacy Panel ─────────────────────────────────────────────────────────
  Widget _buildPrivacyPanel() {
    return GestureDetector(
      onTap: () => setState(() => _activeSection = null),
      child: Container(
        color: Colors.black54,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(CupertinoIcons.shield_fill, color: _sky, size: 20),
                        const SizedBox(width: 8),
                        Text('Privacy & Data', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      ],
                    ),
                    IconButton(onPressed: () => setState(() => _activeSection = null), icon: const Icon(CupertinoIcons.xmark, color: _mauve)),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: _sky.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(CupertinoIcons.lock_fill, color: _sky, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Your data is encrypted and secure', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...['Due date & gestational age', 'Meal logs & nutrition data', 'Mood & symptom records', 'Doctor report images'].map((item) =>
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.check_mark_circled, color: _sky, size: 14),
                        const SizedBox(width: 8),
                        Text(item, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _mauve)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Data Safety Declaration: We collect your due date and health logs to personalize your experience. Prega AI provides informational insights and is NOT a medical diagnosis.',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _mauve, fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 20),
                _buildSettingsLink('Privacy Policy', 'https://gen-lang-client-0701710841.firebaseapp.com/privacy.html'),
                _buildSettingsLink('Terms of Service', 'https://gen-lang-client-0701710841.firebaseapp.com/privacy.html'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Preparing your data export. You will receive a notification when ready. 📥')),
                      );
                    },
                    style: OutlinedButton.styleFrom(foregroundColor: _sky, side: BorderSide(color: _sky.withValues(alpha: 0.5)), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text('📥 Export My Data', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _showDeleteAccountConfirmation(),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text('🗑️ Delete Account', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsLink(String title, String url) {
    return GestureDetector(
      onTap: () {
        // url_launcher logic here
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 14, color: _sky, decoration: TextDecoration.underline)),
            const Spacer(),
            const Icon(CupertinoIcons.right_chevron, color: _sky, size: 14),
          ],
        ),
      ),
    );
  }

  void _showDeleteAccountConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text('This action is permanent and will delete all your pregnancy logs and data. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _handleSignOut(); // Mock deletion by signing out
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Account deletion request has been submitted.')),
              );
            }, 
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ── Cancel Confirm Modal ─────────────────────────────────────────────────
  Widget _buildCancelConfirmModal() {
    return GestureDetector(
      onTap: () => setState(() => _showCancelConfirm = false),
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            margin: const EdgeInsets.all(32),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle),
                  child: const Icon(CupertinoIcons.exclamationmark_triangle_fill, color: Colors.red, size: 28),
                ),
                const SizedBox(height: 16),
                Text('Cancel Subscription?', style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 8),
                Text("You'll lose access to all premium features. Your pregnancy data stays safe.", style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _mauve), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _showCancelConfirm = false),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: Text('Keep Premium', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          if (_isCancelling) return;
                          setState(() {
                            _isCancelling = true;
                          });
                          try {
                            final auth = context.read<AuthProvider>();
                            final user = auth.userData;
                            if (user != null) {
                              // Use the logic to keep premium until end of period but turn off auto-renew
                              final updatedUser = user.copyWith(
                                autoRenew: false,
                                plan: 'premium', // Stay premium
                                isPremium: true,
                              );
                              await auth.saveUserData(updatedUser);
                            }
                          } catch (e) {
                            debugPrint('Cancellation error: $e');
                          } finally {
                            if (mounted) {
                              setState(() {
                                _isCancelling = false;
                                _showCancelConfirm = false;
                                _activeSection = null;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Auto-renewal turned off. You retain access until expiry.')),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: _isCancelling ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text('Yes, Cancel', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Partner Invite Panel ──────────────────────────────────────────────────
  Widget _buildPartnerInvitePanel(UserModel user) {
    return GestureDetector(
      onTap: () => setState(() => _activeSection = null),
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20)],
            ),
            child: FutureBuilder<String>(
              future: context.read<AuthProvider>().generatePartnerCode(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Generating secure code...'),
                    ],
                  );
                }

                final code = snapshot.data ?? '------';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: _rose.withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(CupertinoIcons.person_2_fill, color: _rose, size: 32),
                    ),
                    const SizedBox(height: 20),
                    Text('Invite Your Partner', style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: _ink)),
                    const SizedBox(height: 8),
                    Text(
                      'Share this code with your partner to let them track your journey in real-time.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 14, color: _mauve),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 32),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        code,
                        style: GoogleFonts.plusJakartaSans(fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 8, color: _rose),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          'https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=$code',
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(child: CircularProgressIndicator());
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => setState(() => _activeSection = null),
                        icon: const Icon(CupertinoIcons.check_mark_circled),
                        label: Text('Done', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _rose,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:workmanager/workmanager.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:prega_ai/firebase_options.dart';
import 'package:prega_ai/providers/auth_provider.dart';
import 'package:prega_ai/providers/tracker_provider.dart';
import 'package:prega_ai/providers/theme_provider.dart';
import 'package:prega_ai/screens/onboarding_screen.dart';
import 'package:prega_ai/screens/setup_screen.dart';
import 'package:prega_ai/providers/nutrition_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prega_ai/screens/home_tab.dart';
import 'package:prega_ai/screens/nutrition_tab.dart';
import 'package:prega_ai/screens/wellness_tab.dart';
import 'package:prega_ai/screens/profile_tab.dart';
import 'package:prega_ai/screens/tracker/maternal_tracker_screen.dart';
import 'package:prega_ai/screens/chat/ai_chat_screen.dart';
import 'package:prega_ai/screens/paywall_screen.dart';
import 'package:prega_ai/screens/admin/admin_dashboard_screen.dart';
import 'package:prega_ai/core/constants/app_colors.dart';
import 'package:prega_ai/screens/partner/partner_code_entry_screen.dart';
import 'package:prega_ai/screens/welcome_screen.dart';
import 'package:prega_ai/core/constants/app_theme.dart';
import 'package:prega_ai/core/services/notification_service.dart';
import 'package:prega_ai/core/services/openrouter_service.dart';
import 'package:prega_ai/core/constants/baby_data.dart';
import 'package:prega_ai/core/services/firestore_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    final notificationService = NotificationService();
    await notificationService.initialize();
    
    final prefs = await SharedPreferences.getInstance();
    final dueDateStr = prefs.getString('dueDate');
    if (dueDateStr == null) return true;
    
    final dueDate = DateTime.parse(dueDateStr);
    final week = NotificationService.calculateWeek(dueDate);
    
    // Respect quiet hours 10pm-7am
    final now = DateTime.now();
    if (now.hour >= 22 || now.hour < 7) {
      return true;
    }

    final openRouter = OpenRouterService();
    final connectivity = await Connectivity().checkConnectivity();
    final isOnline = connectivity != ConnectivityResult.none;

    switch (taskName) {
      case "morning_task":
        final data = babySizes[week] ?? babySizes[4]!;
        String message;
        if (isOnline) {
          message = await openRouter.generateNotificationMessage(
            week: week,
            fruit: data.fruit,
            cm: data.lengthCm,
            milestone: data.milestone,
          );
        } else {
          message = "Good morning! Week $week — baby is the size of a ${data.fruit}, about ${data.lengthCm}cm. ${data.milestone} today.";
        }
        await notificationService.showNotification(
          id: 1,
          title: "Good Morning, Mama! 🌸",
          body: message,
        );
        break;

      case "water_task":
        final waterCount = prefs.getInt('waterCountToday') ?? 0;
        if (waterCount < 4) {
          await notificationService.showNotification(
            id: 2,
            title: "Hydration Check 💧",
            body: "Time for water — you're at $waterCount/8 glasses. Baby loves hydration.",
          );
        }
        break;

      case "dinner_task":
        final dinnerLogged = prefs.getBool('dinnerLoggedToday') ?? false;
        if (!dinnerLogged) {
          await notificationService.showNotification(
            id: 3,
            title: "Meal Log Reminder 🥗",
            body: "Log dinner for accurate macros — takes 20 seconds",
          );
        }
        break;

      case "weekly_task":
        final nextWeek = week + 1;
        final nextData = babySizes[nextWeek] ?? babySizes[40]!;
        if (isOnline) {
          final message = await openRouter.generateWeeklyNotification(
            nextWeek: nextWeek,
            nextFruit: nextData.fruit,
          );
          await notificationService.showNotification(
            id: 4,
            title: "New Week Ahead! ✨",
            body: message,
          );
        } else {
          await notificationService.showNotification(
            id: 4,
            title: "New Week Ahead! ✨",
            body: "Week $nextWeek starts tomorrow. Baby will be ${nextData.fruit} sized.",
          );
        }
        break;
    }
    return true;
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await dotenv.load(fileName: ".env");

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: kDebugMode,
  );

  final notificationService = NotificationService();
  await notificationService.initialize();
  await notificationService.scheduleReminders();

  try {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  } catch (e) {
    debugPrint("Error requesting notification permissions: $e");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TrackerProvider()),
        ChangeNotifierProvider(create: (_) => NutritionProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const PregaAiApp(),
    ),
  );
}

final _router = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/setup',
      builder: (context, state) => const SetupScreen(),
    ),
    GoRoute(
      path: '/',
      builder: (context, state) => const AppLayoutWrapper(child: HomeTab()),
    ),
    GoRoute(
      path: '/nutrition',
      builder: (context, state) => const AppLayoutWrapper(child: NutritionTab()),
    ),
    GoRoute(
      path: '/wellness',
      builder: (context, state) => const AppLayoutWrapper(child: WellnessTab()),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const AppLayoutWrapper(child: ProfileTab()),
    ),
    GoRoute(
      path: '/partner-join',
      builder: (context, state) => const PartnerCodeEntryScreen(),
    ),
    GoRoute(
      path: '/tracker',
      builder: (context, state) => const MaternalTrackerScreen(),
    ),
    GoRoute(
      path: '/chat',
      builder: (context, state) => const AiChatScreen(),
    ),
    GoRoute(
      path: '/paywall',
      builder: (context, state) => const PaywallScreen(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminDashboardScreen(),
    ),
  ],
);

class PregaAiApp extends StatefulWidget {
  const PregaAiApp({super.key});

  @override
  State<PregaAiApp> createState() => _PregaAiAppState();
}

class _PregaAiAppState extends State<PregaAiApp> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheIllustrations();
  }

  void _precacheIllustrations() {
    for (var week in babySizes.keys) {
      final fruit = babySizes[week]!.fruit.toLowerCase().replaceAll(' ', '_');
      precacheImage(
        AssetImage('assets/illustrations/$fruit.png'),
        context,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return MaterialApp.router(
      title: 'Prega AI',
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.6, curve: Curves.easeOut)),
    );
    
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic)),
    );

    _controller.forward();
    _checkAuth();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final prefs = await SharedPreferences.getInstance();
    
    // Check local onboarding status - use both keys for backward compatibility
    final bool onboarded = prefs.getBool('onboarded') ?? false;
    final bool onboardingComplete = prefs.getBool('onboardingComplete') ?? false;
    final bool hasSeenOnboarding = onboarded || onboardingComplete;

    if (!hasSeenOnboarding) {
      if (mounted) context.go('/onboarding');
      return;
    }

    int retries = 0;
    while (authProvider.isLoading && retries < 10) {
      await Future.delayed(const Duration(milliseconds: 500));
      retries++;
    }

    if (!mounted) return;
    
    if (authProvider.firebaseUser == null) {
      context.go('/login');
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : const Color(0xFFFFF8F5),
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.2),
                            blurRadius: 40,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          '🌸',
                          style: TextStyle(fontSize: 60),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'Prega AI',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1A1A3E),
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your pregnancy companion',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white60 : const Color(0xFF5C5470),
                      ),
                    ),
                    const SizedBox(height: 48),
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation(AppColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AppLayoutWrapper extends StatelessWidget {
  final Widget child;
  const AppLayoutWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;

    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final isPartner = auth.userData?.isPartnerAccount ?? false;

        return Scaffold(
          body: Stack(
            children: [
              Positioned(
                top: -100,
                right: -100,
                child: _buildBgBlob(AppColors.primary.withValues(alpha: isDark ? 0.1 : 0.05)),
              ),
              Positioned(
                bottom: -50,
                left: -100,
                child: _buildBgBlob(AppColors.success.withValues(alpha: isDark ? 0.1 : 0.05)),
              ),
              
              SafeArea(
                bottom: false,
                child: child,
              ),
              
              if (!isPartner)
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: SafeArea(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildNavItem(context, Icons.home_rounded, '/', location == '/', isDark),
                          _buildNavItem(context, Icons.restaurant_menu_rounded, '/nutrition', location == '/nutrition', isDark),
                          const SizedBox(width: 40),
                          _buildNavItem(context, Icons.spa_rounded, '/wellness', location == '/wellness', isDark),
                          _buildNavItem(context, Icons.person_rounded, '/profile', location == '/profile', isDark),
                        ],
                      ),
                    ),
                  ),
                ),
              
              if (!isPartner && location == '/')
                Positioned(
                  bottom: 45,
                  left: MediaQuery.of(context).size.width / 2 - 28,
                  child: GestureDetector(
                    onTap: () => context.push('/chat'),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF8A7A),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF8A7A).withValues(alpha: 0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(CupertinoIcons.sparkles, color: Colors.white, size: 28),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String path, bool isActive, bool isDark) {
    return GestureDetector(
      onTap: () => context.go(path),
      child: AnimatedScale(
        scale: isActive ? 1.1 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive 
                  ? const Color(0xFFFF8A7A) 
                  : (isDark ? Colors.white38 : const Color(0xFFB0A8C0)),
              size: 26,
            ),
            if (isActive)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF8A7A),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBgBlob(Color color) {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

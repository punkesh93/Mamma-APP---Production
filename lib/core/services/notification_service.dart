import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    tz.initializeTimeZones();
    
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
      },
    );

    if (Platform.isAndroid) {
      final androidImplementation = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImplementation?.requestNotificationsPermission();
    }
  }

  Future<void> scheduleReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final bool isEnabled = prefs.getBool('notifications_daily') ?? true;

    if (!isEnabled) {
      await cancelAllReminders();
      return;
    }

    // Register Background Tasks with Workmanager
    // 9:00 AM Task: Morning Message
    await Workmanager().registerPeriodicTask(
      "morning_checkin",
      "morning_task",
      frequency: const Duration(hours: 24),
      initialDelay: _calculateDelay(9, 0),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    // 12:00 PM Task: Water Reminder
    await Workmanager().registerPeriodicTask(
      "water_reminder",
      "water_task",
      frequency: const Duration(hours: 24),
      initialDelay: _calculateDelay(12, 0),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    // 7:00 PM Task: Dinner Reminder
    await Workmanager().registerPeriodicTask(
      "dinner_reminder",
      "dinner_task",
      frequency: const Duration(hours: 24),
      initialDelay: _calculateDelay(19, 0),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    // Weekly Sunday 6:00 PM Task
    await Workmanager().registerPeriodicTask(
      "weekly_summary",
      "weekly_task",
      frequency: const Duration(days: 7),
      initialDelay: _calculateWeeklyDelay(DateTime.sunday, 18, 0),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );

    debugPrint('Notifications scheduled successfully');
  }

  Future<void> cancelAllReminders() async {
    await Workmanager().cancelAll();
    await _notifications.cancelAll();
    debugPrint('All notifications cancelled');
  }

  Duration _calculateDelay(int hour, int minute) {
    final now = DateTime.now();
    var scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduledTime.isBefore(now)) {
      scheduledTime = scheduledTime.add(const Duration(days: 1));
    }
    return scheduledTime.difference(now);
  }

  Duration _calculateWeeklyDelay(int targetWeekday, int hour, int minute) {
    final now = DateTime.now();
    var scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);
    
    int daysUntil = (targetWeekday - now.weekday + 7) % 7;
    if (daysUntil == 0 && scheduledTime.isBefore(now)) {
      daysUntil = 7;
    }
    
    scheduledTime = scheduledTime.add(Duration(days: daysUntil));
    return scheduledTime.difference(now);
  }

  static int calculateWeek(DateTime dueDate) {
    final today = DateTime.now();
    final difference = dueDate.difference(today).inDays;
    // user formula: week = 40 - ((dueDate - today).inDays / 7).floor()
    return 40 - (difference / 7).floor();
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'mamma_buddy_reminders',
      'Prega AI Reminders',
      importance: Importance.max,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }
}

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService({
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _localNotifications = localNotifications ?? FlutterLocalNotificationsPlugin(),
        _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> initialize() async {
    tz.initializeTimeZones();
    await _configureLocalNotifications();
    final permissionSettings = await _messaging.requestPermission();
    if (permissionSettings.authorizationStatus == AuthorizationStatus.denied) {
      debugPrint('FCM permission denied by user');
    } else if (permissionSettings.authorizationStatus == AuthorizationStatus.notDetermined) {
      debugPrint('FCM permission not determined');
    }
    await _createNotificationChannels();
    // Background handler is registered in main.dart
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    _messaging.onTokenRefresh.listen(_saveTokenSafely);
    await _refreshFcmToken();
  }

  Future<void> _configureLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initializationSettings);
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    if (notification != null) {
      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'finwise_default',
            'FinWise Notifications',
            channelDescription: 'General alerts from FinWise',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }
  }

  Future<void> _createNotificationChannels() async {
    final androidPlatform = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlatform == null) return;
    const channels = [
      AndroidNotificationChannel(
        'finwise_default',
        'FinWise Notifications',
        description: 'General alerts from FinWise',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'finwise_daily',
        'Daily Reminders',
        description: 'Reminder to log expenses',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'finwise_budget',
        'Budget Alerts',
        description: 'Budget threshold warnings',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        'finwise_expenses',
        'Expense Alerts',
        description: 'Expense confirmation alerts',
        importance: Importance.defaultImportance,
      ),
    ];
    for (final c in channels) {
      await androidPlatform.createNotificationChannel(c);
    }
  }

  Future<void> scheduleDailyReminder({TimeOfDay time = const TimeOfDay(hour: 19, minute: 0)}) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _localNotifications.zonedSchedule(
      1001,
      'Daily finance check-in',
      'Log today\'s expenses and stay on track.',
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'finwise_daily',
          'Daily Reminders',
          channelDescription: 'Reminder to log expenses',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> showBudgetExceededReminder(double percentage) {
    return _localNotifications.show(
      1002,
      'Budget alert',
      'You\'ve used ${percentage.toStringAsFixed(0)}% of your monthly budget.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'finwise_budget',
          'Budget Alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<void> _saveDeviceToken(String token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _firestore.collection('users').doc(uid).collection('profile').doc('data').set(
      {
        'fcmToken': token,
        'tokenUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> _refreshFcmToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveDeviceToken(token);
      }
    } catch (e, stackTrace) {
      debugPrint('FCM token fetch failed: $e');
      debugPrint('$stackTrace');
    }
  }

  Future<void> _saveTokenSafely(String token) async {
    try {
      await _saveDeviceToken(token);
    } catch (e) {
      debugPrint('Failed to persist refreshed FCM token: $e');
    }
  }

  Future<void> triggerExpensePush(String expenseId) async {
    // Placeholder for Cloud Function trigger; local notification for now.
    await _localNotifications.show(
      expenseId.hashCode,
      'Expense added',
      'Your expense has been saved successfully.',
      const NotificationDetails(
        android: AndroidNotificationDetails('finwise_expenses', 'Expense Alerts'),
      ),
    );
  }
}

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

/// Local notifications for Pawkets.
///
/// Design decisions:
/// - Exactly ONE quiet daily digest instead of one notification per habit:
///   the user gets a single summary of what is still open, never a stack.
/// - The digest is rescheduled from current state (`refreshDailyReminder`),
///   never scheduled once and forgotten: completed days cancel it, disabled
///   reminders cancel it, new habits re-derive it.
/// - Timezone handling is explicit: the tz database and the device's IANA
///   location are loaded at init, so reminders fire at the local wall-clock
///   time the user picked - not at a UTC-shifted one.
/// - Copy is plain and calm ("2 habits left today"), never gamified.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static Future<void>? _initializing;

  /// Fixed id for the single daily digest reminder.
  static const int _digestId = 772001;

  /// Initialize the plugin, timezone database and notification channels.
  /// Safe to call multiple times; concurrent callers await the same future.
  static Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initializing ??= _doInitialize();
  }

  static Future<void> _doInitialize() async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      // Fallback: schedule against UTC-corrected instants below still works
      // because we always convert from a local DateTime.
      debugPrint('Timezone lookup failed, reminders may shift: $e');
    }

    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_pawkets',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(initSettings);
    await _createChannels();

    // Android 13+ runtime permission (no-op on older versions).
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }

    _initialized = true;
  }

  static Future<void> _createChannels() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'habit_reminders',
          'Habit reminders',
          description: 'One quiet daily summary of habits still open today',
          importance: Importance.high,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'achievements',
          'Milestones',
          description: 'Level-ups and other milestones',
          importance: Importance.defaultImportance,
        ),
      );
    }
  }

  /// Explicit permission request for when the user enables reminders.
  static Future<void> requestPermission() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      await initialize();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  /// Reschedules the single daily digest from current habit state.
  ///
  /// - reminders disabled, or nothing pending today → no notification.
  /// - otherwise one digest at [reminderTime] ("HH:mm") local time listing
  ///   up to two open habit titles.
  static Future<void> refreshDailyReminder({
    required bool remindersEnabled,
    required String reminderTime,
    required List<Habit> habits,
  }) async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await initialize();

    if (!remindersEnabled) {
      await _plugin.cancel(_digestId);
      return;
    }

    final active = habits.where((h) => !h.isArchived).toList();
    final anyDoneToday = active.any((h) => h.isCompletedToday);
    if (active.isEmpty || anyDoneToday) {
      // Rule 1 & 3: One small action counts as showing up — cancel at-risk reminder once today has 1 completion.
      await _plugin.cancel(_digestId);
      return;
    }

    // Rule 3: Schedule under 3 hours before midnight (21:15 by default, or user's time if >= 21:00).
    final parts = reminderTime.split(':');
    final userHour = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final userMinute = parts.length == 2 ? int.tryParse(parts[1]) : null;
    final schedHour = (userHour != null && userHour >= 21) ? userHour : 21;
    final schedMinute = (userHour != null && userHour >= 21) ? (userMinute ?? 0) : 15;

    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      schedHour,
      schedMinute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    // 7 distinct calm messages — never the same twice running.
    const atRiskMessages = [
      'One small ritual keeps your streak alive tonight.',
      'Less than 3 hours left today—just one quick check-in counts.',
      'Your companion is waiting for one tiny win before midnight.',
      'No need to finish everything—one small action keeps your rhythm.',
      'A 2-minute ritual right now protects today\'s streak.',
      'Quiet reminder: one completed habit counts as showing up today.',
      'Before the day ends, pick just one easy ritual to check off.',
    ];
    final prefs = await SharedPreferences.getInstance();
    final lastIdx = prefs.getInt('hp_last_atrisk_msg_idx') ?? -1;
    final nextIdx = (lastIdx + 1) % atRiskMessages.length;
    await prefs.setInt('hp_last_atrisk_msg_idx', nextIdx);

    const title = 'Streak ends in under 3 hours';
    final body = atRiskMessages[nextIdx];

    await _plugin.zonedSchedule(
      _digestId,
      title,
      body,
      tz.TZDateTime.from(scheduled, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Habit reminders',
          channelDescription:
              'One quiet daily summary of habits still open today',
          importance: Importance.high,
          priority: Priority.defaultPriority,
          icon: '@drawable/ic_stat_pawkets',
          color: const Color(0xFF4A7C59),
          largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_launcher_512'),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'open',
    );
  }

  /// Displays an immediate push notification with app icon and logo.
  static Future<void> showPushNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await initialize();
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Habit reminders',
          channelDescription: 'Pawkets notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@drawable/ic_stat_pawkets',
          color: const Color(0xFF4A7C59),
          largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_launcher_512'),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  /// Cancels the daily digest (used when reminders are turned off).
  static Future<void> cancelDailyReminder() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await _plugin.cancel(_digestId);
  }

  /// Cancels every scheduled notification.
  static Future<void> cancelAllReminders() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await _plugin.cancelAll();
  }
}

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';
import 'cloud_messaging_service.dart';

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

  static const MethodChannel _appSettingsChannel =
      MethodChannel('com.habitpet.habit_pet/app_settings');

  static bool _initialized = false;
  static Future<void>? _initializing;

  /// Fixed id for the single daily digest reminder.
  static const int _digestId = 772001;

  /// Fixed id for the at-risk streak rescue reminder (PRD Rule 3).
  static const int _streakRescueId = 772002;

  /// Initialize the plugin, timezone database and notification channels.
  /// Safe to call multiple times; concurrent callers await the same future.
  static Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initializing ??= _doInitialize();
  }

  static Future<void> _doInitialize() async {
    tzdata.initializeTimeZones();
    try {
      final dynamic tzResult = await FlutterTimezone.getLocalTimezone();
      final String timeZoneName = tzResult is String
          ? tzResult
          : (tzResult?.identifier?.toString() ?? tzResult.toString());
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('Timezone lookup failed, trying offset fallback: $e');
      try {
        final offset = DateTime.now().timeZoneOffset;
        for (final loc in tz.timeZoneDatabase.locations.values) {
          if (loc.currentTimeZone.offset == offset.inMilliseconds) {
            tz.setLocalLocation(loc);
            break;
          }
        }
      } catch (e2) {
        debugPrint('Fallback timezone offset match failed: $e2');
      }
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
          'pawkets_reminders_v4',
          'Habit Reminders',
          description: 'Daily habit summaries and reminders',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('pawkets_chime'),
          showBadge: true,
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

  /// Explicit native OS notification permission request.
  /// Returns `true` if permission was granted/allowed by the user, `false` if denied.
  static Future<bool> requestPermission() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return false;
    try {
      await initialize();
      bool isGranted = false;

      if (Platform.isAndroid) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final bool? res = await androidPlugin?.requestNotificationsPermission();
        final bool? areEnabled = await androidPlugin?.areNotificationsEnabled();
        isGranted = (res ?? false) || (areEnabled ?? false);
        try {
          await androidPlugin?.requestExactAlarmsPermission();
        } catch (_) {}
      } else if (Platform.isIOS) {
        final darwinPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              DarwinFlutterLocalNotificationsPlugin
            >();
        final bool? res = await darwinPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        isGranted = res ?? false;
      }

      // Also request on CloudMessaging for Firebase push
      try {
        await CloudMessagingService.requestPermission();
      } catch (_) {}

      return isGranted;
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
      return false;
    }
  }

  /// Checks if notifications are currently enabled in the OS without triggering a prompt.
  static Future<bool> areNotificationsEnabled() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return false;
    try {
      await initialize();
      if (Platform.isAndroid) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await androidPlugin?.areNotificationsEnabled()) ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Opens the native OS app notification settings screen.
  static Future<bool> openNotificationSettings() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final res = await _appSettingsChannel.invokeMethod<bool>('openNotificationSettings');
      return res ?? false;
    } catch (e) {
      debugPrint('openNotificationSettings failed: $e');
      return false;
    }
  }

  /// Cancels every scheduled and active notification.
  static Future<void> cancelAll() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('cancelAll notifications failed: $e');
    }
  }

  /// Reschedules the daily reminder from current habit state and user's chosen reminder time.
  static Future<void> refreshDailyReminder({
    required bool remindersEnabled,
    required String reminderTime,
    required List<Habit> habits,
  }) async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await initialize();

    if (!remindersEnabled) {
      await _plugin.cancel(_digestId);
      await _plugin.cancel(_streakRescueId);
      return;
    }

    // Parse the user's chosen reminder time (HH:mm)
    final parts = reminderTime.split(':');
    final hour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 20) : 20;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final active = habits.where((h) => !h.isArchived).toList();
    final pending = active.where((h) => !h.isCompletedToday).toList();

    const title = 'Daily Reminder';
    final String body;
    if (pending.isEmpty) {
      if (active.isEmpty) {
        body = 'Time to check in with your companion and start today\'s rituals!';
      } else {
        body = 'All rituals complete for today! Your companion is thriving.';
      }
    } else if (pending.length == 1) {
      body = 'Time for your daily ritual: ${pending.first.title}';
    } else if (pending.length == 2) {
      body = '2 habits left today: ${pending[0].title} & ${pending[1].title}';
    } else {
      body =
          '${pending.length} habits waiting today: ${pending[0].title}, ${pending[1].title} & more';
    }

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'pawkets_reminders_v4',
        'Habit Reminders',
        channelDescription:
            'Daily habit summaries and reminders',
        importance: Importance.max,
        priority: Priority.high,
        icon: 'ic_stat_pawkets',
        largeIcon: DrawableResourceAndroidBitmap('ic_notification_large'),
        color: Color(0xFF4A7C59),
        playSound: true,
        sound: RawResourceAndroidNotificationSound('pawkets_chime'),
        enableVibration: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'pawkets_chime.wav',
      ),
    );

    // Schedule the daily recurring reminder at the user's exact chosen time
    try {
      await _plugin.zonedSchedule(
        _digestId,
        title,
        body,
        scheduled,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'open',
      );
    } catch (e) {
      debugPrint('Exact alarm scheduling failed, falling back to inexact: $e');
      await _plugin.zonedSchedule(
        _digestId,
        title,
        body,
        scheduled,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'open',
      );
    }

    // Schedule streak rescue notification (PRD Rule 3) at 21:15 if streak is at risk
    final anyDoneToday = active.any((h) => h.isCompletedToday);
    if (active.isEmpty || anyDoneToday) {
      await _plugin.cancel(_streakRescueId);
    } else {
      final rescueTime = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        21,
        15,
      );
      if (rescueTime.isAfter(now)) {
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

        try {
          await _plugin.zonedSchedule(
            _streakRescueId,
            'Streak ends in under 3 hours',
            atRiskMessages[nextIdx],
            rescueTime,
            notificationDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'open',
          );
        } catch (_) {
          await _plugin.zonedSchedule(
            _streakRescueId,
            'Streak ends in under 3 hours',
            atRiskMessages[nextIdx],
            rescueTime,
            notificationDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: 'open',
          );
        }
      }
    }
  }

  /// Displays an immediate push notification with app icon and high-priority banner.
  /// Returns `true` if the notification was delivered, or `false` if blocked by permissions.
  static Future<bool> showPushNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return false;
    try {
      await initialize();
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      final bool? enabled = await androidPlugin?.areNotificationsEnabled();
      if (enabled == false) {
        debugPrint('Android notifications are disabled for this app');
        return false;
      }

      await _plugin.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'pawkets_reminders_v4',
            'Habit Reminders',
            channelDescription: 'Daily habit summaries and reminders',
            importance: Importance.max,
            priority: Priority.high,
            showWhen: true,
            icon: 'ic_stat_pawkets',
            largeIcon: DrawableResourceAndroidBitmap('ic_notification_large'),
            color: Color(0xFF4A7C59),
            playSound: true,
            sound: RawResourceAndroidNotificationSound('pawkets_chime'),
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'pawkets_chime.wav',
          ),
        ),
      );
      return true;
    } catch (e, st) {
      debugPrint('Failed to show push notification: $e\n$st');
      return false;
    }
  }

  /// Cancels the daily digest and streak rescue (used when reminders are turned off).
  static Future<void> cancelDailyReminder() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await _plugin.cancel(_digestId);
    await _plugin.cancel(_streakRescueId);
  }

  /// Cancels every scheduled notification.
  static Future<void> cancelAllReminders() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    await _plugin.cancelAll();
  }
}

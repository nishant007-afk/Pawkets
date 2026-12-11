import 'dart:async';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM Background message received: ${message.messageId}');
}

class CloudMessagingService {
  CloudMessagingService._();

  static bool _initialized = false;
  static const String allUsersTopic = 'all_users';
  static String? _currentUserTopic;
  static String? _currentIdTopic;

  /// Sanitizes any string into a valid FCM topic name matching `[a-zA-Z0-9-_.~%]{1,900}`.
  static String sanitizeTopic(String raw) {
    var clean = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-zA-Z0-9-_.~%]'), '_');
    clean = clean.replaceAll(RegExp(r'^_+|_+$'), '');
    if (clean.length > 800) {
      clean = clean.substring(0, 800);
    }
    return clean;
  }

  /// Subscribes the device to this user's personal account topic (e.g. `user_pathfinder`),
  /// ensuring 1-to-1 personal push notifications can be delivered strictly to them.
  static Future<void> registerUserTopic({
    required String username,
    String? userId,
  }) async {
    final cleanName = sanitizeTopic(username);
    if (cleanName.isNotEmpty) {
      final newNameTopic = 'user_$cleanName';
      if (_currentUserTopic != newNameTopic) {
        if (_currentUserTopic != null) {
          await unsubscribeFromTopic(_currentUserTopic!);
        }
        _currentUserTopic = newNameTopic;
        await subscribeToTopic(newNameTopic);
        debugPrint('CloudMessagingService: registered personal account topic "$newNameTopic"');
      }
    }

    if (userId != null) {
      final cleanId = sanitizeTopic(userId);
      if (cleanId.isNotEmpty && cleanId != cleanName) {
        final newIdTopic = 'user_$cleanId';
        if (_currentIdTopic != newIdTopic) {
          if (_currentIdTopic != null) {
            await unsubscribeFromTopic(_currentIdTopic!);
          }
          _currentIdTopic = newIdTopic;
          await subscribeToTopic(newIdTopic);
          debugPrint('CloudMessagingService: registered personal ID topic "$newIdTopic"');
        }
      }
    }
  }

  /// Initializes Firebase and Firebase Cloud Messaging and subscribes the
  /// device to the global broadcast topic. Does not ask for the OS
  /// notification permission (see [requestNotificationPermission]).
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;

      // NOTE: no permission prompt here. Cold-start prompts opt in poorly;
      // the OS permission is requested contextually instead via
      // requestNotificationPermission() (onboarding finish, enabling
      // reminders). Topic subscription still works without it.

      // Automatically subscribe all users to the global broadcast topic
      await messaging.subscribeToTopic(allUsersTopic);
      debugPrint('CloudMessagingService: successfully subscribed to topic "$allUsersTopic"');

      // Foreground message listener: display notification with app logo
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('CloudMessagingService: Foreground message received: ${message.notification?.title}');
        final notif = message.notification;
        if (notif != null) {
          NotificationService.showPushNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: notif.title ?? 'Pawkets',
            body: notif.body ?? '',
          );
        }
      });

      _initialized = true;
    } catch (e) {
      debugPrint('CloudMessagingService: initialization skipped or failed: $e');
    }
  }

  /// Asks for the OS notification permission (Android 13+ / iOS).
  ///
  /// Call from contextual moments (onboarding finish, enabling reminders),
  /// never from [initialize]. No-op on web and in tests.
  static Future<void> requestNotificationPermission() async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      if (!_initialized) await initialize();
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
    } catch (e) {
      debugPrint('Notification permission request skipped or failed: $e');
    }
  }

  /// Manually subscribe to a topic
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
    } catch (e) {
      debugPrint('CloudMessagingService: subscribe error: $e');
    }
  }

  /// Manually unsubscribe from a topic
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('CloudMessagingService: unsubscribe error: $e');
    }
  }
}

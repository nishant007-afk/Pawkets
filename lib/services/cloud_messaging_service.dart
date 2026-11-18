import 'dart:async';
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

  /// Initializes Firebase and Firebase Cloud Messaging, requesting notification
  /// permissions and subscribing the device to the global broadcast topic.
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;

      // Android 13+ & iOS notification permission prompt
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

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

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  // Local notifications are needed to show alerts while the app is OPEN (Foreground)
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // 1. Request Permissions
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // 2. Initialize Local Notifications for Foreground
      const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
      const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);

      await _localNotifications.initialize(initSettings);

      // 3. Listen for Foreground Messages
      FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    }
  }

  // Helper to show a popup even if the app is open
  void _showForegroundNotification(RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    if (notification != null) {
      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'Tactical Alerts',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    }
  }

  // --- TOPIC MANAGEMENT ---

  Future<void> subscribeToCategory(String category) async {
    String topic = 'category_${category.toLowerCase().replaceAll(' ', '_')}';
    await _fcm.subscribeToTopic(topic);
    print("SUBSCRIBED_TO_TOPIC: $topic");
  }

  Future<void> unsubscribeFromCategory(String category) async {
    String topic = 'category_${category.toLowerCase().replaceAll(' ', '_')}';
    await _fcm.unsubscribeFromTopic(topic);
    print("UNSUBSCRIBED_FROM_TOPIC: $topic");
  }
}
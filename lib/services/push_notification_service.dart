import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// Top-level background handler required by Firebase Cloud Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

/// Manages FCM push notification permissions, token registration, and message streams.
class PushNotificationService {
  static const _channel =
      MethodChannel('com.example.expense_split_app/native_bridge');

  String? _fcmToken;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;

  String? get fcmToken => _fcmToken;
  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  Future<void> initialize({
    required void Function(String title, String body) onForegroundMessage,
    required void Function() onNotificationTap,
  }) async {
    if (!isFirebaseReady) return;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await Permission.notification.request();
    }

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    try {
      await _tokenSub?.cancel();
      _tokenSub = messaging.onRegistered.listen((token) {
        _fcmToken = token;
        debugPrint('FCM Token: $token');
      });
      await messaging.register();
      if (!kIsWeb) {
        await messaging.subscribeToTopic('expense_alerts');
      }
    } catch (_) {}

    await _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'Expense & Split';
      final body = message.notification?.body ?? 'New notification';
      showSystemNotification(title: title, body: body);
      onForegroundMessage(title, body);
    });

    await _openedSub?.cancel();
    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((_) {
      onNotificationTap();
    });

    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      onNotificationTap();
    }
  }

  /// Displays a real Android notification on the `veloce_alerts` channel.
  static Future<void> showSystemNotification({
    String title = 'Expense & Split',
    String body = 'Push notifications are active on this device!',
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Permission.notification.request();
      await _channel.invokeMethod<void>('showTestNotification', {
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
  }
}

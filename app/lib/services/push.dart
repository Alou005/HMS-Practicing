import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api.dart';

/// ຈັດການ Push Notification (Firebase Cloud Messaging)
class PushService {
  static final _local = FlutterLocalNotificationsPlugin();
  static const channel = AndroidNotificationChannel(
    'hms_reminders', // ຕ້ອງກົງກັບ channel_id ໃນ Edge Function send-push
    'ແຈ້ງເຕືອນການຊ້ອມ',
    description: 'ເຕືອນໃຫ້ຊ້ອມສຽງປະຈຳວັນ ແລະ Streak',
    importance: Importance.high,
  );

  static String? _token;
  static bool _initialized = false;

  /// ເອີ້ນຄັ້ງດຽວຕອນເປີດແອັບ
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _local.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    ));
    await _local
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // iOS: ສະແດງແຈ້ງເຕືອນເຖິງແມ່ນແອັບເປີດຢູ່
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Android: ເມື່ອແອັບເປີດຢູ່ ລະບົບບໍ່ສະແດງແຈ້ງເຕືອນເອງ → ສະແດງດ້ວຍ local notification
    FirebaseMessaging.onMessage.listen((message) {
      final n = message.notification;
      if (n == null || !Platform.isAndroid) return;
      _local.show(
        message.hashCode,
        n.title,
        n.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    });

    FirebaseMessaging.instance.onTokenRefresh.listen((t) {
      _token = t;
      _register();
    });
  }

  /// ຂໍອະນຸຍາດ ແລະ ລົງທະບຽນເຄື່ອງກັບ Server (ເອີ້ນຫຼັງ Login)
  static Future<bool> registerForUser() async {
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return false;
      if (Platform.isIOS) {
        // ລໍຖ້າ APNs token ກ່ອນ (iOS)
        for (var i = 0; i < 10; i++) {
          if (await FirebaseMessaging.instance.getAPNSToken() != null) break;
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
      _token = await FirebaseMessaging.instance.getToken();
      await _register();
      return _token != null;
    } catch (e) {
      debugPrint('push register failed: $e');
      return false;
    }
  }

  static Future<void> _register() async {
    final t = _token;
    if (t == null || Api.uid == null) return;
    try {
      await Api.registerDevice(t, Platform.isIOS ? 'ios' : 'android');
    } catch (e) {
      debugPrint('register device failed: $e');
    }
  }

  /// ເອີ້ນກ່ອນ Logout ເພື່ອບໍ່ໃຫ້ເຄື່ອງນີ້ຮັບແຈ້ງເຕືອນຂອງຄົນເກົ່າ
  static Future<void> unregister() async {
    final t = _token ?? await FirebaseMessaging.instance.getToken();
    if (t == null) return;
    try {
      await Api.unregisterDevice(t);
    } catch (_) {}
  }
}

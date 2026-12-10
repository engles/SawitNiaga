import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init({bool requestPermission = true}) async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);

    if (requestPermission) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    }

    _initialized = true;
  }

  static Future<void> showOrderAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init(requestPermission: false);
    const androidDetails = AndroidNotificationDetails(
      'sawitniaga_orders',
      'Notifikasi Orderan Masuk',
      channelDescription: 'Pemberitahuan otomatis saat order minyak goreng baru masuk',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(id, title, body, details);
  }
}

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import 'api_service.dart';

const String _bgNotifTaskUniqueName = 'sawitniaga_order_notif_poll';
const String _bgNotifTaskName = 'pollIncomingOrdersTask';

@pragma('vm:entry-point')
void backgroundNotificationDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      final api = ApiService();
      await api.loadSavedSettings();
      final list = await api.fetchNotifications();
      if (list.isEmpty) return true;

      final lastSeenId = await api.getLastSeenNotificationId();
      final readIds = await api.getLocallyReadNotificationIds();
      final maxId = list.map((e) => e.id).reduce((a, b) => a > b ? a : b);

      await NotificationService.init(requestPermission: false);

      if (lastSeenId == 0) {
        final unread = list
            .where((n) => !n.isRead && !readIds.contains(n.id))
            .take(3);
        for (final n in unread) {
          await NotificationService.showOrderAlert(
            id: n.id,
            title: n.title,
            body: n.message,
          );
        }
        await api.saveLastSeenNotificationId(maxId);
        return true;
      }

      final newer = list.where(
        (n) => n.id > lastSeenId && !n.isRead && !readIds.contains(n.id),
      );
      for (final n in newer) {
        await NotificationService.showOrderAlert(
          id: n.id,
          title: n.title,
          body: n.message,
        );
      }
      if (maxId > lastSeenId) {
        await api.saveLastSeenNotificationId(maxId);
      }
      return true;
    } catch (_) {
      return true;
    }
  });
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _workerRegistered = false;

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

  static Future<void> registerBackgroundWorker() async {
    if (_workerRegistered) return;
    try {
      await Workmanager().initialize(backgroundNotificationDispatcher);
      await Workmanager().registerPeriodicTask(
        _bgNotifTaskUniqueName,
        _bgNotifTaskName,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        constraints: Constraints(networkType: NetworkType.connected),
      );
      _workerRegistered = true;
    } catch (_) {
      // Abaikan jika platform tidak mendukung WorkManager (misal unit test)
    }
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

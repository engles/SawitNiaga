import 'dart:async';
import 'package:flutter/material.dart';
import 'models/models.dart';
import 'screens/incoming_orders_screen.dart';
import 'screens/order_report_screen.dart';
import 'screens/products_screen.dart';
import 'screens/setoran_screen.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const SawitNiagaApp());
}

class SawitNiagaApp extends StatelessWidget {
  const SawitNiagaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SawitNiaga Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFD97706),
        scaffoldBackgroundColor: const Color(0xFFFAFAF8),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final ApiService _api = ApiService();
  int _tabIndex = 0;
  List<AppNotification> _notifications = [];
  int _lastSeenNotifId = 0;
  Timer? _notifTimer;

  @override
  void initState() {
    super.initState();
    _pollNotifications(initial: true);
    _notifTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _pollNotifications(),
    );
  }

  @override
  void dispose() {
    _notifTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollNotifications({bool initial = false}) async {
    try {
      final list = await _api.fetchNotifications();
      if (!mounted) return;
      if (!initial && list.isNotEmpty) {
        final newer = list.where((n) => n.id > _lastSeenNotifId && !n.isRead);
        for (final n in newer) {
          await NotificationService.showOrderAlert(
            id: n.id,
            title: n.title,
            body: n.message,
          );
        }
      }
      setState(() {
        _notifications = list;
        if (list.isNotEmpty) {
          _lastSeenNotifId = list.map((e) => e.id).reduce((a, b) => a > b ? a : b);
        }
      });
    } catch (_) {
      // Abaikan error jaringan sementara saat polling latar belakang
    }
  }

  void _openNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (ctx, scrollCtrl) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Notifikasi Masuk',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      TextButton(
                        onPressed: () async {
                          await _api.markAllNotificationsRead();
                          await _pollNotifications(initial: true);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Tandai Dibaca'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _notifications.isEmpty
                      ? const Center(child: Text('Belum ada notifikasi.'))
                      : ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: _notifications.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final n = _notifications[idx];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: n.isRead ? Colors.white : const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: n.isRead ? Colors.grey.shade200 : const Color(0xFFFDE68A),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      if (!n.isRead)
                                        const Text(
                                          'BARU',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFB45309),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(n.message, style: TextStyle(color: Colors.grey.shade700)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openServerConfigDialog() {
    final ctrl = TextEditingController(text: _api.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alamat Server Flask'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'http://10.0.2.2:5000',
            labelText: 'Base URL API',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              setState(() {
                _api.baseUrl = ctrl.text.trim().replaceAll(RegExp(r'/+$'), '');
              });
              Navigator.pop(ctx);
              _pollNotifications(initial: true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Orderan Masuk', 'Laporan Orderan', 'Menu Setoran', 'Produk Minyak'];
    final screens = [
      IncomingOrdersScreen(api: _api),
      OrderReportScreen(api: _api),
      SetoranScreen(api: _api),
      ProductsScreen(api: _api),
    ];
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex], style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Notifikasi Orderan',
            onPressed: _openNotificationsSheet,
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Pengaturan Server Flask',
            icon: const Icon(Icons.dns_outlined),
            onPressed: _openServerConfigDialog,
          ),
        ],
      ),
      body: screens[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orderan',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Setoran',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produk',
          ),
        ],
      ),
    );
  }
}

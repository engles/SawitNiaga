import 'dart:async';
import 'package:flutter/material.dart';
import 'models/models.dart';
import 'screens/incoming_orders_screen.dart';
import 'screens/order_form_sheet.dart';
import 'screens/order_report_screen.dart';
import 'screens/pos_screen.dart';
import 'screens/products_screen.dart';
import 'screens/setoran_screen.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'utils/date_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  final api = ApiService();
  await api.loadSavedSettings();
  runApp(SawitNiagaApp(api: api));
}

class SawitNiagaApp extends StatefulWidget {
  final ApiService? api;
  const SawitNiagaApp({super.key, this.api});

  @override
  State<SawitNiagaApp> createState() => _SawitNiagaAppState();
}

class _SawitNiagaAppState extends State<SawitNiagaApp> {
  late final ApiService _api = widget.api ?? ApiService();
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SawitNiaga Admin',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorSchemeSeed: const Color(0xFFD97706),
        scaffoldBackgroundColor: const Color(0xFFFAFAF8),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFD97706),
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: HomeShell(
        api: _api,
        themeMode: _themeMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final ApiService api;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  const HomeShell({
    super.key,
    required this.api,
    required this.themeMode,
    required this.onToggleTheme,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  ApiService get _api => widget.api;
  int _tabIndex = 0;
  List<AppNotification> _notifications = [];
  Set<int> _locallyReadNotifIds = {};
  int _lastSeenNotifId = 0;
  Timer? _notifTimer;

  // Data user admin hanya di memori aplikasi (tanpa disimpan ke database)
  bool _isLoggedIn = false;
  String? _loggedInUser;
  int _orderRefreshTrigger = 0;
  int _serverVersion = 0;
  int _salesRefreshVersion = 0;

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

  bool _isNotifRead(AppNotification n) =>
      n.isRead || _locallyReadNotifIds.contains(n.id);

  Future<void> _pollNotifications({bool initial = false}) async {
    try {
      final results = await Future.wait([
        _api.fetchNotifications(),
        _api.getLocallyReadNotificationIds(),
        _api.getLastSeenNotificationId(),
      ]);
      if (!mounted) return;
      final list = results[0] as List<AppNotification>;
      final localRead = results[1] as Set<int>;
      final savedLastSeen = results[2] as int;
      final effectiveLastSeen =
          _lastSeenNotifId > savedLastSeen ? _lastSeenNotifId : savedLastSeen;

      if (!initial && list.isNotEmpty) {
        final newer = list.where(
          (n) =>
              n.id > effectiveLastSeen &&
              !n.isRead &&
              !localRead.contains(n.id),
        );
        for (final n in newer) {
          await NotificationService.showOrderAlert(
            id: n.id,
            title: n.title,
            body: n.message,
          );
        }
      }

      int nextLastSeen = effectiveLastSeen;
      if (list.isNotEmpty) {
        final maxId = list.map((e) => e.id).reduce((a, b) => a > b ? a : b);
        if (maxId > nextLastSeen) {
          nextLastSeen = maxId;
          await _api.saveLastSeenNotificationId(nextLastSeen);
        }
      }
      if (!mounted) return;
      setState(() {
        _notifications = list;
        _locallyReadNotifIds = localRead;
        _lastSeenNotifId = nextLastSeen;
      });
    } catch (_) {
      // Abaikan error jaringan sementara saat polling latar belakang
    }
  }

  void _openLoginDialog() {
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? errorMsg;
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.login, size: 22),
                SizedBox(width: 8),
                Text('Login Admin'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    hintText: 'admin',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'admin',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () => setDialogState(() => obscure = !obscure),
                      icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errorMsg!,
                    style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  final u = userCtrl.text.trim();
                  final p = passCtrl.text;
                  if (u == 'admin' && p == 'admin') {
                    setState(() {
                      _isLoggedIn = true;
                      _loggedInUser = u;
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Login berhasil sebagai admin')),
                    );
                  } else {
                    setDialogState(() {
                      errorMsg = 'Username atau password salah (default: admin / admin)';
                    });
                  }
                },
                child: const Text('Masuk'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _logout() {
    setState(() {
      _isLoggedIn = false;
      _loggedInUser = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logout berhasil')),
    );
  }

  void _openFormOrderSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => OrderFormSheet(
        api: _api,
        onOrderCreated: () {
          setState(() => _orderRefreshTrigger++);
          _pollNotifications(initial: true);
        },
      ),
    );
  }

  void _openNotificationsSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final readBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final unreadBg = isDark ? const Color(0xFF2D2410) : const Color(0xFFFFFBEB);
    final readBorder = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final unreadBorder = isDark ? const Color(0xFF785A1A) : const Color(0xFFFDE68A);
    final msgColor = isDark ? Colors.grey.shade300 : Colors.grey.shade700;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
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
                              for (final n in _notifications) {
                                await _api.addLocallyReadNotificationId(n.id);
                              }
                              try {
                                await _api.markAllNotificationsRead();
                              } catch (_) {}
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
                                final isRead = _isNotifRead(n);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () async {
                                    if (!isRead) {
                                      setSheetState(() {
                                        _locallyReadNotifIds = {
                                          ..._locallyReadNotifIds,
                                          n.id,
                                        };
                                      });
                                      if (mounted) {
                                        setState(() {
                                          _locallyReadNotifIds = {
                                            ..._locallyReadNotifIds,
                                            n.id,
                                          };
                                        });
                                      }
                                      await _api.markNotificationRead(n.id);
                                      await _pollNotifications(initial: true);
                                      if (ctx.mounted) {
                                        setSheetState(() {});
                                      }
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: isRead ? readBg : unreadBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: isRead ? readBorder : unreadBorder,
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
                                                style: TextStyle(
                                                  fontWeight: isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            if (!isRead)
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
                                        if (n.createdAt.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            formatWibDateTime(n.createdAt),
                                            style: TextStyle(fontSize: 11, color: msgColor),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(n.message, style: TextStyle(color: msgColor)),
                                      ],
                                    ),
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
      },
    );
  }

  void _openEditReceiptSettingsDialog() {
    final titleCtrl = TextEditingController(text: _api.printTitle);
    final headerCtrl = TextEditingController(text: _api.orderHeader);
    final footerCtrl = TextEditingController(text: _api.orderFooter);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Pengaturan Nota'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: ApiService.defaultPrintTitle,
                  labelText: 'Judul Nota (Semua Nota 58mm)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: headerCtrl,
                minLines: 1,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: ApiService.defaultOrderHeader,
                  labelText: 'Header Nota Order',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: footerCtrl,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: ApiService.defaultOrderFooter,
                  labelText: 'Footer Nota Order',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              titleCtrl.text = ApiService.defaultPrintTitle;
              headerCtrl.text = ApiService.defaultOrderHeader;
              footerCtrl.text = ApiService.defaultOrderFooter;
            },
            child: const Text('Default'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              await _api.saveReceiptSettings(
                printTitle: titleCtrl.text,
                orderHeader: headerCtrl.text,
                orderFooter: footerCtrl.text,
              );
              if (!mounted) return;
              setState(() {
                _serverVersion++;
              });
              if (ctx.mounted) Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Judul, header, dan footer nota disimpan')),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _openEditKasirDialog() {
    final kasirCtrl = TextEditingController(text: _api.posKasir);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Setting Kasir / Sales'),
        content: TextField(
          controller: kasirCtrl,
          decoration: const InputDecoration(
            hintText: ApiService.defaultPosKasir,
            labelText: 'Nama Kasir / Sales Default POS',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => kasirCtrl.text = ApiService.defaultPosKasir,
            child: const Text('Default'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              await _api.savePosKasir(kasirCtrl.text);
              if (!mounted) return;
              setState(() {
                _serverVersion++;
              });
              if (ctx.mounted) Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Kasir / Sales disimpan: ${_api.posKasir}')),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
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
            onPressed: () async {
              await _api.saveBaseUrl(ctrl.text);
              if (!mounted) return;
              setState(() {
                _serverVersion++;
              });
              if (ctx.mounted) Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Alamat server disimpan: ${_api.baseUrl}')),
              );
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appBarBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final titles = [
      'Orderan Masuk',
      'Form POS Sales',
      'Laporan Orderan',
      'Menu Setoran',
      'Produk Minyak',
    ];
    final screens = [
      IncomingOrdersScreen(
        key: ValueKey('orders_$_serverVersion'),
        api: _api,
        isLoggedIn: _isLoggedIn,
        refreshTrigger: _orderRefreshTrigger,
      ),
      PosScreen(
        key: ValueKey('pos_$_serverVersion'),
        api: _api,
        defaultUserAt: _loggedInUser,
        onSaleCreated: () {
          setState(() {
            _orderRefreshTrigger++;
            _salesRefreshVersion++;
          });
          _pollNotifications(initial: true);
        },
      ),
      OrderReportScreen(
        key: ValueKey('report_${_serverVersion}_$_salesRefreshVersion'),
        api: _api,
      ),
      SetoranScreen(
        key: ValueKey('setoran_${_serverVersion}_$_salesRefreshVersion'),
        api: _api,
        isLoggedIn: _isLoggedIn,
      ),
      ProductsScreen(
        key: ValueKey('products_${_serverVersion}_$_salesRefreshVersion'),
        api: _api,
        isLoggedIn: _isLoggedIn,
      ),
    ];
    final unreadCount = _notifications.where((n) => !_isNotifRead(n)).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex], style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: appBarBg,
        surfaceTintColor: appBarBg,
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
          PopupMenuButton<String>(
            tooltip: 'Menu Opsi',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'form_order') {
                _openFormOrderSheet();
              } else if (value == 'form_pos') {
                setState(() => _tabIndex = 1);
              } else if (value == 'edit_kasir') {
                _openEditKasirDialog();
              } else if (value == 'edit_print_title') {
                _openEditReceiptSettingsDialog();
              } else if (value == 'theme') {
                widget.onToggleTheme();
              } else if (value == 'auth') {
                if (_isLoggedIn) {
                  _logout();
                } else {
                  _openLoginDialog();
                }
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem<String>(
                value: 'form_order',
                child: Row(
                  children: [
                    Icon(Icons.add_shopping_cart_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Form Order'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'form_pos',
                child: Row(
                  children: [
                    Icon(Icons.point_of_sale_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Form POS Sales'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'edit_kasir',
                child: Row(
                  children: [
                    Icon(Icons.badge_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Setting Kasir / Sales'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'edit_print_title',
                child: Row(
                  children: [
                    Icon(Icons.edit_note_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Edit Judul & Nota Order'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(
                      widget.themeMode == ThemeMode.dark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.themeMode == ThemeMode.dark
                          ? 'Tema Terang'
                          : 'Tema Gelap',
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'auth',
                child: Row(
                  children: [
                    Icon(_isLoggedIn ? Icons.logout : Icons.login, size: 20),
                    const SizedBox(width: 10),
                    Text(_isLoggedIn ? 'Logout (${_loggedInUser ?? 'admin'})' : 'Login Admin'),
                  ],
                ),
              ),
            ],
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
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale),
            label: 'POS',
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

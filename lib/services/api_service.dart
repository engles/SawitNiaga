import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiService {
  static const String _prefBaseUrlKey = 'flask_api_base_url';
  static const String _prefPrintTitleKey = 'print_report_title';
  static const String _prefOrderHeaderKey = 'order_receipt_header';
  static const String _prefOrderFooterKey = 'order_receipt_footer';
  static const String _prefSalesApiKeyKey = 'sales_api_key';
  static const String _prefPosKasirKey = 'pos_kasir_sales_name';
  static const String _prefLastNotifIdKey = 'last_seen_notification_id';
  static const String _prefReadNotifIdsKey = 'locally_read_notification_ids';
  static const String defaultPrintTitle = 'SAWITNIAGA';
  static const String defaultOrderHeader = 'Nota Order Minyak Goreng';
  static const String defaultOrderFooter = 'Terima kasih atas pesanan Anda';
  static const String defaultPosKasir = 'API-Sales';

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  // Default emulator Android ke Flask localhost: http://10.0.2.2:5000
  // Bisa di-override saat build APK via --dart-define=API_BASE_URL=https://username.pythonanywhere.com
  // atau diubah langsung di aplikasi lewat tombol Pengaturan Server (disimpan permanen di DataStore)
  String baseUrl;
  String printTitle = defaultPrintTitle;
  String orderHeader = defaultOrderHeader;
  String orderFooter = defaultOrderFooter;
  String salesApiKey = '';
  String posKasir = defaultPosKasir;

  ApiService({String? baseUrl})
      : baseUrl = (baseUrl != null && baseUrl.isNotEmpty)
            ? baseUrl.trim().replaceAll(RegExp(r'/+$'), '')
            : (_envBaseUrl.isNotEmpty ? _envBaseUrl : 'http://10.0.2.2:5000');

  String get _defaultBaseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : 'http://10.0.2.2:5000';

  Future<void> loadSavedBaseUrl() async {
    await loadSavedSettings();
  }

  Future<void> loadSavedSettings() async {
    try {
      final savedUrl = await _prefs.getString(_prefBaseUrlKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        baseUrl = savedUrl.trim().replaceAll(RegExp(r'/+$'), '');
      }
      final savedTitle = await _prefs.getString(_prefPrintTitleKey);
      if (savedTitle != null && savedTitle.trim().isNotEmpty) {
        printTitle = savedTitle.trim();
      } else {
        printTitle = defaultPrintTitle;
      }
      final savedHeader = await _prefs.getString(_prefOrderHeaderKey);
      if (savedHeader != null && savedHeader.trim().isNotEmpty) {
        orderHeader = savedHeader.trim();
      } else {
        orderHeader = defaultOrderHeader;
      }
      final savedFooter = await _prefs.getString(_prefOrderFooterKey);
      if (savedFooter != null && savedFooter.trim().isNotEmpty) {
        orderFooter = savedFooter.trim();
      } else {
        orderFooter = defaultOrderFooter;
      }
      final savedSalesKey = await _prefs.getString(_prefSalesApiKeyKey);
      salesApiKey = (savedSalesKey ?? '').trim();
      final savedKasir = await _prefs.getString(_prefPosKasirKey);
      if (savedKasir != null && savedKasir.trim().isNotEmpty) {
        posKasir = savedKasir.trim();
      } else {
        posKasir = defaultPosKasir;
      }
    } catch (_) {
      // Gunakan default jika DataStore belum tersedia
    }
  }

  Future<void> saveBaseUrl(String rawUrl) async {
    final cleaned = rawUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) {
      baseUrl = _defaultBaseUrl;
      await _prefs.remove(_prefBaseUrlKey);
    } else {
      baseUrl = cleaned;
      await _prefs.setString(_prefBaseUrlKey, cleaned);
    }
  }

  Future<void> savePrintTitle(String rawTitle) async {
    final cleaned = rawTitle.trim();
    if (cleaned.isEmpty) {
      printTitle = defaultPrintTitle;
      await _prefs.remove(_prefPrintTitleKey);
    } else {
      printTitle = cleaned;
      await _prefs.setString(_prefPrintTitleKey, cleaned);
    }
  }

  Future<void> saveOrderHeader(String rawHeader) async {
    final cleaned = rawHeader.trim();
    if (cleaned.isEmpty) {
      orderHeader = defaultOrderHeader;
      await _prefs.remove(_prefOrderHeaderKey);
    } else {
      orderHeader = cleaned;
      await _prefs.setString(_prefOrderHeaderKey, cleaned);
    }
  }

  Future<void> saveOrderFooter(String rawFooter) async {
    final cleaned = rawFooter.trim();
    if (cleaned.isEmpty) {
      orderFooter = defaultOrderFooter;
      await _prefs.remove(_prefOrderFooterKey);
    } else {
      orderFooter = cleaned;
      await _prefs.setString(_prefOrderFooterKey, cleaned);
    }
  }

  Future<void> saveReceiptSettings({
    required String printTitle,
    required String orderHeader,
    required String orderFooter,
  }) async {
    await savePrintTitle(printTitle);
    await saveOrderHeader(orderHeader);
    await saveOrderFooter(orderFooter);
  }

  Future<void> saveSalesApiKey(String rawKey) async {
    final cleaned = rawKey.trim();
    salesApiKey = cleaned;
    if (cleaned.isEmpty) {
      await _prefs.remove(_prefSalesApiKeyKey);
    } else {
      await _prefs.setString(_prefSalesApiKeyKey, cleaned);
    }
  }

  Future<void> savePosKasir(String rawKasir) async {
    final cleaned = rawKasir.trim();
    if (cleaned.isEmpty) {
      posKasir = defaultPosKasir;
      await _prefs.remove(_prefPosKasirKey);
    } else {
      posKasir = cleaned;
      await _prefs.setString(_prefPosKasirKey, cleaned);
    }
  }

  Future<int> getLastSeenNotificationId() async {
    try {
      return await _prefs.getInt(_prefLastNotifIdKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> saveLastSeenNotificationId(int id) async {
    try {
      await _prefs.setInt(_prefLastNotifIdKey, id);
    } catch (_) {}
  }

  Future<Set<int>> getLocallyReadNotificationIds() async {
    try {
      final raw = await _prefs.getStringList(_prefReadNotifIdsKey) ?? const [];
      return raw.map((e) => int.tryParse(e)).whereType<int>().toSet();
    } catch (_) {
      return <int>{};
    }
  }

  Future<void> addLocallyReadNotificationId(int id) async {
    try {
      final raw = await _prefs.getStringList(_prefReadNotifIdsKey) ?? const [];
      final updated = <String>[...raw.where((e) => e != '$id'), '$id'];
      final trimmed = updated.length > 200
          ? updated.sublist(updated.length - 200)
          : updated;
      await _prefs.setStringList(_prefReadNotifIdsKey, trimmed);
    } catch (_) {}
  }

  Future<List<Order>> fetchOrders({String status = 'semua'}) async {
    final uri = Uri.parse('$baseUrl/api/orders?status=$status');
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat orderan (${res.statusCode})');
    }
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => Order.fromJson(e)).toList();
  }

  Future<Order> createOrder({
    required String customerName,
    String storeName = '',
    required String phone,
    required String address,
    required String paymentMethod,
    String notes = '',
    required List<Map<String, dynamic>> items,
  }) async {
    final uri = Uri.parse('$baseUrl/api/orders');
    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'customer_name': customerName,
            'store_name': storeName,
            'phone': phone,
            'address': address,
            'payment_method': paymentMethod,
            'notes': notes,
            'items': items,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 201 && res.statusCode != 200) {
      throw Exception('Gagal membuat order (${res.statusCode})');
    }
    return Order.fromJson(jsonDecode(res.body));
  }

  Future<Map<String, dynamic>> addSale({
    required String namaToko,
    required String tanggal,
    required String userAt,
    required String paymentMethod,
    String noTrx = '',
    String phone = '',
    String address = '',
    String notes = '',
    String? apiKeyOverride,
    required List<Map<String, dynamic>> items,
  }) async {
    final uri = Uri.parse('$baseUrl/api/sales/add');
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    final effectiveKey = (apiKeyOverride ?? salesApiKey).trim();
    if (effectiveKey.isNotEmpty) {
      headers['X-API-KEY'] = effectiveKey;
    }

    final payload = <String, dynamic>{
      'nama_toko': namaToko.trim(),
      'tanggal': tanggal.trim(),
      'user_at': userAt.trim().isEmpty ? 'API-Sales' : userAt.trim(),
      'payment_method': paymentMethod.trim().isEmpty ? 'Tunai' : paymentMethod.trim(),
      'items': items,
    };
    if (noTrx.trim().isNotEmpty) payload['no_trx'] = noTrx.trim();
    if (phone.trim().isNotEmpty) payload['phone'] = phone.trim();
    if (address.trim().isNotEmpty) payload['address'] = address.trim();
    if (notes.trim().isNotEmpty) payload['notes'] = notes.trim();

    final res = await http
        .post(
          uri,
          headers: headers,
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));

    Map<String, dynamic> decoded = {};
    try {
      final raw = jsonDecode(res.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    } catch (_) {}

    if (res.statusCode != 201 && res.statusCode != 200) {
      final msg = decoded['message']?.toString().trim();
      throw Exception(
        (msg != null && msg.isNotEmpty)
            ? msg
            : 'Gagal menyimpan transaksi POS (${res.statusCode})',
      );
    }
    return decoded;
  }

  Future<Order> updateOrderStatus(int orderId, String newStatus) async {
    final uri = Uri.parse('$baseUrl/api/orders/$orderId/status');
    final res = await http
        .patch(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'status': newStatus}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memperbarui status order');
    }
    return Order.fromJson(jsonDecode(res.body));
  }

  Future<OrderReport> fetchReports({
    String period = 'semua',
    String? startDate,
    String? endDate,
  }) async {
    final query = <String, String>{'period': period};
    if (startDate != null && startDate.isNotEmpty) {
      query['start_date'] = startDate;
    }
    if (endDate != null && endDate.isNotEmpty) {
      query['end_date'] = endDate;
    }
    final uri = Uri.parse('$baseUrl/api/reports').replace(queryParameters: query);
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat laporan orderan');
    }
    return OrderReport.fromJson(jsonDecode(res.body));
  }

  Future<List<Setoran>> fetchSetoran() async {
    final uri = Uri.parse('$baseUrl/api/setoran');
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat riwayat setoran');
    }
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => Setoran.fromJson(e)).toList();
  }

  Future<Setoran> createSetoran({
    required int amount,
    required String method,
    required String depositorName,
    required String depositDate,
    String referenceNo = '',
    String notes = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/setoran');
    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'amount': amount,
            'method': method,
            'depositor_name': depositorName,
            'deposit_date': depositDate,
            'reference_no': referenceNo,
            'notes': notes,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 201) {
      throw Exception('Gagal menyimpan setoran');
    }
    return Setoran.fromJson(jsonDecode(res.body));
  }

  Future<Setoran> verifySetoran(int setoranId) async {
    final uri = Uri.parse('$baseUrl/api/setoran/$setoranId/verify');
    final res = await http.patch(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memverifikasi setoran');
    }
    return Setoran.fromJson(jsonDecode(res.body));
  }

  Future<List<Product>> fetchProducts() async {
    final uri = Uri.parse('$baseUrl/api/products');
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat daftar produk');
    }
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => Product.fromJson(e)).toList();
  }

  Future<Product> createProduct({
    required String name,
    required String variant,
    required double liters,
    required int buyPrice,
    required int price,
    required int stock,
    required String category,
    String sku = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/products');
    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'sku': sku,
            'name': name,
            'variant': variant,
            'liters': liters,
            'buy_price': buyPrice,
            'price': price,
            'stock': stock,
            'category': category,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 201) {
      throw Exception('Gagal menambahkan produk');
    }
    return Product.fromJson(jsonDecode(res.body));
  }

  Future<List<AppNotification>> fetchNotifications() async {
    final uri = Uri.parse('$baseUrl/api/notifications');
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat notifikasi');
    }
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => AppNotification.fromJson(e)).toList();
  }

  Future<void> markNotificationRead(int notificationId) async {
    await addLocallyReadNotificationId(notificationId);
    try {
      final uri = Uri.parse('$baseUrl/api/notifications/$notificationId/read');
      await http.patch(uri).timeout(const Duration(seconds: 6));
    } catch (_) {
      // Tetap tersimpan terbaca di DataStore jika server belum memiliki endpoint per-item
    }
  }

  Future<void> markAllNotificationsRead() async {
    final uri = Uri.parse('$baseUrl/api/notifications/read-all');
    await http.patch(uri).timeout(const Duration(seconds: 10));
  }

  Future<void> deleteSetoran(int setoranId) async {
    final uri = Uri.parse('$baseUrl/api/setoran/$setoranId');
    final res = await http.delete(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus data setoran');
    }
  }

  Future<void> clearAllSetoran() async {
    final uri = Uri.parse('$baseUrl/api/setoran');
    final res = await http.delete(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal membersihkan semua setoran');
    }
  }

  Future<Product> updateProduct(
    int productId, {
    required String name,
    required String variant,
    required double liters,
    required int buyPrice,
    required int price,
    required int stock,
    required String category,
    String sku = '',
  }) async {
    final uri = Uri.parse('$baseUrl/api/products/$productId');
    final res = await http
        .patch(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'sku': sku,
            'name': name,
            'variant': variant,
            'liters': liters,
            'buy_price': buyPrice,
            'price': price,
            'stock': stock,
            'category': category,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal memperbarui produk');
    }
    return Product.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteProduct(int productId) async {
    final uri = Uri.parse('$baseUrl/api/products/$productId');
    final res = await http.delete(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus produk');
    }
  }

  Future<void> deleteAllProducts() async {
    final uri = Uri.parse('$baseUrl/api/products');
    final res = await http.delete(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus semua produk');
    }
  }

  Future<void> deleteOrder(int orderId) async {
    final uri = Uri.parse('$baseUrl/api/orders/$orderId');
    final res = await http.delete(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Gagal menghapus order (${res.statusCode})');
    }
  }

  Future<void> deleteAllOrders() async {
    final uri = Uri.parse('$baseUrl/api/orders');
    final res = await http.delete(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Gagal menghapus semua order');
    }
  }
}

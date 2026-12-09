import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiService {
  static const String _prefBaseUrlKey = 'flask_api_base_url';
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5000',
  );

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  // Default emulator Android ke Flask localhost: http://10.0.2.2:5000
  // Bisa di-override saat build APK via --dart-define=API_BASE_URL=https://username.pythonanywhere.com
  // atau diubah langsung di aplikasi lewat tombol Pengaturan Server (disimpan permanen di DataStore)
  String baseUrl;

  ApiService({String? baseUrl})
      : baseUrl = (baseUrl != null && baseUrl.isNotEmpty)
            ? baseUrl.trim().replaceAll(RegExp(r'/+$'), '')
            : (_envBaseUrl.isNotEmpty ? _envBaseUrl : 'http://10.0.2.2:5000');

  String get _defaultBaseUrl =>
      _envBaseUrl.isNotEmpty ? _envBaseUrl : 'http://10.0.2.2:5000';

  Future<void> loadSavedBaseUrl() async {
    try {
      final saved = await _prefs.getString(_prefBaseUrlKey);
      if (saved != null && saved.trim().isNotEmpty) {
        baseUrl = saved.trim().replaceAll(RegExp(r'/+$'), '');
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

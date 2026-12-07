class OrderItem {
  final int id;
  final int productId;
  final String productName;
  final int qty;
  final int unitPrice;
  final int unitBuyPrice;
  final double litersPerUnit;
  final int subtotal;
  final int buySubtotal;

  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.qty,
    required this.unitPrice,
    required this.unitBuyPrice,
    required this.litersPerUnit,
    required this.subtotal,
    required this.buySubtotal,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] ?? 0,
      productId: json['product_id'] ?? 0,
      productName: json['product_name'] ?? '',
      qty: json['qty'] ?? 0,
      unitPrice: json['unit_price'] ?? 0,
      unitBuyPrice: json['unit_buy_price'] ?? json['unit_price'] ?? 0,
      litersPerUnit: (json['liters_per_unit'] ?? 0).toDouble(),
      subtotal: json['subtotal'] ?? 0,
      buySubtotal: json['buy_subtotal'] ?? json['subtotal'] ?? 0,
    );
  }
}

class Order {
  final int id;
  final String orderCode;
  final String customerName;
  final String storeName;
  final String phone;
  final String address;
  final String paymentMethod;
  final String notes;
  final double totalLiters;
  final int totalAmount;
  final int totalBuyAmount;
  final String status;
  final String createdAt;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.orderCode,
    required this.customerName,
    required this.storeName,
    required this.phone,
    required this.address,
    required this.paymentMethod,
    required this.notes,
    required this.totalLiters,
    required this.totalAmount,
    required this.totalBuyAmount,
    required this.status,
    required this.createdAt,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>? ?? []);
    return Order(
      id: json['id'] ?? 0,
      orderCode: json['order_code'] ?? '',
      customerName: json['customer_name'] ?? '',
      storeName: json['store_name'] ?? '',
      phone: json['phone'] ?? '',
      address: json['address'] ?? '',
      paymentMethod: json['payment_method'] ?? 'COD',
      notes: json['notes'] ?? '',
      totalLiters: (json['total_liters'] ?? 0).toDouble(),
      totalAmount: json['total_amount'] ?? 0,
      totalBuyAmount: json['total_buy_amount'] ?? json['total_amount'] ?? 0,
      status: json['status'] ?? 'baru',
      createdAt: json['created_at'] ?? '',
      items: rawItems.map((e) => OrderItem.fromJson(e)).toList(),
    );
  }
}

class PaymentBreakdown {
  final String method;
  final int amount;

  PaymentBreakdown({required this.method, required this.amount});

  factory PaymentBreakdown.fromJson(Map<String, dynamic> json) {
    return PaymentBreakdown(
      method: json['method'] ?? '',
      amount: json['amount'] ?? 0,
    );
  }
}

class OrderReport {
  final String period;
  final int totalOrders;
  final int totalRevenue;
  final int totalBuyAmount;
  final double totalLiters;
  final int completedRevenue;
  final int completedBuyAmount;
  final int completedProfit;
  final int belumDisetor;
  final int totalSetoranVerified;
  final int totalSetoranPending;
  final List<PaymentBreakdown> paymentBreakdown;

  OrderReport({
    required this.period,
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalBuyAmount,
    required this.totalLiters,
    required this.completedRevenue,
    required this.completedBuyAmount,
    required this.completedProfit,
    required this.belumDisetor,
    required this.totalSetoranVerified,
    required this.totalSetoranPending,
    required this.paymentBreakdown,
  });

  factory OrderReport.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = (json['payment_breakdown'] as List<dynamic>? ?? []);
    final completedRev = json['completed_revenue'] ?? 0;
    final completedBuy = json['completed_buy_amount'] ?? 0;
    return OrderReport(
      period: json['period'] ?? 'semua',
      totalOrders: json['total_orders'] ?? 0,
      totalRevenue: json['total_revenue'] ?? 0,
      totalBuyAmount: json['total_buy_amount'] ?? 0,
      totalLiters: (json['total_liters'] ?? 0).toDouble(),
      completedRevenue: completedRev,
      completedBuyAmount: completedBuy,
      completedProfit: json['completed_profit'] ?? (completedRev - completedBuy),
      belumDisetor: json['belum_disetor'] ?? 0,
      totalSetoranVerified: json['total_setoran_verified'] ?? 0,
      totalSetoranPending: json['total_setoran_pending'] ?? 0,
      paymentBreakdown: rawBreakdown.map((e) => PaymentBreakdown.fromJson(e)).toList(),
    );
  }
}

class Setoran {
  final int id;
  final String depositCode;
  final String depositDate;
  final int amount;
  final String method;
  final String depositorName;
  final String referenceNo;
  final String notes;
  final String status;
  final String createdAt;

  Setoran({
    required this.id,
    required this.depositCode,
    required this.depositDate,
    required this.amount,
    required this.method,
    required this.depositorName,
    required this.referenceNo,
    required this.notes,
    required this.status,
    required this.createdAt,
  });

  factory Setoran.fromJson(Map<String, dynamic> json) {
    return Setoran(
      id: json['id'] ?? 0,
      depositCode: json['deposit_code'] ?? '',
      depositDate: json['deposit_date'] ?? '',
      amount: json['amount'] ?? 0,
      method: json['method'] ?? 'Tunai',
      depositorName: json['depositor_name'] ?? '',
      referenceNo: json['reference_no'] ?? '',
      notes: json['notes'] ?? '',
      status: json['status'] ?? 'menunggu',
      createdAt: json['created_at'] ?? '',
    );
  }
}

class Product {
  final int id;
  final String sku;
  final String name;
  final String variant;
  final double liters;
  final int buyPrice;
  final int price;
  final int stock;
  final String category;

  Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.variant,
    required this.liters,
    required this.buyPrice,
    required this.price,
    required this.stock,
    required this.category,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final sellPrice = json['price'] ?? 0;
    return Product(
      id: json['id'] ?? 0,
      sku: json['sku'] ?? '',
      name: json['name'] ?? '',
      variant: json['variant'] ?? '',
      liters: (json['liters'] ?? 0).toDouble(),
      buyPrice: json['buy_price'] ?? sellPrice,
      price: sellPrice,
      stock: json['stock'] ?? 0,
      category: json['category'] ?? 'Eceran',
    );
  }
}

class AppNotification {
  final int id;
  final String title;
  final String message;
  final String type;
  final String refCode;
  final bool isRead;
  final String createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.refCode,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'order_baru',
      refCode: json['ref_code'] ?? '',
      isRead: json['is_read'] == true || json['is_read'] == 1,
      createdAt: json['created_at'] ?? '',
    );
  }
}

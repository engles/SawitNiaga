import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/date_helper.dart';
import '../utils/receipt_printer.dart';

class IncomingOrdersScreen extends StatefulWidget {
  final ApiService api;
  final bool isLoggedIn;
  final int refreshTrigger;
  const IncomingOrdersScreen({
    super.key,
    required this.api,
    required this.isLoggedIn,
    this.refreshTrigger = 0,
  });

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  final NumberFormat _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  String _selectedStatus = 'semua';
  List<Order> _orders = [];
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;

  final List<Map<String, String>> _filters = const [
    {'key': 'semua', 'label': 'Semua'},
    {'key': 'baru', 'label': 'Baru'},
    {'key': 'diproses', 'label': 'Diproses'},
    {'key': 'dikirim', 'label': 'Dikirim'},
    {'key': 'selesai', 'label': 'Selesai'},
  ];

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) => _loadOrders(silent: true));
  }

  @override
  void didUpdateWidget(covariant IncomingOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTrigger != oldWidget.refreshTrigger) {
      _loadOrders();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadOrders({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await widget.api.fetchOrders(status: _selectedStatus);
      if (!mounted) return;
      setState(() {
        _orders = data;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _changeStatus(Order order, String nextStatus) async {
    try {
      await widget.api.updateOrderStatus(order.id, nextStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${order.orderCode} diubah menjadi $nextStatus')),
      );
      _loadOrders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  void _showOrderDetail(Order order) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(order.orderCode, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(order.status.toUpperCase(), style: TextStyle(fontWeight: FontWeight.w700, color: _statusColor(order.status))),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  formatWibDateTime(order.createdAt),
                  style: TextStyle(fontSize: 12, color: secondaryColor),
                ),
                const SizedBox(height: 8),
                Text('${order.customerName} ${order.storeName.isNotEmpty ? "• ${order.storeName}" : ""}'),
                Text('HP: ${order.phone} · ${order.paymentMethod}', style: TextStyle(color: secondaryColor)),
                const SizedBox(height: 6),
                Text(order.address, style: TextStyle(color: secondaryColor)),
                if (order.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Catatan: ${order.notes}', style: const TextStyle(fontStyle: FontStyle.italic)),
                ],
                const Divider(height: 24),
                const Text('Rincian Produk', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ...order.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('${item.productName} x${item.qty}')),
                          Text(_rupiah.format(item.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total (${order.totalLiters} L)', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(_rupiah.format(order.totalAmount), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (order.status == 'baru')
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _changeStatus(order, 'diproses');
                        },
                        child: const Text('Proses Order'),
                      ),
                    if (order.status == 'diproses')
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _changeStatus(order, 'dikirim');
                        },
                        child: const Text('Kirim Sekarang'),
                      ),
                    if (order.status == 'dikirim')
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _changeStatus(order, 'selesai');
                        },
                        child: const Text('Tandai Selesai'),
                      ),
                    if (order.status != 'selesai' && order.status != 'dibatalkan')
                      OutlinedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _changeStatus(order, 'dibatalkan');
                        },
                        child: const Text('Batalkan'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ReceiptPrinter.showReceiptPreview58mm(
                          context,
                          order,
                          reportTitle: widget.api.printTitle,
                          headerSubtitle: widget.api.orderHeader,
                          footerText: widget.api.orderFooter,
                        );
                      },
                      icon: const Icon(Icons.print_outlined, size: 18),
                      label: const Text('Cetak Nota 58mm'),
                    ),
                    if (widget.isLoggedIn)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _confirmDeleteOrder(order);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFDC2626)),
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Hapus Order'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'baru':
        return const Color(0xFFD97706);
      case 'diproses':
        return const Color(0xFF2563EB);
      case 'dikirim':
        return const Color(0xFF7C3AED);
      case 'selesai':
        return const Color(0xFF16A34A);
      default:
        return const Color(0xFFDC2626);
    }
  }

  Future<void> _confirmDeleteOrder(Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Order?'),
        content: Text('Hapus order ${order.orderCode} (${order.customerName}) secara permanen?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await widget.api.deleteOrder(order.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order ${order.orderCode} berhasil dihapus')),
        );
        _loadOrders();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus order: $e')),
        );
      }
    }
  }

  Future<void> _confirmDeleteAllOrders() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Order?'),
        content: const Text('Seluruh data orderan masuk akan dihapus permanen. Lanjutkan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.api.deleteAllOrders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua order berhasil dihapus')),
      );
      _loadOrders();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final f = _filters[idx];
              final active = _selectedStatus == f['key'];
              return ChoiceChip(
                label: Text(f['label']!),
                selected: active,
                onSelected: (_) {
                  setState(() => _selectedStatus = f['key']!);
                  _loadOrders();
                },
              );
            },
          ),
        ),
        if (_orders.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${_orders.length} Order', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                if (widget.isLoggedIn)
                  TextButton.icon(
                    onPressed: _confirmDeleteAllOrders,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18, color: Color(0xFFDC2626)),
                    label: const Text('Hapus Semua Order', style: TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
                  ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadOrders(),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                FilledButton(onPressed: _loadOrders, child: const Text('Coba Lagi')),
                              ],
                            ),
                          ),
                        ],
                      )
                    : _orders.isEmpty
                        ? ListView(
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(32),
                                child: Center(child: Text('Belum ada orderan pada kategori ini.')),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _orders.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, idx) {
                              final o = _orders[idx];
                              return InkWell(
                                onTap: () => _showOrderDetail(o),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(o.orderCode, style: const TextStyle(fontWeight: FontWeight.bold)),
                                          Text(
                                            o.status.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: _statusColor(o.status),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        formatWibDateTime(o.createdAt),
                                        style: TextStyle(fontSize: 12, color: subTextColor),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        o.storeName.isNotEmpty ? '${o.customerName} (${o.storeName})' : o.customerName,
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${o.totalLiters} Liter · ${o.paymentMethod}',
                                        style: TextStyle(fontSize: 13, color: subTextColor),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            _rupiah.format(o.totalAmount),
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                          ),
                                          const Text('Ketuk untuk proses →', style: TextStyle(fontSize: 12, color: Color(0xFFB45309))),
                                        ],
                                      ),
                                      if (widget.isLoggedIn) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () => _confirmDeleteOrder(o),
                                              icon: const Icon(Icons.delete_outline, size: 17, color: Color(0xFFDC2626)),
                                              label: const Text('Hapus', style: TextStyle(color: Color(0xFFDC2626))),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ),
      ],
    );
  }
}

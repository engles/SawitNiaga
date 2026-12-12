import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/receipt_printer.dart';

class OrderFormSheet extends StatefulWidget {
  final ApiService api;
  final VoidCallback onOrderCreated;

  const OrderFormSheet({
    super.key,
    required this.api,
    required this.onOrderCreated,
  });

  @override
  State<OrderFormSheet> createState() => _OrderFormSheetState();
}

class _OrderFormSheetState extends State<OrderFormSheet> {
  final NumberFormat _rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  final _customerCtrl = TextEditingController();
  final _storeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _paymentMethod = 'COD';
  List<Product> _products = [];
  final Map<int, int> _quantities = {};
  bool _loadingProducts = true;
  bool _submitting = false;
  String? _error;
  Order? _savedOrder;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _storeCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loadingProducts = true;
      _error = null;
    });
    try {
      final list = await widget.api.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = list;
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingProducts = false;
        _error = e.toString();
      });
    }
  }

  double get _totalLiters {
    double sum = 0;
    for (final p in _products) {
      final qty = _quantities[p.id] ?? 0;
      sum += p.liters * qty;
    }
    return sum;
  }

  int get _totalAmount {
    int sum = 0;
    for (final p in _products) {
      final qty = _quantities[p.id] ?? 0;
      sum += p.price * qty;
    }
    return sum;
  }

  int get _totalBuyAmount {
    int sum = 0;
    for (final p in _products) {
      final qty = _quantities[p.id] ?? 0;
      sum += p.buyPrice * qty;
    }
    return sum;
  }

  Order _buildDraftOrder({String? orderCode}) {
    final items = <OrderItem>[];
    for (final p in _products) {
      final qty = _quantities[p.id] ?? 0;
      if (qty > 0) {
        items.add(
          OrderItem(
            id: 0,
            productId: p.id,
            productName: '${p.name} (${p.variant})',
            qty: qty,
            unitPrice: p.price,
            unitBuyPrice: p.buyPrice,
            litersPerUnit: p.liters,
            subtotal: p.price * qty,
            buySubtotal: p.buyPrice * qty,
          ),
        );
      }
    }
    return Order(
      id: 0,
      orderCode: orderCode ?? 'DRAFT-${DateFormat('HHmmss').format(DateTime.now())}',
      customerName: _customerCtrl.text.trim().isEmpty
          ? 'Pelanggan'
          : _customerCtrl.text.trim(),
      storeName: _storeCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      paymentMethod: _paymentMethod,
      notes: _notesCtrl.text.trim(),
      totalLiters: _totalLiters,
      totalAmount: _totalAmount,
      totalBuyAmount: _totalBuyAmount,
      status: 'baru',
      createdAt: DateTime.now().toUtc().toIso8601String(),
      items: items,
    );
  }

  Future<void> _submitOrder() async {
    final customer = _customerCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final address = _addressCtrl.text.trim();
    final selectedItems = _products
        .where((p) => (_quantities[p.id] ?? 0) > 0)
        .map((p) => {'product_id': p.id, 'qty': _quantities[p.id]!})
        .toList();

    if (customer.isEmpty || phone.isEmpty || address.isEmpty || selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi nama pembeli, no. HP, alamat, dan pilih minimal 1 produk.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await widget.api.createOrder(
        customerName: customer,
        storeName: _storeCtrl.text.trim(),
        phone: phone,
        address: address,
        paymentMethod: _paymentMethod,
        notes: _notesCtrl.text.trim(),
        items: selectedItems,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _savedOrder = created;
      });
      widget.onOrderCreated();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order ${created.orderCode} berhasil dibuat')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan order: $e')),
      );
    }
  }

  void _printReceipt() {
    final order = _savedOrder ?? _buildDraftOrder();
    if (order.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal 1 produk untuk mencetak nota 58mm.')),
      );
      return;
    }
    ReceiptPrinter.showReceiptPreview58mm(
      context,
      order,
      reportTitle: widget.api.printTitle,
      headerSubtitle: widget.api.orderHeader,
      footerText: widget.api.orderFooter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Form Order Minyak Goreng',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _customerCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Pembeli *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _storeCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Toko / Warung (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'No. HP / WhatsApp *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat Pengiriman *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration: const InputDecoration(
                labelText: 'Metode Pembayaran',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'COD', child: Text('COD')),
                DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                DropdownMenuItem(value: 'Transfer BCA', child: Text('Transfer BCA')),
                DropdownMenuItem(value: 'Transfer BRI', child: Text('Transfer BRI')),
                DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
              ],
              onChanged: (v) => setState(() => _paymentMethod = v ?? 'COD'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Pilih Produk',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_loadingProducts)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Text('Gagal memuat produk: $_error')
            else if (_products.isEmpty)
              const Text('Belum ada produk tersedia.')
            else
              ..._products.map((p) {
                final qty = _quantities[p.id] ?? 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p.name} (${p.variant})',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            Text(
                              '${_rupiah.format(p.price)} · ${p.liters} L · Stok ${p.stock}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: qty > 0
                                ? () => setState(() => _quantities[p.id] = qty - 1)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline, size: 20),
                          ),
                          Text(
                            '$qty',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _quantities[p.id] = qty + 1),
                            icon: const Icon(Icons.add_circle_outline, size: 20),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total ($_totalLiters Liter)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  _rupiah.format(_totalAmount),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _printReceipt,
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Cetak Nota 58mm'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _submitting ? null : _submitOrder,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_savedOrder != null ? 'Order Tersimpan' : 'Simpan Order'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
